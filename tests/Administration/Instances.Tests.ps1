<#
    Integration Test: administration commands (lot 10: H22, H28, M42, M43)
    Offline: Assert-XrmAdminResponseInternal and ConvertFrom-XrmAdminOperationInternal on the response shapes of Microsoft.PowerApps.Administration.PowerShell,
    Watch-XrmOperation, Restore-XrmInstance and Copy-XrmInstance with stand-in admin commands (accepted request, NotStarted, failed operation, timeout).
    Live, only when $env:PDO_TEST_ADMIN_INSTANCE names a sandbox that may be overwritten (domain name, e.g. "contoso2"): refused requests, backup,
    admin mode, restore of that backup, copy of the main test instance onto it. About an hour or more; Connect-XrmAdmin signs in interactively without credentials.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$module = Get-Module PowerDataOps;

# ============================================================
# Offline: response of an admin command
# ============================================================
Write-Section "Assert-XrmAdminResponseInternal";

function Invoke-AdminResponseCheck([object]$Response) {
    try {
        $url = & $module { param($r) Assert-XrmAdminResponseInternal -Response $r -Operation "Test operation" } $Response;
        return [PSCustomObject]@{ Url = $url; Error = $null };
    }
    catch {
        return [PSCustomObject]@{ Url = $null; Error = $_.Exception.Message };
    }
}

$headers = [System.Collections.Generic.Dictionary[string, System.Collections.Generic.IEnumerable[string]]]::new([System.StringComparer]::OrdinalIgnoreCase);
$headers.Add("Operation-Location", [string[]]@("https://api.bap.microsoft.com/operations/1"));
$accepted = Invoke-AdminResponseCheck ([PSCustomObject]@{ Code = 202; Description = "Accepted"; Headers = $headers; Error = $null; Errors = $null; Internal = $null });
Assert-Test "202 with Operation-Location (PowerShell 7 headers): accepted, URL returned (H28: it raised an empty error)" { $null -eq $accepted.Error -and $accepted.Url -eq "https://api.bap.microsoft.com/operations/1" };
$location = Invoke-AdminResponseCheck ([PSCustomObject]@{ Code = 202; Headers = @{ "Location" = "https://api.bap.microsoft.com/operations/2" } });
Assert-Test "202 with Location only (Windows PowerShell headers)" { $null -eq $location.Error -and $location.Url -eq "https://api.bap.microsoft.com/operations/2" };
$refused = Invoke-AdminResponseCheck ([PSCustomObject]@{ Code = 400; Description = "Bad Request"; Error = [PSCustomObject]@{ code = "InvalidRequest"; message = "Source and target are the same." } });
Assert-Test "400 with an error: raised with the code and the message ($($refused.Error))" { $refused.Error -eq "Test operation failed: HTTP 400: InvalidRequest: Source and target are the same." };
$timeout = Invoke-AdminResponseCheck ([PSCustomObject]@{ Code = 408; Description = "Request Timeout"; Error = "Operation timeout (60 minutes)." });
Assert-Test "408 of WaitUntilFinished: raised ($($timeout.Error))" { $timeout.Error -like "*HTTP 408: Operation timeout (60 minutes)." };
$notFound = Invoke-AdminResponseCheck ([PSCustomObject]@{ Code = [System.Net.HttpStatusCode]::NotFound; Description = "Not Found" });
Assert-Test "404 without error details: raised ($($notFound.Error))" { $notFound.Error -eq "Test operation failed: HTTP 404 Not Found" };
$failedContent = '{"type":{"id":"RuntimeStateChange"},"state":{"id":"Failed"},"stages":[{"name":"Validate","state":{"id":"Succeeded"}},{"name":"Apply","state":{"id":"Failed"}}],"error":{"code":"Conflict","message":"Another operation is running."}}';
$waitedFailed = Invoke-AdminResponseCheck ([PSCustomObject]@{ Code = 200; Internal = [PSCustomObject]@{ Content = $failedContent } });
Assert-Test "200 after WaitUntilFinished, operation Failed: raised ($($waitedFailed.Error))" { $waitedFailed.Error -like "*ended in state Failed. Failed stages: Apply. Conflict: Another operation is running." };
$waitedOk = Invoke-AdminResponseCheck ([PSCustomObject]@{ Code = 200; Internal = [PSCustomObject]@{ Content = '{"state":{"id":"Succeeded"}}' } });
Assert-Test "200 after WaitUntilFinished, operation Succeeded: accepted, no URL" { $null -eq $waitedOk.Error -and $null -eq $waitedOk.Url };
$parsed = Invoke-AdminResponseCheck ([PSCustomObject]@{ id = [Guid]::NewGuid(); label = "Before release"; backupPointDateTime = "2026-12-04T10:00:00Z" });
Assert-Test "Parsed content (new backup): accepted" { $null -eq $parsed.Error };
$noResponse = Invoke-AdminResponseCheck $null;
Assert-Test "No response: raised" { $noResponse.Error -eq "Test operation failed: no response." };

