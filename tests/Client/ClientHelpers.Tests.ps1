<#
    Integration Test: Invoke-XrmBulkRequest, Protect-XrmCommand, Out-XrmClient
    Invoke-XrmBulkRequest: one ExecuteMultiple; responses with -ReturnResponses, faults with -ContinueOnError $false (stops) and $true (goes on),
    -WhatIf (nothing sent), read-only requests still sent under -WhatIf.
    Protect-XrmCommand: output of the script block, one run (-Maximum ignored), errors raised to the caller.
    Out-XrmClient: New-XrmClient replaced by a stand-in in the module scope (no sign-in): connection string of each instance passed,
    client returned; without stand-in, an instance without connection string raises an error and leaves the current client.
    The current client and context are saved and put back.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$module = Get-Module PowerDataOps;
$createdIds = [System.Collections.Generic.List[Guid]]::new();
$testPrefix = Get-TestName -Prefix "BulkOne";

function New-AccountUpdateRequest([Guid]$Id, [string]$Description) {
    return (Update-XrmRecord -Record (New-XrmEntity -LogicalName "account" -Id $Id -Attributes @{ description = $Description }) -AsRequest);
}
function Get-AccountDescription([Guid]$Id) {
    return (Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "account" -Id $Id -Columns "description").description;
}

# ============================================================
# Invoke-XrmBulkRequest
# ============================================================
Write-Section "Invoke-XrmBulkRequest: creates with responses";

$names = @("$testPrefix-1", "$testPrefix-2");
$createRequests = @($names | ForEach-Object { Add-XrmRecord -Record (New-XrmEntity -LogicalName "account" -Attributes @{ name = $_ }) -AsRequest });
$response = $Global:XrmClient | Invoke-XrmBulkRequest -Requests $createRequests -ReturnResponses $true;
Assert-Test "ExecuteMultiple response returned, not faulted ($(if ($response) { $response.GetType().Name }))" {
    $response -is [Microsoft.Xrm.Sdk.Messages.ExecuteMultipleResponse] -and $response.ResponseName -eq "ExecuteMultiple" -and -not $response.IsFaulted;
};
$items = @($response.Responses);
foreach ($item in $items) {
    if ($item.Response) { $createdIds.Add([Guid]$item.Response.Results["id"]); }
}
Assert-Test "One response per request, in order, each with the new id" {
    $items.Count -eq 2 -and $items[0].RequestIndex -eq 0 -and $items[1].RequestIndex -eq 1 -and $null -eq $items[0].Fault -and $createdIds.Count -eq 2 -and $createdIds[0] -ne [Guid]::Empty;
};
$createdNames = @($createdIds | ForEach-Object { (Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "account" -Id $_ -Columns "name").name });
Assert-Test "Accounts created with their names" { ($createdNames -join "|") -eq ($names -join "|") };

$noResponses = Invoke-XrmBulkRequest -XrmClient $Global:XrmClient -Requests @(New-AccountUpdateRequest -Id $createdIds[0] -Description "no responses");
Assert-Test "Default (-ReturnResponses `$false): no response collected, not faulted, request run" {
    $null -ne $noResponses -and -not $noResponses.IsFaulted -and $noResponses.Responses.Count -eq 0 -and (Get-AccountDescription $createdIds[0]) -eq "no responses";
};

Write-Section "Invoke-XrmBulkRequest: faults";
$missingId = [Guid]::NewGuid();
$stopRequests = @(
    (New-AccountUpdateRequest -Id $createdIds[0] -Description "stop-0"),
    (New-AccountUpdateRequest -Id $missingId -Description "stop-1"),
    (New-AccountUpdateRequest -Id $createdIds[1] -Description "stop-2")
);
$stopResponse = Invoke-XrmBulkRequest -XrmClient $Global:XrmClient -Requests $stopRequests -ErrorVariable stopErrors;
$stopFaults = @($stopResponse.Responses | Where-Object { $_.Fault });
Assert-Test "-ContinueOnError `$false (default): faulted, the fault of the second request returned, no error written" {
    $stopResponse.IsFaulted -and $stopFaults.Count -eq 1 -and $stopFaults[0].RequestIndex -eq 1 -and $stopFaults[0].Fault.Message -like "*$missingId*" -and $stopErrors.Count -eq 0;
};
Assert-Test "-ContinueOnError `$false: first request run, third not run" { (Get-AccountDescription $createdIds[0]) -eq "stop-0" -and (Get-AccountDescription $createdIds[1]) -ne "stop-2" };

