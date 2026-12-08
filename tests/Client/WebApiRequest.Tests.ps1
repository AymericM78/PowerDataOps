<#
    Integration Test: Web API requests of the module (Invoke-XrmWebApiRequestInternal)
    Impersonation and strong consistency (known issue M51): ServiceClient.ExecuteWebRequest drops the MSCRMCallerID, CallerObjectId
    and Consistency headers it is given, without error, and sends the matching client properties instead. Before 2.0.0.83 a request
    "as a user" ran as the connected user, and -StrongConsistency read through the metadata cache.
    The effective user is read with an eq-userid query (WhoAmI answers the connected user even when impersonating), and compared
    with the organization service under CallerId. The headers really sent are read from the dictionary the client fills, through a
    stand-in for Protect-XrmCommand. Read-only: nothing is created.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$client = $Global:XrmClient;
$moduleScope = Get-Module PowerDataOps;
$initialCallerId = $client.CallerId;
$initialCallerObjectId = $client.CallerAADObjectId;
$initialStrong = $client.ForceServerMetadataCacheConsistency;
$me = Get-XrmWhoAmI -XrmClient $client;
$fetch = "<fetch><entity name='systemuser'><attribute name='systemuserid' /><filter><condition attribute='systemuserid' operator='eq-userid' /></filter></entity></fetch>";
$path = "systemusers?fetchXml=$([Uri]::EscapeDataString($fetch))";

function Get-WebUser {
    param([hashtable] $Headers = @{}, [switch] $StrongConsistency)
    $text = & $moduleScope { param($c, $p, $h, $s) Invoke-XrmWebApiRequestInternal -XrmClient $c -Method GET -Path $p -Headers $h -StrongConsistency:$s } $client $path $Headers $StrongConsistency.IsPresent;
    return [Guid](($text | ConvertFrom-Json).value[0].systemuserid);
}

function Get-SdkUser {
    return (Get-XrmMultipleRecords -XrmClient $client -Query (New-XrmFetchExpression -FetchXml $fetch) -AsArray)[0].Id;
}

function Get-ErrorMessage {
    param([scriptblock]$ScriptBlock)
    try { & $ScriptBlock | Out-Null; return $null; } catch { return $_.Exception.Message; }
}

function Test-ClientRestored {
    return $client.CallerId -eq $initialCallerId -and $client.CallerAADObjectId -eq $initialCallerObjectId -and $client.ForceServerMetadataCacheConsistency -eq $initialStrong;
}

# ============================================================
# User to impersonate: enabled, holding a role, with an Entra object id, accepted by the organization service
# ============================================================
Write-Section "User to impersonate";

$query = New-XrmQueryExpression -LogicalName "systemuser" -Columns "systemuserid", "azureactivedirectoryobjectid";
$query = $query | Add-XrmQueryCondition -Field "isdisabled" -Condition Equal -Values $false;
$query = $query | Add-XrmQueryCondition -Field "systemuserid" -Condition NotEqual -Values $me;
$query = $query | Add-XrmQueryCondition -Field "azureactivedirectoryobjectid" -Condition NotNull;
$query | Add-XrmQueryLink -ToEntityName "systemuserroles" -FromAttributeName "systemuserid" -ToAttributeName "systemuserid" | Out-Null;
$query.Distinct = $true;
$candidates = $client | Get-XrmMultipleRecords -Query $query -AsArray;

$target = $null;
foreach ($candidate in @($candidates | Select-Object -First 5)) {
    $client.CallerId = $candidate.Id;
    try { $sdkUser = Get-SdkUser; } catch { $sdkUser = $null; } finally { $client.CallerId = $initialCallerId; }
    if ($sdkUser -eq $candidate.Id) {
        $target = $candidate;
        break;
    }
}

if (-not $target) {
    Write-Host "  [SKIP] No other enabled user with a role and an Entra object id that the organization service impersonates: impersonation not tested" -ForegroundColor Yellow;
}
else {
    $targetObjectId = [Guid](Get-XrmRowValue -Record $target -Name "azureactivedirectoryobjectid");
    Assert-Test "Organization service under CallerId answers the impersonated user ($($target.Id))" { $true };
    Assert-Test "Without impersonation, the Web API answers the connected user" { (Get-WebUser) -eq $me };

    # ============================================================
    # Impersonation through the headers (M51: dropped by the client before 2.0.0.83)
    # ============================================================
    Write-Section "Impersonation headers";

    $user = Get-WebUser -Headers @{ MSCRMCallerID = "$($target.Id)" };
    Assert-Test "MSCRMCallerID header: request runs as the user (got $user)" { $user -eq $target.Id };
    Assert-Test "Client properties put back" { Test-ClientRestored };

    $user = Get-WebUser -Headers @{ CallerObjectId = "$targetObjectId" };
    Assert-Test "CallerObjectId header: request runs as the user (got $user)" { $user -eq $target.Id };
    Assert-Test "Client properties put back" { Test-ClientRestored };

    $headers = [hashtable]::new([StringComparer]::Ordinal);
    $headers["mscrmcallerid"] = "$($target.Id)";
    $user = Get-WebUser -Headers $headers;
    Assert-Test "Header name in another case, case-sensitive hashtable (got $user)" { $user -eq $target.Id };

    Assert-Test "Next request without header runs as the connected user again" { (Get-WebUser) -eq $me };

    # ============================================================
    # Impersonation set on the client by the caller
    # ============================================================
    Write-Section "Impersonation on the client";

    $client.CallerId = $target.Id;
    try {
        $user = Get-WebUser;
        $kept = $client.CallerId;
    }
    finally { $client.CallerId = $initialCallerId; }
    Assert-Test "Client CallerId: request runs as the user (got $user)" { $user -eq $target.Id };
    Assert-Test "Client CallerId of the caller left as set" { $kept -eq $target.Id };

    $client.CallerAADObjectId = $targetObjectId;
    try { $user = Get-WebUser; }
    finally { $client.CallerAADObjectId = $initialCallerObjectId; }
    Assert-Test "Client CallerAADObjectId: request runs as the user (got $user)" { $user -eq $target.Id };

    $myObjectId = Get-XrmRowValue -Record (Get-XrmRecord -XrmClient $client -LogicalName "systemuser" -Id $me -Columns "azureactivedirectoryobjectid") -Name "azureactivedirectoryobjectid";
    if ($myObjectId) {
        $client.CallerId = $target.Id;
        try {
            $user = Get-WebUser -Headers @{ CallerObjectId = "$myObjectId" };
            $kept = $client.CallerId;
        }
        finally { $client.CallerId = $initialCallerId; }
        Assert-Test "CallerObjectId header wins over the client's CallerId for the request (got $user)" { $user -eq $me };
        Assert-Test "Client CallerId put back after the request" { $kept -eq $target.Id };
    }
}