Write-Section "ConvertFrom-XrmAdminOperationInternal";
$states = & $module {
    @('{"type":{"id":"Copy"},"state":{"id":"NotStarted"}}', '{"type":{"id":"Copy"},"state":{"id":"Running"},"stages":[{"name":"Copy","state":{"id":"Running"}}]}',
        '{"type":{"id":"Copy"},"state":{"id":"Succeeded"}}', '{"type":{"id":"Copy"},"state":{"id":"Canceled"}}', '', 'not json', '{"value":[]}') |
        ForEach-Object { , (ConvertFrom-XrmAdminOperationInternal -Content $_) };
};
Assert-Test "NotStarted and Running: not ended (M42: NotStarted ended the watch)" { -not $states[0].IsCompleted -and -not $states[1].IsCompleted -and $states[1].Stages[0].State -eq "Running" };
Assert-Test "Succeeded: ended with success" { $states[2].IsCompleted -and $states[2].Succeeded -and $null -eq $states[2].Message };
Assert-Test "Canceled: ended with failure ($($states[3].Message))" { $states[3].IsCompleted -and -not $states[3].Succeeded -and $states[3].Message -eq "Operation Copy ended in state Canceled." };
Assert-Test "Empty, not JSON, not an operation: nothing" { $null -eq $states[4] -and $null -eq $states[5] -and $null -eq $states[6] };

# ============================================================
# Offline: watcher and commands with stand-in admin commands
# ============================================================
Write-Section "Watch-XrmOperation, Restore-XrmInstance, Copy-XrmInstance with stand-in admin commands";

# The stand-ins are defined in the module scope, where they hide the real commands; the module is imported again at the end of this section
& $module {
    $script:pdoFake = @{ States = [System.Collections.Generic.Queue[string]]::new(); Code = 200; Calls = 0; LastRequest = $null };
    function script:Assert-XrmAdminConnected { }
    function script:Get-XrmInstance { param($Name) [PSCustomObject]@{ Id = "id-$Name"; Name = $Name; DisplayName = "Display $Name" } }
    function script:Get-AdminPowerAppOperationStatus {
        param($OperationStatusUrl)
        $script:pdoFake.Calls++;
        $state = if ($script:pdoFake.States.Count -gt 1) { $script:pdoFake.States.Dequeue() } else { $script:pdoFake.States.Peek() };
        $content = if ($state) { "{`"type`":{`"id`":`"Restore`"},`"state`":{`"id`":`"$state`"},`"stages`":[{`"name`":`"Restore`",`"state`":{`"id`":`"$state`"}}]}" } else { "" };
        [PSCustomObject]@{ Code = $script:pdoFake.Code; Internal = [PSCustomObject]@{ Content = $content } };
    }
    function script:Restore-PowerAppEnvironment {
        param($EnvironmentName, $RestoreToRequestDefinition, $WaitUntilFinished)
        $script:pdoFake.LastRequest = $RestoreToRequestDefinition;
        [PSCustomObject]@{ Code = 202; Description = "Accepted"; Headers = @{ "Operation-Location" = "https://fake/operations/restore" }; Error = $null; Errors = $null };
    }
    function script:Set-AdminPowerAppEnvironmentRuntimeState {
        param($EnvironmentName, $RuntimeState, $WaitUntilFinished)
        if ($RuntimeState -eq "AdminMode" -and $script:pdoFake.Code -eq 409) {
            return [PSCustomObject]@{ Code = 409; Description = ""; Error = [PSCustomObject]@{ code = "OperationNotStartable"; message = "There is an active lifecycle operation." } };
        }
        [PSCustomObject]@{ Code = 202; Description = "Accepted"; Headers = @{ "Location" = "https://fake/lifecycleOperations/1" }; Error = $null; Errors = $null };
    }
    function script:Copy-PowerAppEnvironment {
        param($EnvironmentName, $CopyToRequestDefinition)
        if ($CopyToRequestDefinition.SourceEnvironmentId -eq $EnvironmentName) {
            return [PSCustomObject]@{ Code = 400; Description = "Bad Request"; Error = [PSCustomObject]@{ code = "BadRequest"; message = "Cannot copy an environment onto itself." } };
        }
        [PSCustomObject]@{ Code = 202; Description = "Accepted"; Headers = @{ "Operation-Location" = "https://fake/operations/copy" }; Error = $null; Errors = $null };
    }
};
function Set-FakeStates([string[]]$States, [int]$Code = 200) {
    & $module { param($s, $c) $script:pdoFake.States.Clear(); $s | ForEach-Object { $script:pdoFake.States.Enqueue($_) }; $script:pdoFake.Code = $c; $script:pdoFake.Calls = 0; } $States $Code;
}
function Get-FakeCalls { & $module { $script:pdoFake.Calls } }

