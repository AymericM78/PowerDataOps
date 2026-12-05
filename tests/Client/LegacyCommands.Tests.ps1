<#
    Integration Test: older commands (lot 13: M6, M7, M8, M44, M45, B10, B20, B23, B26, B33)
    Export-XrmConnectionToXrmToolBox (escaped XML, OrganizationUrlName, secret encrypted in its own key), Invoke-XrmSqlCommand (client from the pipeline,
    token, column order), Out-GridView commands without an interactive session, Get-XrmThemes -Columns, Get-XrmUsersRoles without global variable,
    Write-HostAndLog (no empty line, Slack failure), browser favorites (session connection kept, admin center links, preview link).
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$module = Get-Module PowerDataOps;
$tempFolder = [System.IO.Path]::Combine([System.IO.Path]::GetTempPath(), "PdoLegacy$(Get-Random -Minimum 10000 -Maximum 99999)");
New-Item -ItemType Directory -Path $tempFolder -Force | Out-Null;

# ============================================================
# Export-XrmConnectionToXrmToolBox (M7, M44)
# ============================================================
Write-Section "Export-XrmConnectionToXrmToolBox";

$previousIsEncrypted = $Global:XrmContext.IsEncrypted;
& $module {
    function script:Get-XrmInstances {
        $instance = New-XrmInstance;
        $instance.Id = "11111111-2222-3333-4444-555555555555";
        $instance.Name = "contoso";
        $instance.UniqueName = "org1a2b3c";
        $instance.DisplayName = "R&D <Dev>";
        $instance.Url = "https://contoso.crm4.dynamics.com/";
        $instance;
    }
};
try {
    $Global:XrmContext.IsEncrypted = $false;
    $xtbFolder = [System.IO.Path]::Combine($tempFolder, "Xtb");
    New-Item -ItemType Directory -Path $xtbFolder -Force | Out-Null;
    $missingListError = $null;
    $xtbConnection = New-XrmConnection;
    $xtbConnection.AuthType = "ClientSecret";
    $xtbConnection.ApplicationId = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";
    # The secret appears in the URL too: Replace() on the whole string changed the URL (M7)
    $xtbConnection.ClientSecret = "contoso";
    try { Export-XrmConnectionToXrmToolBox -XrmConnection $xtbConnection -Name "Pdo" -XtbConnectionPath $xtbFolder; } catch { $missingListError = $_.Exception.Message; }
    Assert-Test "No connection list: actionable error ($missingListError)" { $missingListError -like "XrmToolBox connection list*not found*" };

    $listPath = [System.IO.Path]::Combine($xtbFolder, "MscrmTools.ConnectionsList.xml");
    Set-Content -Path $listPath -Value '<?xml version="1.0" encoding="utf-8"?><ConnectionsList><Files /></ConnectionsList>' -Encoding utf8;
    Export-XrmConnectionToXrmToolBox -XrmConnection $xtbConnection -Name "Pdo & Co" -XtbConnectionPath $xtbFolder;
    $connectionFile = [System.IO.Path]::Combine($xtbFolder, "Pdo & Co.xml");
    $xtbXml = $null;
    try { $xtbXml = [xml](Get-Content -LiteralPath $connectionFile -Raw); } catch { }
    Assert-Test "Connection file is valid XML with '&' and '<' in the names (M7)" { $null -ne $xtbXml };
    $detail = $xtbXml.CrmConnections.Connections.ConnectionDetail;
    Assert-Test "Display name escaped and read back: $($detail.EnvironmentHighlightingInfo.Text)" { $detail.EnvironmentHighlightingInfo.Text -eq "R&D <Dev>" -and $detail.ConnectionName -eq "Pdo & Co - R&D <Dev>" };
    Assert-Test "OrganizationUrlName is the domain name (M44: always empty)" { $detail.OrganizationUrlName -eq "contoso" };
    $exportedParameters = & $module { param($c) ConvertTo-XrmConnectionStringMapInternal -RawConnectionString $c } $detail.ConnectionString;
    $decryptedSecret = & $module { param($v) Unprotect-XrmToolBoxPassword -EncryptedPassword $v } $exportedParameters["clientsecret"].Value;
    Assert-Test "URL kept, secret encrypted in its own key ($($exportedParameters['url'].Value))" {
        $exportedParameters["url"].Value.TrimEnd('/') -eq "https://contoso.crm4.dynamics.com" -and $exportedParameters["clientsecret"].Value -ne "contoso" -and $decryptedSecret -eq "contoso";
    };
    Assert-Test "Credentials of -XrmConnection (M44: the type was read on the current connection)" { $exportedParameters["authtype"].Value -eq "ClientSecret" -and $exportedParameters["clientid"].Value -eq "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee" };
    Export-XrmConnectionToXrmToolBox -XrmConnection $xtbConnection -Name "Pdo & Co" -XtbConnectionPath $xtbFolder;
    $list = [xml](Get-Content -LiteralPath $listPath -Raw);
    Assert-Test "Listed once in the connection list after two exports" { @($list.ConnectionsList.Files.ConnectionFile).Count -eq 1 -and $list.ConnectionsList.Files.ConnectionFile.Name -eq "Pdo & Co" };
}
finally {
    $Global:XrmContext.IsEncrypted = $previousIsEncrypted;
    Import-Module "$PSScriptRoot\..\..\PowerDataOps.psd1" -Force -DisableNameChecking;
    $module = Get-Module PowerDataOps;
}