$continueRequests = @(
    (New-AccountUpdateRequest -Id $createdIds[0] -Description "continue-0"),
    (New-AccountUpdateRequest -Id $missingId -Description "continue-1"),
    (New-AccountUpdateRequest -Id $createdIds[1] -Description "continue-2")
);
$continueResponse = Invoke-XrmBulkRequest -XrmClient $Global:XrmClient -Requests $continueRequests -ContinueOnError $true -ReturnResponses $true;
$continueItems = @($continueResponse.Responses);
Assert-Test "-ContinueOnError `$true -ReturnResponses `$true: faulted, three responses, the fault on the second" {
    $continueResponse.IsFaulted -and $continueItems.Count -eq 3 -and $null -eq $continueItems[0].Fault -and $null -ne $continueItems[1].Fault -and $null -eq $continueItems[2].Fault;
};
Assert-Test "-ContinueOnError `$true: third request run" { (Get-AccountDescription $createdIds[1]) -eq "continue-2" };

Write-Section "Invoke-XrmBulkRequest -WhatIf";
$whatIfName = "$testPrefix-whatif";
$whatIf = Invoke-XrmBulkRequest -XrmClient $Global:XrmClient -Requests @(Add-XrmRecord -Record (New-XrmEntity -LogicalName "account" -Attributes @{ name = $whatIfName }) -AsRequest) -WhatIf -ErrorVariable whatIfErrors;
Assert-Test "-WhatIf: nothing returned, no error, no account created" {
    $null -eq $whatIf -and $whatIfErrors.Count -eq 0 -and $null -eq (Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "account" -AttributeName "name" -Value $whatIfName -Columns "name");
};

$retrieve = [Microsoft.Xrm.Sdk.Messages.RetrieveRequest]::new();
$retrieve.Target = New-XrmEntityReference -LogicalName "account" -Id $createdIds[0];
$retrieve.ColumnSet = [Microsoft.Xrm.Sdk.Query.ColumnSet]::new([string[]]@("name"));
$readOnly = Invoke-XrmBulkRequest -XrmClient $Global:XrmClient -Requests @($retrieve, [Microsoft.Crm.Sdk.Messages.WhoAmIRequest]::new()) -ReturnResponses $true -WhatIf;
$readItems = @($readOnly.Responses);
Assert-Test "-WhatIf with read-only requests only (Retrieve, WhoAmI): sent, responses returned" {
    $null -ne $readOnly -and $readItems.Count -eq 2 -and $readItems[0].Response.Entity["name"] -eq $names[0] -and $readItems[1].Response.Results["UserId"] -ne [Guid]::Empty;
};

# ============================================================
# Protect-XrmCommand
# ============================================================
Write-Section "Protect-XrmCommand";

$fetch = New-XrmFetchExpression -FetchXml "<fetch top='1'><entity name='account'><attribute name='name' /><filter><condition attribute='accountid' operator='eq' value='$($createdIds[0])' /></filter></entity></fetch>";
$page = Protect-XrmCommand -ScriptBlock { $Global:XrmClient.RetrieveMultiple($fetch) };
Assert-Test "SDK call: its result returned (EntityCollection with the account)" { $page -is [Microsoft.Xrm.Sdk.EntityCollection] -and $page.Entities.Count -eq 1 -and $page.Entities[0].Id -eq $createdIds[0] };

$counter = @{ Runs = 0 };
$values = @(Protect-XrmCommand -ScriptBlock { $counter.Runs++; 1; 2; 3 });
Assert-Test "Every output of the script block returned, one run" { ($values -join ",") -eq "1,2,3" -and $counter.Runs -eq 1 };

$counter.Runs = 0;
$protectError = $null;
try { Protect-XrmCommand -Maximum 3 -ScriptBlock { $counter.Runs++; throw "pdo protect failure" } | Out-Null; } catch { $protectError = $_.Exception.Message; }
Assert-Test "Error raised to the caller, script block run once in spite of -Maximum 3 ($($counter.Runs) run)" { $protectError -eq "pdo protect failure" -and $counter.Runs -eq 1 };

$sdkError = $null;
$unknownAccountId = [Guid]::NewGuid();
try { Protect-XrmCommand -ScriptBlock { $Global:XrmClient.Retrieve("account", $unknownAccountId, [Microsoft.Xrm.Sdk.Query.ColumnSet]::new([string[]]@("name"))) } | Out-Null; } catch { $sdkError = $_.Exception.Message; }
Assert-Test "SDK fault raised to the caller ($sdkError)" { $sdkError -like "*$unknownAccountId*" };