try {
    Set-FakeStates @("", "NotStarted", "Running", "Running", "Succeeded");
    $watched = Watch-XrmOperation -OperationUrl "https://fake/operations/1" -PollingIntervalSeconds 1;
    Assert-Test "Empty content, NotStarted, Running, then Succeeded: watched to the end ($(Get-FakeCalls) checks)" { $watched.Succeeded -and $watched.State -eq "Succeeded" -and (Get-FakeCalls) -eq 5 -and $watched.Stages[0].Name -eq "Restore" };

    Set-FakeStates @("Running", "Failed");
    $failedWatch = Watch-XrmOperation -OperationUrl "https://fake/operations/2" -PollingIntervalSeconds 1;
    Assert-Test "Failed without -ThrowOnFailure: returned, Succeeded = false" { $failedWatch.State -eq "Failed" -and -not $failedWatch.Succeeded -and $failedWatch.Message -like "*ended in state Failed*" };
    $watchError = $null;
    Set-FakeStates @("Running", "Failed");
    try { Watch-XrmOperation -OperationUrl "https://fake/operations/3" -PollingIntervalSeconds 1 -ThrowOnFailure | Out-Null; } catch { $watchError = $_.Exception.Message; }
    Assert-Test "Failed with -ThrowOnFailure: raised (M42: it ended silently) ($watchError)" { $watchError -eq "Operation Restore ended in state Failed. Failed stages: Restore." };

    Set-FakeStates @("Running") -Code 404;
    $statusError = $null;
    try { Watch-XrmOperation -OperationUrl "https://fake/operations/4" -PollingIntervalSeconds 1 | Out-Null; } catch { $statusError = $_.Exception.Message; }
    Assert-Test "Status URL answering 404: raised after 10 checks ($(Get-FakeCalls) checks)" { $statusError -eq "Operation status 'https://fake/operations/4' not readable: HTTP 404" -and (Get-FakeCalls) -eq 10 };

    Set-FakeStates @("Running");
    $timeoutError = $null;
    $timeoutWatch = [System.Diagnostics.Stopwatch]::StartNew();
    try { Watch-XrmOperation -OperationUrl "https://fake/operations/5" -PollingIntervalSeconds 10 -TimeoutInMinutes 1 | Out-Null; } catch { $timeoutError = $_.Exception.Message; }
    $timeoutWatch.Stop();
    Assert-Test "Always Running: raised after the timeout ($([int]$timeoutWatch.Elapsed.TotalSeconds) s)" { $timeoutError -eq "Operation 'https://fake/operations/5' not ended after 1 minutes (last state: Running)." -and $timeoutWatch.Elapsed.TotalSeconds -lt 90 };

    # H28: the 202 of an accepted restore raised an empty error (" : "); H22: a failed restore was announced as ended
    Set-FakeStates @("Running", "Succeeded");
    $restoreTime = [DateTime]::UtcNow.AddHours(-2);
    $restored = Restore-XrmInstance -SourceInstanceDomainName "contoso" -TargetInstanceDomainName "contoso2" -RestoreTimeUtc $restoreTime;
    $restoreRequest = & $module { $script:pdoFake.LastRequest };
    Assert-Test "Restore accepted (202) then Succeeded: result returned (H28)" { $restored.Succeeded -and $restored.OperationUrl -eq "https://fake/operations/restore" };
    Assert-Test "Restore request: source id, restore point, target display name" { $restoreRequest.SourceEnvironmentId -eq "id-contoso" -and $restoreRequest.RestorePointDateTime -eq $restoreTime.ToString("yyyy-MM-dd HH:mm:ss") -and $restoreRequest.TargetEnvironmentName -eq "Display contoso2" };
    Set-FakeStates @("Running", "Failed");
    $restoreError = $null;
    try { Restore-XrmInstance -SourceInstanceDomainName "contoso" -TargetInstanceDomainName "contoso2" -RestoreTimeUtc $restoreTime | Out-Null; } catch { $restoreError = $_.Exception.Message; }
    Assert-Test "Restore Failed: raised (H22) ($restoreError)" { $restoreError -eq "Restore of environment 'contoso' to 'contoso2' failed: Operation Restore ended in state Failed. Failed stages: Restore." };

    Set-FakeStates @("NotStarted", "Running", "Succeeded");
    $copied = Copy-XrmInstance -SourceInstanceDomainName "contoso" -TargetInstanceDomainName "contoso2" -CopyType MinimalCopy;
    Assert-Test "Copy accepted, NotStarted first: watched to the end (M42: NotStarted ended the watch)" { $copied.Succeeded -and (Get-FakeCalls) -eq 3 };
    $copyError = $null;
    try { Copy-XrmInstance -SourceInstanceDomainName "contoso2" -TargetInstanceDomainName "contoso2" -CopyType MinimalCopy | Out-Null; } catch { $copyError = $_.Exception.Message; }
    Assert-Test "Copy refused (400): raised with the platform message ($copyError)" { $copyError -eq "Copy of environment 'contoso2' to 'contoso2' failed: HTTP 400: BadRequest: Cannot copy an environment onto itself." };

    # M43: the response was not checked; WaitUntilFinished of the admin module fails in PowerShell 7 (Location header as a string array)
    Set-FakeStates @("Running", "Succeeded");
    $modeError = $null;
    try { Set-XrmInstanceMode -InstanceDomainName "contoso2" -Mode Normal; } catch { $modeError = $_.Exception.Message; }
    Assert-Test "Mode change accepted, watched to its end" { $null -eq $modeError -and (Get-FakeCalls) -eq 2 };
    Set-FakeStates @("Running", "Failed");
    $modeError = $null;
    try { Set-XrmInstanceMode -InstanceDomainName "contoso2" -Mode Normal; } catch { $modeError = $_.Exception.Message; }
    Assert-Test "Mode change Failed: raised ($modeError)" { $modeError -eq "Mode Normal on environment 'contoso2' failed: Operation Restore ended in state Failed. Failed stages: Restore." };
    Set-FakeStates @("Running") -Code 409;
    $modeError = $null;
    try { Set-XrmInstanceMode -InstanceDomainName "contoso2" -Mode AdminOnly; } catch { $modeError = $_.Exception.Message; }
    Assert-Test "Mode change refused (409): raised ($modeError)" { $modeError -eq "Mode AdminOnly on environment 'contoso2' failed: HTTP 409: OperationNotStartable: There is an active lifecycle operation." };
}
finally {
    # Drops the stand-ins
    Import-Module "$PSScriptRoot\..\..\PowerDataOps.psd1" -Force -DisableNameChecking;
    $module = Get-Module PowerDataOps;
}
Assert-Test "Stand-ins removed" { -not (& $module { Get-Variable -Name pdoFake -Scope Script -ErrorAction SilentlyContinue }) };