# ============================================================
# Header checks (nothing sent)
# ============================================================
Write-Section "Header checks";

$message = Get-ErrorMessage { Get-WebUser -Headers @{ MSCRMCallerID = "not-a-guid" } };
Assert-Test "MSCRMCallerID not a Guid: error naming the header" { $message -like "*header MSCRMCallerID must be the Id of a user*" };
$message = Get-ErrorMessage { Get-WebUser -Headers @{ MSCRMCallerID = "$([Guid]::NewGuid())"; CallerObjectId = "$([Guid]::NewGuid())" } };
Assert-Test "Both caller headers: error" { $message -like "*MSCRMCallerID or CallerObjectId, not both*" };
$message = Get-ErrorMessage { Get-WebUser -Headers @{ Consistency = "Eventual" } };
Assert-Test "Consistency other than Strong: error" { $message -like "*Consistency only takes 'Strong'*" };
Assert-Test "Client properties untouched after the errors" { Test-ClientRestored };

# ============================================================
# Headers really sent (stand-in for Protect-XrmCommand reading the dictionary the client filled)
# ============================================================
Write-Section "Headers sent";

$protect = & $moduleScope { (Get-Command Protect-XrmCommand -CommandType Function).ScriptBlock };
try {
    & $moduleScope {
        Set-Item -Path function:script:Protect-XrmCommand -Value {
            param([scriptblock] $ScriptBlock, [int] $Maximum = 0)
            $result = & $ScriptBlock;
            # $sentHeaders is the helper's variable (dynamic scope): the client adds the headers it sends to it.
            # Authorization and Cookie are left out: the test output must not show the token
            $script:PdoTestSentHeaders = @($sentHeaders.Keys | Where-Object { $_ -notin @("Authorization", "Cookie") } | ForEach-Object { "$_=$($sentHeaders[$_] -join ',')" });
            return $result;
        };
    };
    function Get-SentHeaders { return @(& $moduleScope { $script:PdoTestSentHeaders }); }

    Get-WebUser -StrongConsistency | Out-Null;
    $sent = Get-SentHeaders;
    Assert-Test "-StrongConsistency: Consistency: Strong sent ($($sent -join '; '))" { $sent -contains "Consistency=Strong" };
    Assert-Test "No caller header without impersonation" { -not ($sent | Where-Object { $_ -like "MSCRMCallerID=*" -or $_ -like "CallerObjectId=*" }) };

    Get-WebUser -Headers @{ Consistency = "Strong" } | Out-Null;
    Assert-Test "Consistency header: sent" { (Get-SentHeaders) -contains "Consistency=Strong" };

    Get-WebUser | Out-Null;
    Assert-Test "Next request without it: not sent" { (Get-SentHeaders) -notcontains "Consistency=Strong" };

    $client.ForceServerMetadataCacheConsistency = $true;
    try {
        Get-WebUser -StrongConsistency | Out-Null;
        $kept = $client.ForceServerMetadataCacheConsistency;
    }
    finally { $client.ForceServerMetadataCacheConsistency = $initialStrong; }
    Assert-Test "Strong consistency already set on the client: left as set" { $kept };

    if ($target) {
        Get-WebUser -Headers @{ MSCRMCallerID = "$($target.Id)" } | Out-Null;
        Assert-Test "MSCRMCallerID header: sent" { (Get-SentHeaders) -contains "MSCRMCallerID=$($target.Id)" };
        Get-WebUser -Headers @{ CallerObjectId = "$targetObjectId" } | Out-Null;
        $sent = Get-SentHeaders;
        Assert-Test "CallerObjectId header: sent, without MSCRMCallerID" { $sent -contains "CallerObjectId=$targetObjectId" -and -not ($sent | Where-Object { $_ -like "MSCRMCallerID=*" }) };
    }
}
finally {
    & $moduleScope { param($original) Set-Item -Path function:script:Protect-XrmCommand -Value $original; Remove-Variable -Name PdoTestSentHeaders -Scope Script -ErrorAction SilentlyContinue; } $protect;
}
Assert-Test "Protect-XrmCommand restored" { (& $moduleScope { (Get-Command Protect-XrmCommand -CommandType Function).ScriptBlock.ToString() }) -eq $protect.ToString() };
Assert-Test "Client properties as before the test" { Test-ClientRestored };

Write-TestSummary;
