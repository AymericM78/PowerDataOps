<#
    Integration Test: timeouts (S4, H7, B9, H24)
    Invoke-XrmRequest -TimeoutInMinutes (one request), Set-XrmClientTimeout (existing client), New-XrmClient -MaxCrmConnectionTimeOutMinutes (new client),
    and the commands that rely on them. The language pack commands are checked with -WhatIf only: a language is never provisioned here.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$clientType = [Microsoft.PowerPlatform.Dataverse.Client.ServiceClient];
$bindingFlags = [System.Reflection.BindingFlags]"Instance, Public, NonPublic";

# Timeout really used by a client (on its channel), read and set through the interface: the channel is a transparent proxy in Windows PowerShell
$timeoutProperty = [System.ServiceModel.IContextChannel].GetProperty("OperationTimeout");
function Get-ClientChannel {
    param($Client)
    $connection = $clientType.GetField("_connectionSvc", $bindingFlags).GetValue($Client);
    return $connection.GetType().GetProperty("WebClient", $bindingFlags).GetValue($connection);
}
function Get-ClientTimeout {
    param($Client)
    return $timeoutProperty.GetValue((Get-ClientChannel -Client $Client).InnerChannel, $null);
}
function Set-ClientTimeout {
    param($Client, [TimeSpan]$Timeout)
    $timeoutProperty.SetValue((Get-ClientChannel -Client $Client).InnerChannel, $Timeout, $null);
}

$defaultTimeout = $clientType::MaxConnectionTimeout;
$whoAmI = New-XrmRequest -Name "WhoAmI";
$expectedUserId = $Global:XrmClient | Get-XrmWhoAmI;

# ============================================================
# Set-XrmClientTimeout (H7)
# ============================================================
Write-Section "Set-XrmClientTimeout";

$initialTimeout = Get-ClientTimeout -Client $Global:XrmClient;
try {
    $output = @($Global:XrmClient | Set-XrmClientTimeout -DurationInMinutes 30);
    Assert-Test "DurationInMinutes 30: the client now waits 30 minutes, nothing returned" { (Get-ClientTimeout -Client $Global:XrmClient).TotalMinutes -eq 30 -and $output.Count -eq 0 };
    Assert-Test "Default timeout of the other clients unchanged" { $clientType::MaxConnectionTimeout -eq $defaultTimeout };
    Assert-Test "Client still usable, timeout kept after a request" { ($Global:XrmClient | Get-XrmWhoAmI) -eq $expectedUserId -and (Get-ClientTimeout -Client $Global:XrmClient).TotalMinutes -eq 30 };

    $Global:XrmClient | Set-XrmClientTimeout -Revert;
    Assert-Test "Revert: default timeout ($defaultTimeout)" { (Get-ClientTimeout -Client $Global:XrmClient) -eq $defaultTimeout };
}
finally {
    Set-ClientTimeout -Client $Global:XrmClient -Timeout $initialTimeout;
}

# The value set on the channel is the one that stops a request
$shortClient = $Global:XrmClient.Clone();
try {
    Set-ClientTimeout -Client $shortClient -Timeout ([TimeSpan]::FromMilliseconds(1));
    $shortError = $null;
    try { $shortClient | Invoke-XrmRequest -Request $whoAmI -ErrorAction Stop | Out-Null; } catch { $shortError = $_.Exception.Message; }
    Assert-Test "1 ms on the channel: the request times out ($shortError)" { $null -ne $shortError };

    $shortClient | Set-XrmClientTimeout -DurationInMinutes 2;
    Assert-Test "Set-XrmClientTimeout: the same client answers again" { (Get-XrmWhoAmI -XrmClient $shortClient) -eq $expectedUserId };
}
finally {
    $shortClient.Dispose();
}

