<#
    Integration Test: Add-XrmInstance
    Never provisions an environment. -WhatIf only against the real admin commands; the request mapping and the error check run with
    New-AdminPowerAppEnvironment and Assert-XrmAdminConnected replaced by stand-ins in the module scope (checked active before any call,
    and only when the session is not connected with Connect-XrmAdmin). The module is imported again at the end: the stand-ins go with it.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$module = Get-Module PowerDataOps;
$suffix = Get-Random -Minimum 10000 -Maximum 99999;
$instanceParameters = @{
    InstanceDisplayName = "PDO test $suffix";
    InstanceDomainName  = "pdo-test-$suffix";
    Location            = "france";
    Sku                 = "Sandbox";
    CurrencyCodeName    = "EUR";
    LanguageName        = "1036";
};

# ============================================================
# Real admin commands, -WhatIf only
# ============================================================
Write-Section "Add-XrmInstance -WhatIf (real admin commands)";

$isAdminConnected = [bool]($Global:XrmContext -and $Global:XrmContext.IsAdminConnected);
$adminModuleAvailable = [bool](Get-Module -ListAvailable -Name Microsoft.PowerApps.Administration.PowerShell);
$realWhatIf = $null;
$realWhatIfError = $null;
try { $realWhatIf = Add-XrmInstance @instanceParameters -WhatIf -ErrorAction Stop; } catch { $realWhatIfError = $_.Exception.Message; }
if (-not $adminModuleAvailable) {
    Assert-Test "Admin module not installed: error naming Install-Module ($realWhatIfError)" { $realWhatIfError -like "*Install-Module*" };
}
elseif ($isAdminConnected) {
    Assert-Test "-WhatIf, connected as admin: nothing returned, no error $realWhatIfError" { $null -eq $realWhatIf -and $null -eq $realWhatIfError };
}
else {
    Assert-Test "-WhatIf, not connected as admin: refused before the request ($realWhatIfError)" { $null -eq $realWhatIf -and $realWhatIfError -like "*Connect-XrmAdmin*" };
}

# ============================================================
# Stand-ins: request mapping and errors
# ============================================================
Write-Section "Add-XrmInstance with stand-in admin commands";

& $module {
    $script:pdoAddInstance = @{ Calls = [System.Collections.Generic.List[object]]::new(); Response = $null };
    function script:Assert-XrmAdminConnected { }
    function script:New-AdminPowerAppEnvironment {
        # pdo-add-instance-stand-in
        param($DisplayName, $DomainName, $Location, $EnvironmentSku, $CurrencyName, $LanguageName, [switch]$ProvisionDatabase, $WaitUntilFinished)
        $script:pdoAddInstance.Calls.Add([PSCustomObject]@{
                DisplayName = $DisplayName; DomainName = $DomainName; Location = $Location; EnvironmentSku = $EnvironmentSku;
                CurrencyName = $CurrencyName; LanguageName = $LanguageName; ProvisionDatabase = [bool]$ProvisionDatabase; WaitUntilFinished = $WaitUntilFinished
            });
        return $script:pdoAddInstance.Response;
    }
};
function Get-StandInCalls { return , @(& $module { $script:pdoAddInstance.Calls.ToArray() }); }
function Set-StandInResponse([object]$Response) { & $module { param($r) $script:pdoAddInstance.Calls.Clear(); $script:pdoAddInstance.Response = $r; } $Response; }

try {
    $standInActive = (& $module {
            $command = Get-Command New-AdminPowerAppEnvironment -ErrorAction SilentlyContinue;
            $null -ne $command -and $command.CommandType -eq "Function" -and $command.ScriptBlock.ToString() -like "*pdo-add-instance-stand-in*";
        });
    Assert-Test "Stand-in of New-AdminPowerAppEnvironment active in the module scope" { $standInActive };
    $isAdminConnected = [bool]($Global:XrmContext -and $Global:XrmContext.IsAdminConnected);
    if (-not $standInActive -or $isAdminConnected) {
        Write-Host "  [SKIP] stand-in not active or session connected as admin: no call without -WhatIf" -ForegroundColor Yellow;
    }
    else {
        Set-StandInResponse $null;
        $whatIf = Add-XrmInstance @instanceParameters -WhatIf -ErrorVariable whatIfErrors;
        Assert-Test "-WhatIf: nothing returned, no error, provisioning not called" { $null -eq $whatIf -and $whatIfErrors.Count -eq 0 -and (Get-StandInCalls).Count -eq 0 };

        $environment = [PSCustomObject]@{ EnvironmentName = "11111111-2222-3333-4444-555555555555"; DisplayName = $instanceParameters.InstanceDisplayName; Code = $null };
        Set-StandInResponse $environment;
        $created = Add-XrmInstance @instanceParameters;
        $calls = Get-StandInCalls;
        Assert-Test "One provisioning request with the given values, database provisioned, waited" {
            $calls.Count -eq 1 -and $calls[0].DisplayName -eq $instanceParameters.InstanceDisplayName -and $calls[0].DomainName -eq $instanceParameters.InstanceDomainName -and
            $calls[0].Location -eq "france" -and $calls[0].EnvironmentSku -eq "Sandbox" -and $calls[0].CurrencyName -eq "EUR" -and $calls[0].LanguageName -eq "1036" -and
            $calls[0].ProvisionDatabase -and $calls[0].WaitUntilFinished -eq $true;
        };
        Assert-Test "New environment returned" { [object]::ReferenceEquals($created, $environment) };

        Set-StandInResponse ([PSCustomObject]@{ Code = 400; Error = [PSCustomObject]@{ code = "EnvironmentNameAlreadyExists"; message = "The domain name is already in use." } });
        $refusedError = $null;
        try { Add-XrmInstance @instanceParameters | Out-Null; } catch { $refusedError = $_.Exception.Message; }
        Assert-Test "Refused provisioning: error with the code and the message ($refusedError)" { $refusedError -eq "EnvironmentNameAlreadyExists : The domain name is already in use." };

        Set-StandInResponse $null;
        $skuError = $null;
        $badParameters = $instanceParameters.Clone();
        $badParameters.Sku = "Trial";
        try { Add-XrmInstance @badParameters -ErrorAction Stop | Out-Null; } catch { $skuError = $_.Exception.Message; }
        Assert-Test "Sku other than Sandbox or Production: refused by the parameter validation, no request" { $skuError -like "*Sku*" -and (Get-StandInCalls).Count -eq 0 };
    }
}
finally {
    # Drops the stand-ins
    Import-Module "$PSScriptRoot\..\..\PowerDataOps.psd1" -Force -DisableNameChecking;
    $module = Get-Module PowerDataOps;
}
Assert-Test "Stand-ins removed" { -not (& $module { Get-Variable -Name pdoAddInstance -Scope Script -ErrorAction SilentlyContinue }) -and (& $module { (Get-Command Assert-XrmAdminConnected).ScriptBlock.ToString() }) -like "*IsAdminConnected*" };

Write-TestSummary;