# ============================================================
# Out-XrmClient
# ============================================================
Write-Section "Out-XrmClient (New-XrmClient replaced by a stand-in)";

$savedClient = $Global:XrmClient;
$savedContext = $Global:XrmContext;
$instanceA = New-XrmInstance;
$instanceA.Name = "pdo-a";
$instanceA.ConnectionString = "AuthType=OAuth;Url=https://pdo-a.crm.dynamics.com;LoginPrompt=Never";
$instanceB = New-XrmInstance;
$instanceB.Name = "pdo-b";
$instanceB.ConnectionString = "AuthType=OAuth;Url=https://pdo-b.crm.dynamics.com;LoginPrompt=Never";
try {
    & $module {
        param($client)
        $script:pdoOutClient = @{ Client = $client; ConnectionStrings = [System.Collections.Generic.List[string]]::new() };
        function script:New-XrmClient {
            # pdo-out-client-stand-in
            param([string]$ConnectionString)
            $script:pdoOutClient.ConnectionStrings.Add($ConnectionString);
            return $script:pdoOutClient.Client;
        }
    } $Global:XrmClient;
    $standInActive = (& $module { (Get-Command New-XrmClient).ScriptBlock.ToString() -like "*pdo-out-client-stand-in*" });
    Assert-Test "Stand-in active in the module scope (no sign-in)" { $standInActive };
    if ($standInActive) {
        $outClient = $instanceA | Out-XrmClient;
        $connectionStrings = @(& $module { $script:pdoOutClient.ConnectionStrings.ToArray() });
        Assert-Test "Connection string of the instance passed to New-XrmClient, its client returned" {
            $connectionStrings.Count -eq 1 -and $connectionStrings[0] -eq $instanceA.ConnectionString -and [object]::ReferenceEquals($outClient, $savedClient);
        };
        $outClients = @($instanceA, $instanceB | Out-XrmClient);
        $connectionStrings = @(& $module { $script:pdoOutClient.ConnectionStrings.ToArray() });
        Assert-Test "One client per piped instance, in order" {
            $outClients.Count -eq 2 -and $connectionStrings.Count -eq 3 -and $connectionStrings[1] -eq $instanceA.ConnectionString -and $connectionStrings[2] -eq $instanceB.ConnectionString;
        };
        $byParameter = Out-XrmClient -XrmInstance $instanceB;
        Assert-Test "-XrmInstance as a parameter" { [object]::ReferenceEquals($byParameter, $savedClient) -and (& $module { $script:pdoOutClient.ConnectionStrings[-1] }) -eq $instanceB.ConnectionString };
    }
}
finally {
    # Drops the stand-in
    Import-Module "$PSScriptRoot\..\..\PowerDataOps.psd1" -Force -DisableNameChecking;
    $module = Get-Module PowerDataOps;
    $Global:XrmClient = $savedClient;
    $Global:XrmContext = $savedContext;
}
Assert-Test "Stand-in removed: New-XrmClient is the module command again" { (& $module { (Get-Command New-XrmClient).ScriptBlock.ToString() }) -notlike "*pdo-out-client-stand-in*" };

Write-Section "Out-XrmClient without connection string (real New-XrmClient, no connection attempted)";
$noConnectionError = $null;
try { [PSCustomObject]@{ Name = "pdo-none"; ConnectionString = $null } | Out-XrmClient -ErrorAction Stop | Out-Null; } catch { $noConnectionError = $_.Exception.Message; }
Assert-Test "Error raised, current client and context unchanged ($noConnectionError)" {
    $noConnectionError -like "*ConnectionString*" -and [object]::ReferenceEquals($Global:XrmClient, $savedClient) -and [object]::ReferenceEquals($Global:XrmContext, $savedContext);
};
$Global:XrmClient = $savedClient;
$Global:XrmContext = $savedContext;

# ============================================================
# Cleanup
# ============================================================
Write-Section "Cleanup";
foreach ($id in $createdIds) {
    $Global:XrmClient | Remove-XrmRecord -LogicalName "account" -Id $id;
}
Assert-Test "Test accounts deleted" { @($createdIds | Where-Object { $null -ne (Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "account" -Id $_ -Columns "name" -IfExists) }).Count -eq 0 };

Write-TestSummary;