# ============================================================
# Out-GridView commands without an interactive session (B23)
# ============================================================
Write-Section "Out-GridView without an interactive session (B23)";
$pwshPath = [System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName;
$manifestPath = [System.IO.Path]::GetFullPath([System.IO.Path]::Combine($PSScriptRoot, "..", "..", "PowerDataOps.psd1"));
$gridOutput = & $pwshPath -NoProfile -NonInteractive -Command "Import-Module '$manifestPath' -DisableNameChecking 3>`$null 6>`$null | Out-Null; foreach (`$command in @('Select-XrmSolutions', 'Get-XrmPluginTraces')) { try { & `$command | Out-Null; 'no error' } catch { `$_.Exception.Message } }" 2>&1;
$gridMessages = @($gridOutput | Where-Object { $_ -like "*grid*" -or $_ -eq "no error" });
Assert-Test "Select-XrmSolutions and Get-XrmPluginTraces with -NonInteractive: error instead of a blocked grid ($($gridMessages -join ' / '))" {
    $gridMessages.Count -eq 2 -and @($gridMessages | Where-Object { $_ -like "*shows a grid (Out-GridView), which this session cannot show: PowerShell was started with -NonInteractive.*" }).Count -eq 2;
};

# ============================================================
# Invoke-XrmSqlCommand (M8, M45)
# ============================================================
Write-Section "Invoke-XrmSqlCommand";
$tdsEnabled = (Get-XrmOrganizationDbSetting -XrmClient $Global:XrmClient -Name "EnableTDSEndpoint") -eq "true";
if (-not $tdsEnabled) {
    Write-Host "  [SKIP] TDS endpoint disabled on the instance: Invoke-XrmSqlCommand not run" -ForegroundColor Yellow;
}
else {
    $client = $Global:XrmClient;
    $sqlRows = $null;
    $sqlError = $null;
    try {
        # The begin block checked $Global:XrmClient, not the client of the pipeline (M45)
        $Global:XrmClient = $null;
        $sqlRows = @($client | Invoke-XrmSqlCommand -Command "SELECT TOP 2 name, accountid FROM account");
    }
    catch { $sqlError = $_.Exception.Message; }
    finally { $Global:XrmClient = $client; }
    Assert-Test "Client from the pipeline, without global client: rows read ($($sqlRows.Count) rows) $sqlError" { $null -eq $sqlError -and $sqlRows.Count -ge 1 };
    Assert-Test "Columns in the order of the statement" { $sqlRows.Count -eq 0 -or ($sqlRows[0].PSObject.Properties.Name -join ",") -eq "name,accountid" };
    $badSqlError = $null;
    try { $client | Invoke-XrmSqlCommand -Command "SELECT pdo_doesnotexist FROM account" | Out-Null; } catch { $badSqlError = $_.Exception.Message; }
    $afterError = @($client | Invoke-XrmSqlCommand -Command "SELECT TOP 1 name FROM account");
    Assert-Test "Failed statement raised, next statement runs (connection closed in finally)" { $null -ne $badSqlError -and $afterError.Count -eq 1 };

    # A client connected with an access token has no CurrentAccessToken to give (M8)
    $savedClient = $Global:XrmClient;
    $savedContext = $Global:XrmContext;
    $token = $client.CurrentAccessToken;
    try {
        $tokenClient = New-XrmClient -Url $client.ConnectedOrgUriActual.GetLeftPart([System.UriPartial]::Authority) -AccessToken $token -Quiet;
        $noTokenError = $null;
        try { $tokenClient | Invoke-XrmSqlCommand -Command "SELECT TOP 1 name FROM account" | Out-Null; } catch { $noTokenError = $_.Exception.Message; }
        Assert-Test "Client connected by token: actionable error ($noTokenError)" { $noTokenError -like "*pass -AccessToken*" };
        $tokenRows = @($tokenClient | Invoke-XrmSqlCommand -Command "SELECT TOP 1 name FROM account" -AccessToken $token);
        Assert-Test "Client connected by token with -AccessToken: rows read" { $tokenRows.Count -eq 1 };
    }
    finally {
        $Global:XrmClient = $savedClient;
        $Global:XrmContext = $savedContext;
    }
}

# ============================================================
# Get-XrmThemes -Columns (B10), Get-XrmUsersRoles (B20)
# ============================================================
Write-Section "Get-XrmThemes -Columns, Get-XrmUsersRoles";
$themes = @(Get-XrmThemes -XrmClient $Global:XrmClient -Columns "name");
Assert-Test "Get-XrmThemes -Columns name: only the asked column read (B10)" { $themes.Count -ge 1 -and $themes[0].name -and -not $themes[0].PSObject.Properties["maincolor"] };
Remove-Variable -Name UsersRoles -Scope Global -ErrorAction SilentlyContinue;
$usersQuery = New-XrmQueryExpression -LogicalName "systemuser" -Columns "fullname" -TopCount 2 | Add-XrmQueryCondition -Field "isdisabled" -Condition Equal -Values $false;
$firstRoles = @(Get-XrmUsersRoles -XrmClient $Global:XrmClient -Query $usersQuery);
$secondRoles = @(Get-XrmUsersRoles -XrmClient $Global:XrmClient -Query $usersQuery);
Assert-Test "Same result twice, no global variable (B20: it grew in `$Global:UsersRoles) ($($firstRoles.Count) / $($secondRoles.Count))" { $firstRoles.Count -eq $secondRoles.Count -and -not (Get-Variable -Name UsersRoles -Scope Global -ErrorAction SilentlyContinue) };

# ============================================================
# Write-HostAndLog (B26)
# ============================================================
Write-Section "Write-HostAndLog";
$logPath = [System.IO.Path]::Combine($tempFolder, "test.log");
$previousSlackUrl = $env:SLACKURL;
try {
    Write-HostAndLog "first" -LogFilePath $logPath 6>$null;
    Write-HostAndLog "second part" -NoNewline -NoTimeStamp -LogFilePath $logPath 6>$null;
    Write-HostAndLog " end" -NoTimeStamp -LogFilePath $logPath 6>$null;
    # A Slack URL that cannot be reached: the warning is still logged, no error
    $env:SLACKURL = "https://pdo-unreachable.invalid/hook";
    $slackError = $null;
    try { Write-HostAndLog "warning" -Level WARN -LogFilePath $logPath -ErrorAction Stop 6>$null; } catch { $slackError = $_.Exception.Message; }
    $logLines = @(Get-Content -LiteralPath $logPath);
    Assert-Test "No empty line between entries, -NoNewline kept on one line ($($logLines.Count) lines)" { $logLines.Count -eq 3 -and $logLines[1] -eq "[INFO] - second part[INFO] -  end" -and @($logLines | Where-Object { $_ -eq "" }).Count -eq 0 };
    Assert-Test "Slack unreachable: no error, warning logged ($slackError)" { $null -eq $slackError -and $logLines[2] -like "*warning" };
}
finally {
    if ($null -eq $previousSlackUrl) { Remove-Item Env:SLACKURL -ErrorAction SilentlyContinue; } else { $env:SLACKURL = $previousSlackUrl; }
}

# Azure DevOps: a SUCCESS message ended the task (##vso[task.complete]); now a section line
$previousTeamProject = $env:SYSTEM_TEAMPROJECT;
try {
    $env:SYSTEM_TEAMPROJECT = "pdo-test";
    $pipelineOutput = (Write-HostAndLog "deployed" -Level SUCCESS -NoTimeStamp -LogFilePath $logPath 6>&1 | Out-String);
}
finally {
    $env:SYSTEM_TEAMPROJECT = $previousTeamProject;
}
Assert-Test "Azure DevOps SUCCESS: ##[section] line, no ##vso[task.complete] ($($pipelineOutput.Trim()))" { $pipelineOutput -like "*##``[section``]deployed*" -and $pipelineOutput -notlike "*task.complete*" };

# ============================================================
# Log rotation (decision of 2026-12-05)
# ============================================================
Write-Section "Log rotation";
$rotationFolder = [System.IO.Path]::Combine($tempFolder, "logs");
New-Item -ItemType Directory -Path $rotationFolder -Force | Out-Null;
function New-TestLogFile([string]$Name, [int]$AgeInDays) {
    $path = [System.IO.Path]::Combine($rotationFolder, $Name);
    Set-Content -LiteralPath $path -Value "log";
    (Get-Item -LiteralPath $path).LastWriteTime = (Get-Date).AddDays(-$AgeInDays);
    return $path;
}
$moduleScope = Get-Module PowerDataOps;
$oldLog = New-TestLogFile "old.log" 40; $recentLog = New-TestLogFile "recent.log" 5; $oldText = New-TestLogFile "old.txt" 40;
& $moduleScope { param($folder) Remove-XrmOldLogsInternal -FolderPath $folder -RetentionDays "" } $rotationFolder;
Assert-Test "Default 30 days: log of 40 days deleted, log of 5 days and other files kept" { -not (Test-Path $oldLog) -and (Test-Path $recentLog) -and (Test-Path $oldText) };
$oldLog = New-TestLogFile "old.log" 40;
& $moduleScope { param($folder) Remove-XrmOldLogsInternal -FolderPath $folder -RetentionDays "0" } $rotationFolder;
& $moduleScope { param($folder) Remove-XrmOldLogsInternal -FolderPath $folder -RetentionDays "60" } $rotationFolder;
Assert-Test "PDO_LOG_RETENTION_DAYS 0 keeps every log, 60 keeps a log of 40 days" { Test-Path $oldLog };
$rotationWarning = & $moduleScope { param($folder) Remove-XrmOldLogsInternal -FolderPath $folder -RetentionDays "abc" } $rotationFolder 3>&1 | Out-String;
Assert-Test "Not a number: warning, 30 days applied ($($rotationWarning.Trim()))" { $rotationWarning -like "*PDO_LOG_RETENTION_DAYS*" -and -not (Test-Path $oldLog) };

# At module load, on the module's own folder: a child pwsh with APPDATA in the test folder (the user's logs are never touched)
$childAppData = [System.IO.Path]::Combine($tempFolder, "appdata");
$childLogFolder = [System.IO.Path]::Combine($childAppData, "PowerDataOps", "Logs");
New-Item -ItemType Directory -Path $childLogFolder -Force | Out-Null;
$childModulePath = (Resolve-Path "$PSScriptRoot\..\..\PowerDataOps.psd1").Path;
$childCommand = "Import-Module '$childModulePath' -DisableNameChecking 6>`$null 3>`$null | Out-Null; 'PDO-RESULT:' + `$Global:LogFolderPath";
$previousAppData = $env:APPDATA; $previousRetention = $env:PDO_LOG_RETENTION_DAYS;
try {
    $env:APPDATA = $childAppData;
    $childOld = [System.IO.Path]::Combine($childLogFolder, "old.log");
    Set-Content -LiteralPath $childOld -Value "log"; (Get-Item -LiteralPath $childOld).LastWriteTime = (Get-Date).AddDays(-40);
    $env:PDO_LOG_RETENTION_DAYS = "0";
    $keptOutput = & pwsh -NoProfile -Command $childCommand 2>&1;
    $keptAtLoad = Test-Path -LiteralPath $childOld;
    $env:PDO_LOG_RETENTION_DAYS = $null;
    $loadOutput = & pwsh -NoProfile -Command $childCommand 2>&1;
    $deletedAtLoad = -not (Test-Path -LiteralPath $childOld);
}
finally {
    $env:APPDATA = $previousAppData; $env:PDO_LOG_RETENTION_DAYS = $previousRetention;
}
$childLine = @($loadOutput | Where-Object { "$_" -like "PDO-RESULT:*" }) | Select-Object -Last 1;
Assert-Test "Module load: log folder of the child in the test folder ($childLine)" { "$childLine" -eq "PDO-RESULT:$childLogFolder" };
Assert-Test "Module load with PDO_LOG_RETENTION_DAYS=0: log of 40 days kept" { $keptAtLoad };
Assert-Test "Module load without PDO_LOG_RETENTION_DAYS: log of 40 days deleted" { $deletedAtLoad };

# ============================================================
# Browser favorites (M6, B33)
# ============================================================
Write-Section "Browser favorites";
$favorites = & $module {
    param($client)
    $script:pdoRealClient = $client;
    function script:Get-XrmInstances {
        $instance = New-XrmInstance;
        $instance.Id = "11111111-2222-3333-4444-555555555555";
        $instance.Name = "contoso";
        $instance.DisplayName = "Contoso";
        $instance.Url = $script:pdoRealClient.ConnectedOrgUriActual.GetLeftPart([System.UriPartial]::Authority);
        $instance;
    }
    # Stands for a connection to the instance: New-XrmClient replaces the session connection
    function script:New-XrmClient {
        $Global:XrmClient = $null;
        $Global:XrmContext = $null;
        return $script:pdoRealClient;
    }
    $root = Get-DefaultBookmark 6>$null;
    $root = Get-XrmFavorites -RootBookmark $root 6>$null;
    $root;
} $Global:XrmClient;
$sessionKept = [object]::ReferenceEquals($Global:XrmClient, (& $module { $script:pdoRealClient })) -and $null -ne $Global:XrmContext;
Import-Module "$PSScriptRoot\..\..\PowerDataOps.psd1" -Force -DisableNameChecking;
Assert-Test "Session connection kept after the favorites (M6: replaced for each instance)" { $sessionKept };
$dataverseFolder = $favorites.GetChild("Dataverse");
$powerPlatformFolder = $favorites.GetChild("Power Platform");
Assert-Test "Preview link in the Dataverse folder, once in the Power Platform folder (B33)" {
    @($dataverseFolder.children | Where-Object { $_.name -eq "Power Apps Maker (Preview)" }).Count -eq 1 -and @($powerPlatformFolder.children | Where-Object { $_.name -eq "Power Apps Maker (Preview)" }).Count -eq 1;
};
$adminLinks = @($dataverseFolder.GetChild("Contoso").GetChild("Admin Center").children | ForEach-Object { $_.url });
# Addresses checked in a browser on 2026-12-05: environment id for the environment page, organization id for the three others
$orgId = $Global:XrmClient.ConnectedOrgId.Guid;
$envId = "11111111-2222-3333-4444-555555555555";
$expectedLinks = @(
    "https://admin.powerplatform.microsoft.com/environments/environment/$envId/hub",
    "https://admin.powerplatform.microsoft.com/environments/$orgId/Settings",
    "https://admin.powerplatform.microsoft.com/environments/$orgId/$envId/users",
    "https://admin.powerplatform.microsoft.com/environments/$orgId/appusers"
);
Assert-Test "Admin center links: environment id for the environment page, organization id for Settings, Users, App Users ($($adminLinks.Count) links)" {
    ($adminLinks -join "|") -eq ($expectedLinks -join "|");
};

Write-Section "Cleanup";
Remove-Item -LiteralPath $tempFolder -Recurse -Force -ErrorAction SilentlyContinue;
Assert-Test "Temporary folder removed" { -not (Test-Path -LiteralPath $tempFolder) };

Write-TestSummary;