# A client created with 1 second, and a request that takes longer: the raised timeout also wins over the one of the connection
$metadataRequest = New-XrmRequest -Name "RetrieveAllEntities";
$metadataRequest | Add-XrmRequestParameter -Name "EntityFilters" -Value ([Microsoft.Xrm.Sdk.Metadata.EntityFilters]::All) | Out-Null;
$metadataRequest | Add-XrmRequestParameter -Name "RetrieveAsIfPublished" -Value $false | Out-Null;
$clientType::MaxConnectionTimeout = [TimeSpan]::FromSeconds(1);
try {
    $oneSecondClient = $Global:XrmClient.Clone();
}
finally {
    $clientType::MaxConnectionTimeout = $defaultTimeout;
}
try {
    $slowError = $null;
    try { $oneSecondClient | Invoke-XrmRequest -Request $metadataRequest -ErrorAction Stop | Out-Null; } catch { $slowError = $_.Exception.Message; }
    Assert-Test "Client created with 1 second: a long request times out ($slowError)" { $null -ne $slowError };
    $oneSecondClient | Set-XrmClientTimeout -DurationInMinutes 10;
    $metadataWatch = [System.Diagnostics.Stopwatch]::StartNew();
    $metadataResponse = $oneSecondClient | Invoke-XrmRequest -Request $metadataRequest;
    $metadataWatch.Stop();
    Assert-Test "Set-XrmClientTimeout 10: the same request succeeds ($([int]$metadataWatch.Elapsed.TotalSeconds) s)" { $metadataResponse.Results["EntityMetadata"].Count -gt 0 -and $metadataWatch.Elapsed.TotalSeconds -gt 1 };
}
finally {
    $oneSecondClient.Dispose();
}

# ============================================================
# Invoke-XrmRequest -TimeoutInMinutes (S4)
# ============================================================
Write-Section "Invoke-XrmRequest -TimeoutInMinutes";

# A very short default makes every new clone time out: only the timeout given to the command can make it succeed
$clientType::MaxConnectionTimeout = [TimeSpan]::FromMilliseconds(1);
try {
    $response = $Global:XrmClient | Invoke-XrmRequest -Request $whoAmI -TimeoutInMinutes 5;
    $staticAfter = $clientType::MaxConnectionTimeout;
}
finally {
    $clientType::MaxConnectionTimeout = $defaultTimeout;
}
Assert-Test "Response received with its own timeout" { $response.Results["UserId"] -eq $expectedUserId };
Assert-Test "Static timeout put back" { $staticAfter -eq [TimeSpan]::FromMilliseconds(1) };
Assert-Test "Caller's client keeps its timeout" { (Get-ClientTimeout -Client $Global:XrmClient) -eq $initialTimeout };

$requestError = $null;
try { $Global:XrmClient | Invoke-XrmRequest -Request (New-XrmRequest -Name "PdoUnknownMessage") -TimeoutInMinutes 5 -ErrorAction Stop | Out-Null; } catch { $requestError = $_.Exception.Message; }
Assert-Test "Failed request: the platform's error is raised" { $requestError -like "*PdoUnknownMessage*" };

$whatIfResponse = $Global:XrmClient | Invoke-XrmRequest -Request (New-XrmRequest -Name "PublishAllXml") -TimeoutInMinutes 5 -WhatIf;
Assert-Test "-WhatIf: nothing sent" { $null -eq $whatIfResponse };

