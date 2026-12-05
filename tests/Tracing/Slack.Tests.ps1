<#
    Integration Test: Write-XrmMessageToSlack
    Offline: Invoke-RestMethod is replaced by a stand-in in the module scope, which records the call; no webhook is called, no network.
    Checked: URL (parameter or SLACKURL), POST of a JSON body (username, text, icon_emoji), bot name of an Azure DevOps release or build,
    error of the call raised to the caller, Write-HostAndLog warnings sent this way when SLACKURL is set.
    The module is imported again at the end: the stand-in goes with it.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$module = Get-Module PowerDataOps;
$fakeUrl = "https://hooks.slack.invalid/services/pdo-test";

$savedEnvironment = @{};
foreach ($name in @("SLACKURL", "RELEASE_DEFINITIONNAME", "BUILD_DEFINITIONNAME", "SYSTEM_TEAMPROJECT")) {
    $savedEnvironment[$name] = [System.Environment]::GetEnvironmentVariable($name);
}
function Clear-PipelineVariables {
    $env:RELEASE_DEFINITIONNAME = $null;
    $env:BUILD_DEFINITIONNAME = $null;
}
function Get-SlackCalls { return , @(& $module { $script:pdoSlack.Calls.ToArray() }); }
function Reset-SlackCalls { & $module { $script:pdoSlack.Calls.Clear(); $script:pdoSlack.Fail = $null; } }

