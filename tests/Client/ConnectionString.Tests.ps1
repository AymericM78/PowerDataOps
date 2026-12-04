<#
    Integration Test: connection strings from configuration files and logging (brief lot 8: C01, C02)
    Get-XrmConnectionString, New-XrmClient -ConfigPath -ConnectionName, Write-HostAndLog -LogFilePath, version shown at module load.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$folder = Join-Path ([System.IO.Path]::GetTempPath()) "pdo-config-$([Guid]::NewGuid().ToString('N').Substring(0, 8))";
New-Item -ItemType Directory -Path $folder | Out-Null;

# ============================================================
# Get-XrmConnectionString
# ============================================================
Write-Section "Get-XrmConnectionString";

$standalonePath = Join-Path $folder "connectionStrings.config";
@"
<?xml version="1.0" encoding="utf-8"?>
<connectionStrings>
  <add name="Dev" connectionString="AuthType=OAuth;Url=https://dev.example.crm4.dynamics.com;LoginPrompt=Auto" />
  <add name="Test" connectionString="AuthType=OAuth;Url=https://test.example.crm4.dynamics.com;LoginPrompt=Auto" />
</connectionStrings>
"@ | Set-Content -Path $standalonePath;
$appConfigPath = Join-Path $folder "app.config";
@"
<?xml version="1.0" encoding="utf-8"?>
<configuration>
  <connectionStrings>
    <add name="Prod" connectionString="AuthType=OAuth;Url=https://prod.example.crm4.dynamics.com;LoginPrompt=Auto" />
  </connectionStrings>
</configuration>
"@ | Set-Content -Path $appConfigPath;

Assert-Test "connectionStrings.config: entry read" { (Get-XrmConnectionString -ConfigPath $standalonePath -Name "Test") -eq "AuthType=OAuth;Url=https://test.example.crm4.dynamics.com;LoginPrompt=Auto" };
Assert-Test "Name compared without case" { (Get-XrmConnectionString -ConfigPath $standalonePath -Name "dev") -like "*dev.example*" };
Assert-Test "app.config (<configuration><connectionStrings>): entry read" { (Get-XrmConnectionString -ConfigPath $appConfigPath -Name "Prod") -like "*prod.example*" };
Assert-Test "Host shown with Out-XrmConnectionStringParameter" { (Get-XrmConnectionString -ConfigPath $standalonePath -Name "Dev" | Out-XrmConnectionStringParameter -ParameterName "Url") -eq "https://dev.example.crm4.dynamics.com" };

$missingEntry = $null;
try { Get-XrmConnectionString -ConfigPath $standalonePath -Name "Missing" | Out-Null; } catch { $missingEntry = $_.Exception.Message; }
Assert-Test "Unknown entry: error listing the available names" { $missingEntry -like "*Missing*not found*Dev, Test*" };
$missingFile = $null;
try { Get-XrmConnectionString -ConfigPath (Join-Path $folder "none.config") -Name "Dev" | Out-Null; } catch { $missingFile = $_.Exception.Message; }
Assert-Test "Unknown file: error" { $missingFile -like "*not found*" };

# ============================================================
# New-XrmClient -ConfigPath -ConnectionName
# ============================================================
Write-Section "New-XrmClient -ConfigPath -ConnectionName";

if ([string]::IsNullOrWhiteSpace($env:PDO_TEST_CONNECTIONSTRING)) {
    Write-Host "  [SKIP] PDO_TEST_CONNECTIONSTRING not set: interactive connections are not tested here" -ForegroundColor Yellow;
}
else {
    $secretConfigPath = Join-Path $folder "secret.config";
    $escaped = [System.Security.SecurityElement]::Escape($env:PDO_TEST_CONNECTIONSTRING);
    "<connectionStrings><add name=`"PdoTest`" connectionString=`"$escaped`" /></connectionStrings>" | Set-Content -Path $secretConfigPath;
    try {
        $client = New-XrmClient -ConfigPath $secretConfigPath -ConnectionName "PdoTest" -Quiet;
        Assert-Test "Connected through the configuration file" { $client.IsReady -and $null -ne (Get-XrmWhoAmI -XrmClient $client) };
    }
    finally {
        Remove-Item -Path $secretConfigPath -Force -ErrorAction SilentlyContinue;
    }
    $bothError = $null;
    try { New-XrmClient -ConnectionString "Url=https://x.crm.dynamics.com" -ConfigPath $standalonePath -ConnectionName "Dev" -Quiet | Out-Null; } catch { $bothError = $_.Exception.Message; }
    Assert-Test "ConnectionString with ConfigPath: error" { $bothError -like "*either*" };
}