# ============================================================
# Live: a sandbox that may be overwritten
# ============================================================
$targetName = $env:PDO_TEST_ADMIN_INSTANCE;
if (-not $targetName) {
    Write-Host "  [SKIP] PDO_TEST_ADMIN_INSTANCE not set: backup, admin mode, restore and copy are not run on a live environment" -ForegroundColor Yellow;
    Write-TestSummary;
    return;
}

Write-Section "Live: connection and environments";
$sourceName = $Global:XrmClient.ConnectedOrgUriActual.Host.Split('.')[0];
if (-not $Global:XrmContext.IsAdminConnected) {
    Connect-XrmAdmin;
}
$source = Get-XrmInstance -Name $sourceName;
$target = Get-XrmInstance -Name $targetName;
$isSafeTarget = ($target.Sku -eq "Sandbox" -and $target.Name -ne $source.Name);
Assert-Test "Target '$($target.Name)' is a sandbox other than the source '$($source.Name)' (Sku $($target.Sku))" { $isSafeTarget };
if (-not $isSafeTarget) {
    Write-TestSummary;
    return;
}
function Get-RuntimeState {
    return (Get-AdminPowerAppEnvironment -EnvironmentName $target.Id).Internal.properties.states.runtime.id;
}
# The environment read right after the operation ends may still give the previous state for a while
function Wait-RuntimeState([string]$Expected) {
    $waitStart = Get-Date;
    $state = Get-RuntimeState;
    while ($state -ne $Expected -and ((Get-Date) - $waitStart).TotalMinutes -lt 5) {
        Start-Sleep -Seconds 15;
        $state = Get-RuntimeState;
    }
    return "$state after $([int]((Get-Date) - $waitStart).TotalSeconds) s";
}
# A previous run may have left a lifecycle operation running (runtime state Warning): the platform refuses another one (409)
$waitStart = Get-Date;
while ((Get-RuntimeState) -eq "Warning" -and ((Get-Date) - $waitStart).TotalMinutes -lt 30) { Start-Sleep -Seconds 20; }