$exportFolder = Join-Path ([System.IO.Path]::GetTempPath()) "pdo-timeouts-$(Get-Random)";
New-Item -ItemType Directory -Path $exportFolder -Force | Out-Null;
$publisherRef = $null;
$solutionRef = $null;
try {
    $suffix = Get-Random -Minimum 10000 -Maximum 99999;
    $publisherRef = $Global:XrmClient | Add-XrmPublisher -UniqueName "pdotimeouts$suffix" -DisplayName "PDO Timeouts $suffix" -Prefix "pdt" -OptionValuePrefix (10000 + ($suffix % 89999)) -Description "Integration test publisher";
    $solutionRef = $Global:XrmClient | Add-XrmSolution -UniqueName "pdotimeoutssol$suffix" -DisplayName "PDO Timeouts $suffix" -PublisherReference $publisherRef -Version "1.0.0.0" -Description "Integration test solution";
    $exportedFile = $Global:XrmClient | Export-XrmSolution -SolutionUniqueName "pdotimeoutssol$suffix" -ExportPath $exportFolder -ForceSyncExport -TimeoutInMinutes 6;
    Assert-Test "Export-XrmSolution -ForceSyncExport -TimeoutInMinutes" { Test-Path $exportedFile };

    $publishError = $null;
    try { $Global:XrmClient | Publish-XrmCustomizations -ParameterXml "<importexportxml><entities><entity>account</entity></entities></importexportxml>" -TimeOutInMinutes 10 -ErrorAction Stop; } catch { $publishError = $_.Exception.Message; }
    Assert-Test "Publish-XrmCustomizations -ParameterXml -TimeOutInMinutes $publishError" { $null -eq $publishError };

    $Global:XrmClient | Uninstall-XrmSolution -SolutionUniqueName "pdotimeoutssol$suffix" -TimeoutInMinutes 15;
    Assert-Test "Uninstall-XrmSolution -TimeoutInMinutes" { -not ($Global:XrmClient | Test-XrmSolution -SolutionUniqueName "pdotimeoutssol$suffix") };
}
finally {
    Remove-Item -Path $exportFolder -Recurse -Force -ErrorAction SilentlyContinue;
    if ($solutionRef) { $Global:XrmClient | Remove-XrmRecord -LogicalName "solution" -Id $solutionRef.Id -IfExists; }
    if ($publisherRef) { $Global:XrmClient | Remove-XrmRecord -LogicalName "publisher" -Id $publisherRef.Id -IfExists; }
}

# ============================================================
# New-XrmClient -MaxCrmConnectionTimeOutMinutes (B9)
# ============================================================
Write-Section "New-XrmClient -MaxCrmConnectionTimeOutMinutes";

# New-XrmClient replaces the global client and context: put back below
$savedClient = $Global:XrmClient;
$savedContext = $Global:XrmContext;
# A client connected with an access token does not expose it: the caller gives it in PDO_TEST_ACCESSTOKEN
$accessToken = $(if ($savedClient.CurrentAccessToken) { $savedClient.CurrentAccessToken } else { $env:PDO_TEST_ACCESSTOKEN });
if (-not $accessToken) {
    Write-Host "  [SKIP] No access token to open another client with" -ForegroundColor Yellow;
}
else {
    try {
        $connection = @{ Url = $savedClient.ConnectedOrgUriActual.GetLeftPart([UriPartial]::Authority); AccessToken = $accessToken; Quiet = $true };
        $longClient = New-XrmClient @connection -MaxCrmConnectionTimeOutMinutes 12;
        Assert-Test "12 minutes: used by the new client" { (Get-ClientTimeout -Client $longClient).TotalMinutes -eq 12 };
        Assert-Test "Static timeout put back" { $clientType::MaxConnectionTimeout -eq $defaultTimeout };
        $defaultClient = New-XrmClient @connection;
        Assert-Test "Not given: default timeout ($defaultTimeout)" { (Get-ClientTimeout -Client $defaultClient) -eq $defaultTimeout };
    }
    finally {
        $Global:XrmClient = $savedClient;
        $Global:XrmContext = $savedContext;
    }
}

# ============================================================
# Language packs (H24), without provisioning anything
# ============================================================
Write-Section "Language packs";

$whatIfErrors = $null;
$languagesBefore = ($Global:XrmClient | Get-XrmProvisionedLanguages) -join ",";
$addResponse = $Global:XrmClient | Add-XrmLanguagePack -Language 1031 -WhatIf -ErrorVariable whatIfErrors;
Assert-Test "Add-XrmLanguagePack -WhatIf: no response, no error" { $null -eq $addResponse -and $whatIfErrors.Count -eq 0 };
$removeResponse = $Global:XrmClient | Remove-XrmLanguagePack -Language 1031 -WhatIf -ErrorVariable whatIfErrors;
Assert-Test "Remove-XrmLanguagePack -WhatIf: no response, no error" { $null -eq $removeResponse -and $whatIfErrors.Count -eq 0 };
Assert-Test "Provisioned languages unchanged ($languagesBefore)" { (($Global:XrmClient | Get-XrmProvisionedLanguages) -join ",") -eq $languagesBefore };

Write-TestSummary;