# ============================================================
# Encrypted connection strings (XrmToolBox format), H8
# ============================================================
Write-Section "Encrypted connection string";

$module = Get-Module PowerDataOps;
$wrongLengths = @(1, 15, 16, 17, 31, 32, 33, 40, 64, 100 | Where-Object {
        $clearText = "aB3~é-".PadRight($_, "x").Substring(0, $_);
        $roundTrip = & $module { param($text) Unprotect-XrmToolBoxPassword -EncryptedPassword (Protect-XrmToolBoxPassword -Password $text) } $clearText;
        $roundTrip -cne $clearText;
    });
Assert-Test "Secrets of 1 to 100 characters decrypted whole (wrong: $($wrongLengths -join ', '))" { $wrongLengths.Count -eq 0 };

$clearSecret = "0123456789abcdefghijklmnopqrstuvwxyz~-._";
$encryptedSecret = & $module { param($text) Protect-XrmToolBoxPassword -Password $text } $clearSecret;
$repaired = & $module { param($text) Repair-XrbConnectionString -ConnectionString $text } "AuthType=ClientSecret;Url=https://x.crm.dynamics.com;ClientId=$([Guid]::Empty);ClientSecret=$encryptedSecret";
Assert-Test "ClientSecret of 40 characters restored in the connection string" { ($repaired | Out-XrmConnectionStringParameter -ParameterName "ClientSecret") -ceq $clearSecret };

# ============================================================
# One parser for connection strings (defect batch 7: S3, M1, M2, M3, M5, M4, H23)
# ============================================================
Write-Section "Connection string parser (S3, M1-M3, M5)";

# Parser of the Dataverse SDK (internal): what ServiceClient really reads
$sdkToDictionary = [Microsoft.PowerPlatform.Dataverse.Client.ServiceClient].Assembly.GetType("Microsoft.PowerPlatform.Dataverse.Client.InternalExtensions.BaseTypeExtensions").GetMethod("ToDictionary", [System.Reflection.BindingFlags]"Static,Public,NonPublic");
function Read-SdkConnectionString([string] $Text) { $values = $sdkToDictionary.Invoke($null, @($Text)); return $values; }