Write-Section "Live: refused requests raise the platform error";
$liveCopyError = $null;
try { Copy-XrmInstance -SourceInstanceDomainName $targetName -TargetInstanceDomainName $targetName -CopyType MinimalCopy | Out-Null; } catch { $liveCopyError = $_.Exception.Message; }
Assert-Test "Copy of the sandbox onto itself: raised ($liveCopyError)" { $liveCopyError -like "Copy of environment*failed: HTTP 4*" };
$liveRestoreError = $null;
try { Restore-XrmInstance -SourceInstanceDomainName $targetName -RestoreTimeUtc ([DateTime]::UtcNow.AddDays(2)) | Out-Null; } catch { $liveRestoreError = $_.Exception.Message; }
Assert-Test "Restore to a point in the future: raised ($liveRestoreError)" { $liveRestoreError -like "Restore of environment*failed: HTTP 4*" };

Write-Section "Live: Backup-XrmInstance (M43)";
$backupLabel = "pdo-test-$(Get-Random -Minimum 10000 -Maximum 99999)";
$backup = Backup-XrmInstance -InstanceDomainName $targetName -BackupLabel $backupLabel -BackupDescription "PowerDataOps integration test";
Write-Host "  Backup response: $($backup | ConvertTo-Json -Depth 3 -Compress)" -ForegroundColor DarkGray;
Assert-Test "Backup created and returned" { $null -ne $backup };
$listedBackup = $null;
for ($attempt = 0; $attempt -lt 30 -and -not $listedBackup; $attempt++) {
    $listedBackup = Get-XrmBackup -InstanceDomainName $targetName -BackupLabel $backupLabel;
    if (-not $listedBackup) { Start-Sleep -Seconds 20; }
}
Assert-Test "Backup listed by Get-XrmBackup ($($listedBackup.backupPointDateTime))" { $null -ne $listedBackup };