& $module {
    $script:pdoSlack = @{ Calls = [System.Collections.Generic.List[object]]::new(); Fail = $null };
    function script:Invoke-RestMethod {
        # pdo-slack-stand-in
        param($Uri, $Method, $Body, $ContentType)
        $script:pdoSlack.Calls.Add([PSCustomObject]@{ Uri = [string]$Uri; Method = [string]$Method; Body = [string]$Body; ContentType = [string]$ContentType });
        if ($script:pdoSlack.Fail) {
            throw $script:pdoSlack.Fail;
        }
        return "ok";
    }
};
try {
    $standInActive = (& $module { (Get-Command Invoke-RestMethod).CommandType -eq "Function" -and (Get-Command Invoke-RestMethod).ScriptBlock.ToString() -like "*pdo-slack-stand-in*" });
    Assert-Test "Stand-in active in the module scope (no webhook called)" { $standInActive };
    if (-not $standInActive) {
        throw "Invoke-RestMethod stand-in not active: the Slack tests are not run.";
    }
    Clear-PipelineVariables;
    $env:SYSTEM_TEAMPROJECT = $null;

    # ============================================================
    Write-Section "Message, URL and body";
    # ============================================================
    $messageText = "Solution ""pdo_core"" imported`nsecond line";
    $output = Write-XrmMessageToSlack -SlackUrl $fakeUrl -BotName "PDO bot" -Message $messageText -Emoji ":rocket:";
    $calls = Get-SlackCalls;
    $body = $(if ($calls.Count -eq 1) { $calls[0].Body | ConvertFrom-Json } else { $null });
    Assert-Test "One POST to the given URL, JSON content type, nothing returned" {
        $calls.Count -eq 1 -and $calls[0].Uri -eq $fakeUrl -and $calls[0].Method -eq "Post" -and $calls[0].ContentType -eq "application/json" -and $null -eq $output;
    };
    Assert-Test "Body: username, text (quotes and line break kept), icon_emoji" {
        $null -ne $body -and $body.username -eq "PDO bot" -and $body.text -eq $messageText -and $body.icon_emoji -eq ":rocket:";
    };

    Reset-SlackCalls;
    $env:SLACKURL = "$fakeUrl/from-environment";
    Write-XrmMessageToSlack -Message "default url";
    $calls = Get-SlackCalls;
    $body = $calls[0].Body | ConvertFrom-Json;
    Assert-Test "Default URL: SLACKURL; default bot name DevOps, empty emoji" { $calls.Count -eq 1 -and $calls[0].Uri -eq "$fakeUrl/from-environment" -and $body.username -eq "DevOps" -and $body.icon_emoji -eq "" };

    # ============================================================
    Write-Section "Bot name in an Azure DevOps pipeline";
    # ============================================================
    Reset-SlackCalls;
    $env:RELEASE_DEFINITIONNAME = "Deploy PDO";
    $env:BUILD_DEFINITIONNAME = "Build PDO";
    Write-XrmMessageToSlack -SlackUrl $fakeUrl -Message "release";
    $env:RELEASE_DEFINITIONNAME = $null;
    Write-XrmMessageToSlack -SlackUrl $fakeUrl -Message "build";
    $env:BUILD_DEFINITIONNAME = "Build PDO";
    Write-XrmMessageToSlack -SlackUrl $fakeUrl -BotName "Custom bot" -Message "custom";
    Clear-PipelineVariables;
    $calls = Get-SlackCalls;
    $names = @($calls | ForEach-Object { ($_.Body | ConvertFrom-Json).username });
    Assert-Test "Release definition first, then build definition, explicit bot name kept ($($names -join ' / '))" {
        $names.Count -eq 3 -and $names[0] -eq "Release Deploy PDO" -and $names[1] -eq "Build Build PDO" -and $names[2] -eq "Custom bot";
    };

    # ============================================================
    Write-Section "Errors";
    # ============================================================
    Reset-SlackCalls;
    & $module { $script:pdoSlack.Fail = "pdo webhook refused"; };
    $slackError = $null;
    try { Write-XrmMessageToSlack -SlackUrl $fakeUrl -Message "refused" -ErrorAction Stop; } catch { $slackError = $_.Exception.Message; }
    Assert-Test "Failed call: error raised to the caller ($slackError)" { $slackError -eq "pdo webhook refused" };

    # ============================================================
    Write-Section "Write-HostAndLog warnings sent to Slack";
    # ============================================================
    Reset-SlackCalls;
    $logPath = [System.IO.Path]::Combine([System.IO.Path]::GetTempPath(), "pdo-slack-$([Guid]::NewGuid().ToString('N').Substring(0, 8)).log");
    $env:SLACKURL = $fakeUrl;
    Write-HostAndLog "pdo info" -LogFilePath $logPath -NoTimeStamp 6>$null;
    Write-HostAndLog "pdo warning" -Level WARN -LogFilePath $logPath -NoTimeStamp 6>$null;
    Write-HostAndLog "pdo failure" -Level FAIL -LogFilePath $logPath -NoTimeStamp 6>$null;
    $calls = Get-SlackCalls;
    $texts = @($calls | ForEach-Object { ($_.Body | ConvertFrom-Json).text });
    Assert-Test "WARN and FAIL sent with their level, INFO not sent ($($texts -join ' / '))" {
        $texts.Count -eq 2 -and $texts[0] -eq "[WARN] pdo warning" -and $texts[1] -eq "<!channel> [FAIL] pdo failure";
    };
    Reset-SlackCalls;
    & $module { $script:pdoSlack.Fail = "pdo webhook down"; };
    $logError = $null;
    try { Write-HostAndLog "pdo warning 2" -Level WARN -LogFilePath $logPath -NoTimeStamp -ErrorAction Stop 6>$null; } catch { $logError = $_.Exception.Message; }
    Assert-Test "Slack call failing under Write-HostAndLog: no error, the line is logged" {
        $null -eq $logError -and (Get-SlackCalls).Count -eq 1 -and (Get-Content -LiteralPath $logPath -Raw) -like "*pdo warning 2*";
    };
    Remove-Item -LiteralPath $logPath -Force -ErrorAction SilentlyContinue;
}
finally {
    foreach ($name in $savedEnvironment.Keys) {
        if ($null -eq $savedEnvironment[$name]) {
            Remove-Item -Path "Env:$name" -ErrorAction SilentlyContinue;
        }
        else {
            Set-Item -Path "Env:$name" -Value $savedEnvironment[$name];
        }
    }
    # Drops the stand-in
    Import-Module "$PSScriptRoot\..\..\PowerDataOps.psd1" -Force -DisableNameChecking;
    $module = Get-Module PowerDataOps;
}
Assert-Test "Stand-in removed: Invoke-RestMethod is the cmdlet again in the module scope" { (& $module { (Get-Command Invoke-RestMethod).CommandType }) -eq "Cmdlet" };
Assert-Test "Environment variables put back" {
    @($savedEnvironment.Keys | Where-Object { [System.Environment]::GetEnvironmentVariable($_) -ne $savedEnvironment[$_] }).Count -eq 0;
};

Write-TestSummary;