Assert-Test "M3: name without case (url=)" { ("url=https://a.crm.dynamics.com;" | Out-XrmConnectionStringParameter -ParameterName "Url") -eq "https://a.crm.dynamics.com" };
Assert-Test "M3: ReplyUrl before Url does not hide Url" { ("ReplyUrl=http://localhost;Url=https://b.crm.dynamics.com" | Out-XrmConnectionStringParameter -ParameterName "Url") -eq "https://b.crm.dynamics.com" };
Assert-Test "M3: spaces around '=' and ';'" { ("Url = https://c.crm.dynamics.com ; AuthType=OAuth" | Out-XrmConnectionStringParameter -ParameterName "Url") -eq "https://c.crm.dynamics.com" };
Assert-Test "M3: alias (AppId for ClientId, User Name for UserName)" {
    ("AppId=abc;User Name=u@x.com" | Out-XrmConnectionStringParameter -ParameterName "ClientId") -eq "abc" -and ("AppId=abc;User Name=u@x.com" | Out-XrmConnectionStringParameter -ParameterName "UserName") -eq "u@x.com";
};
Assert-Test "M1: quoted value with ';' read whole" { ("Url=https://x.crm.dynamics.com;Password=`"zz;yy`"" | Out-XrmConnectionStringParameter -ParameterName "Password") -eq "zz;yy" };
$missingError = $null;
try { "Url=https://x.crm.dynamics.com" | Out-XrmConnectionStringParameter -ParameterName "ClientSecret" -RaiseErrorIfMising | Out-Null; } catch { $missingError = $_.Exception.Message; }
Assert-Test "Missing parameter: `$null, or an error with -RaiseErrorIfMising" { $null -eq ("Url=https://x.crm.dynamics.com" | Out-XrmConnectionStringParameter -ParameterName "ClientSecret") -and $missingError -like "*ClientSecret*" };
$formatError = $null;
try { "Url=https://x.crm.dynamics.com;Password=zz;yy;" | Out-XrmConnectionStringParameter -ParameterName "Url" | Out-Null; } catch { $formatError = $_.Exception.Message; }
Assert-Test "Unquoted value with ';': error that does not show the value ($formatError)" { $formatError -like "Invalid connection string*" -and $formatError -notlike "*zz*" -and $formatError -notlike "*yy*" };

$resolved = & $module { Resolve-XrmClientConnectionStringInternal -ConnectionString "AuthType=Office365;Url=https://x.crm.dynamics.com;Username=admin@Office365Lab;Password=MyOffice365Pwd" };
$resolvedValues = Read-SdkConnectionString $resolved;
Assert-Test "M2: Office365 becomes OAuth, user name and password unchanged (read by the SDK)" {
    $resolvedValues["authtype"] -eq "OAuth" -and $resolvedValues["username"] -eq "admin@Office365Lab" -and $resolvedValues["password"] -eq "MyOffice365Pwd";
};
$resolvedLower = & $module { Resolve-XrmClientConnectionStringInternal -ConnectionString "authtype=office365;url=https://x.crm.dynamics.com;username=u@x.com;password=p" };
Assert-Test "M2: authtype=office365 in lower case becomes OAuth too" { (Read-SdkConnectionString $resolvedLower)["authtype"] -eq "OAuth" };
$resolvedQuoted = & $module { Resolve-XrmClientConnectionStringInternal -ConnectionString "Url=https://x.crm.dynamics.com;Username=u@x.com" };
Assert-Test "Interactive completion kept (AppId, RedirectUri, LoginPrompt)" { $v = Read-SdkConnectionString $resolvedQuoted; $v["authtype"] -eq "OAuth" -and $v["appid"] -and $v["redirecturi"] -and $v["loginprompt"] -eq "Auto" };

$savedContext = $Global:XrmContext;
try {
    $Global:XrmContext = New-XrmContext;
    $instance = [PSCustomObject]@{ Url = "https://x.crm.dynamics.com"; ParentConnection = $null; ConnectionString = "AuthType=ClientSecret;ClientSecret=pdoTraceSecret42" };

    $Global:XrmContext.CurrentConnection.AuthType = "OAuth";
    $Global:XrmContext.CurrentConnection.UserName = "u@x.com";
    $Global:XrmContext.CurrentConnection.Password = "pa;ss`"word";
    $oauthValues = Read-SdkConnectionString ($instance | Out-XrmConnectionString);
    Assert-Test "M5: OAuth with user name and password keeps them, M1: password with ';' and '`"' read whole by the SDK" {
        $oauthValues["authtype"] -eq "OAuth" -and $oauthValues["username"] -eq "u@x.com" -and $oauthValues["password"] -eq "pa;ss`"word" -and $oauthValues["url"] -eq "https://x.crm.dynamics.com";
    };

    $Global:XrmContext.CurrentConnection.AuthType = "ClientSecret";
    $Global:XrmContext.CurrentConnection.ApplicationId = [Guid]::Empty.ToString();
    $Global:XrmContext.CurrentConnection.ClientSecret = "se;cret";
    $Global:XrmContext.IsEncrypted = $true;
    $encryptedString = $instance | Out-XrmConnectionString;
    $decrypted = Read-SdkConnectionString (& $module { param($text) Repair-XrbConnectionString -ConnectionString $text } $encryptedString);
    Assert-Test "Encrypted output: secret protected, restored whole by Repair-XrbConnectionString" { (Read-SdkConnectionString $encryptedString)["clientsecret"] -ne "se;cret" -and $decrypted["clientsecret"] -eq "se;cret" };
    $Global:XrmContext.IsEncrypted = $false;

    $parent = New-XrmConnection;
    $parent.AuthType = "Certificate";
    $parent.ApplicationId = "11111111-1111-1111-1111-111111111111";
    $parent.CertificateThumbprint = "ABCDEF";
    $instanceWithParent = [PSCustomObject]@{ Url = "https://y.crm.dynamics.com"; ParentConnection = $parent };
    $parentValues = Read-SdkConnectionString ($instanceWithParent | Out-XrmConnectionString);
    Assert-Test "M5: credentials of the instance's ParentConnection used" { $parentValues["authtype"] -eq "Certificate" -and $parentValues["thumbprint"] -eq "ABCDEF" -and $parentValues["clientid"] -eq $parent.ApplicationId };

    # ============================================================
    Write-Section "Secrets in the verbose trace (M4)";
    # ============================================================
    $records = @(Out-XrmConnectionString -XrmInstance $instance -Verbose 6>&1 4>&1);
    $traceText = ($records | Where-Object { $_ -isnot [string] } | ForEach-Object { "$_" }) -join "`n";
    Assert-Test "Parameter traced, secret of the object masked" { $traceText -like "*Param : XrmInstance*ClientSecret=****" -and $traceText -notlike "*pdoTraceSecret42*" -and $traceText -notlike "*se;cret*" };
}
finally {
    $Global:XrmContext = $savedContext;
}

# ============================================================
Write-Section "Connect-XrmAdmin without credentials (H23)";
# ============================================================
$manifestPath = (Resolve-Path "$PSScriptRoot\..\..\PowerDataOps.psd1").Path;
$adminScript = @"
Import-Module '$manifestPath' -DisableNameChecking 3>`$null 6>`$null;
`$Global:XrmContext = New-XrmContext;
`$Global:XrmContext.CurrentConnection.AuthType = 'OAuth';
`$Global:XrmContext.IsEncrypted = `$true;
try { Connect-XrmAdmin -ErrorAction Stop; 'result: no error' } catch { 'result: ' + `$_.Exception.Message }
'admin=' + `$Global:XrmContext.IsAdminConnected + ' encrypted=' + `$Global:XrmContext.IsEncrypted;
"@;
$adminOutput = @(pwsh -NoProfile -NonInteractive -Command $adminScript 2>&1 | ForEach-Object { "$_" });
Assert-Test "Interactive connection, session without prompt: error naming the cause, not a silent `$false ($($adminOutput -join ' / '))" {
    @($adminOutput | Where-Object { $_ -like "result: Connect-XrmAdmin needs credentials*-NonInteractive*" }).Count -eq 1;
};
Assert-Test "Not connected as admin, IsEncrypted of the current connection kept" { $adminOutput -contains "admin=False encrypted=True" };

# ============================================================
# Write-HostAndLog -LogFilePath
# ============================================================
Write-Section "Write-HostAndLog -LogFilePath";

$logPath = Join-Path $folder "custom.log";
$marker = "PDO log marker $([Guid]::NewGuid())";
Write-HostAndLog -Message $marker -LogFilePath $logPath 6>$null;
Assert-Test "Message written to the given file" { (Get-Content -Path $logPath -Raw) -like "*$marker*" };
Assert-Test "Not written to the session log" { -not ((Get-Content -Path $Global:LogFilePath -Raw -ErrorAction SilentlyContinue) -like "*$marker*") };

# ============================================================
# Version shown at module load
# ============================================================
Write-Section "Module load message";

$manifestPath = (Resolve-Path "$PSScriptRoot\..\..\PowerDataOps.psd1").Path;
$manifestVersion = (Import-PowerShellDataFile -Path $manifestPath).ModuleVersion;
$loadOutput = pwsh -NoProfile -NonInteractive -Command "Import-Module '$manifestPath' -Force -DisableNameChecking 3>`$null 6>&1" 2>&1 | ForEach-Object { "$_" };
Assert-Test "The loaded version ($manifestVersion) is shown" { @($loadOutput | Where-Object { $_ -eq "PowerDataOps version = $manifestVersion" }).Count -eq 1 };

Remove-Item -Path $folder -Recurse -Force -ErrorAction SilentlyContinue;
Write-TestSummary;