Write-Section "Live: Set-XrmInstanceMode (M43)";
Set-XrmInstanceMode -InstanceDomainName $targetName -Mode AdminOnly;
$adminModeState = Wait-RuntimeState "AdminMode";
Assert-Test "AdminOnly: runtime state AdminMode ($adminModeState)" { $adminModeState -like "AdminMode after*" };
Set-XrmInstanceMode -InstanceDomainName $targetName -Mode Normal;
$normalModeState = Wait-RuntimeState "Enabled";
Assert-Test "Normal: runtime state Enabled ($normalModeState)" { $normalModeState -like "Enabled after*" };

Write-Section "Live: Restore-XrmInstance from the backup (H22, H28, M42)";
# A manual backup can be restored only some time after it is taken ("DatabaseNotAvailable"): the oldest backup of a previous run is used when there is one
$restoreLabel = $backupLabel;
$olderBackup = @(Get-XrmBackup -InstanceDomainName $targetName | Where-Object { $_.label -like "pdo-test-*" -and ([DateTime]::UtcNow - ([DateTimeOffset]$_.backupPointDateTime).UtcDateTime).TotalMinutes -gt 45 } | Sort-Object { ([DateTimeOffset]$_.backupPointDateTime).UtcDateTime }) | Select-Object -First 1;
if ($olderBackup) {
    $restoreLabel = $olderBackup.label;
}
$restoreWatch = [System.Diagnostics.Stopwatch]::StartNew();
$liveRestore = $null;
$liveRestoreError = $null;
while ($true) {
    try {
        $liveRestore = Restore-XrmInstance -SourceInstanceDomainName $targetName -BackupLabel $restoreLabel;
        break;
    }
    catch {
        $liveRestoreError = $_.Exception.Message;
        if ($liveRestoreError -notlike "*DatabaseNotAvailable*" -or $restoreWatch.Elapsed.TotalMinutes -gt 90) {
            break;
        }
        Write-Host "  Backup '$restoreLabel' not available yet: new attempt in 5 minutes" -ForegroundColor DarkGray;
        Start-Sleep -Seconds 300;
    }
}
$restoreWatch.Stop();
Write-Host "  Restore of '$restoreLabel': $($liveRestore | ConvertTo-Json -Depth 3 -Compress)" -ForegroundColor DarkGray;
Assert-Test "Restore of backup '$restoreLabel' accepted, watched to its end: Succeeded ($([int]$restoreWatch.Elapsed.TotalMinutes) min) $(if (-not $liveRestore) { $liveRestoreError })" { $liveRestore.Succeeded -and $liveRestore.State -in @("Succeeded", "Completed") };
if ((Get-RuntimeState) -ne "Enabled") {
    Set-XrmInstanceMode -InstanceDomainName $targetName -Mode Normal;
}
$afterRestoreState = Wait-RuntimeState "Enabled";
Assert-Test "Sandbox back in Normal mode after the restore ($afterRestoreState)" { $afterRestoreState -like "Enabled after*" };

Write-Section "Live: Copy-XrmInstance of the test instance onto the sandbox (H22, M42)";
$copyWatch = [System.Diagnostics.Stopwatch]::StartNew();
$liveCopy = $null;
$liveCopyError = $null;
try { $liveCopy = Copy-XrmInstance -SourceInstanceDomainName $sourceName -TargetInstanceDomainName $targetName -CopyType MinimalCopy; } catch { $liveCopyError = $_.Exception.Message; }
$copyWatch.Stop();
Write-Host "  Copy: $($liveCopy | ConvertTo-Json -Depth 3 -Compress)" -ForegroundColor DarkGray;
Assert-Test "Copy accepted, watched to its end: Succeeded ($([int]$copyWatch.Elapsed.TotalMinutes) min) $liveCopyError" { $liveCopy.Succeeded -and $liveCopy.State -in @("Succeeded", "Completed") };
if ((Get-RuntimeState) -ne "Enabled") {
    Set-XrmInstanceMode -InstanceDomainName $targetName -Mode Normal;
}
$afterCopyState = Wait-RuntimeState "Enabled";
Assert-Test "Sandbox back in Normal mode after the copy ($afterCopyState)" { $afterCopyState -like "Enabled after*" };

Write-TestSummary;
