<#
    Integration Test: Add-XrmInstance, Get-XrmInstances
    Get-XrmInstances maps stand-in environments (Get-AdminPowerAppEnvironment in the module scope, IsAdminConnected set for the call only).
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

    # ============================================================
    # Get-XrmInstances: mapping of the admin environments (stand-ins)
    # ============================================================
    Write-Section "Get-XrmInstances with stand-in admin commands";
    if ($isAdminConnected) {
        Write-Host "  [SKIP] session connected as admin: the stand-ins would hide the real environments" -ForegroundColor Yellow;
    }
    else {
        $notConnectedError = $null;
        & $module { function script:Import-XrmPowerAppsAdminModuleInternal { } };
        try { Get-XrmInstances -ErrorAction Stop | Out-Null; } catch { $notConnectedError = $_.Exception.Message; }
        Assert-Test "Not connected as admin: error naming Connect-XrmAdmin ($notConnectedError)" { $notConnectedError -like "*Connect-XrmAdmin*" };

        & $module {
            function script:Get-AdminPowerAppEnvironment {
                $metadata = [PSCustomObject]@{
                    domainName = "pdo-zeta"; uniqueName = "unq0001"; instanceUrl = "https://pdo-zeta.crm12.dynamics.com/"; instanceApiUrl = "https://pdo-zeta.api.crm12.dynamics.com";
                    type = "Sandbox"; version = "9.2.26011.1"; baseLanguage = 1036; instanceState = "Ready"; creationTemplates = @("D365_CDSSampleApp")
                };
                return @(
                    [PSCustomObject]@{ EnvironmentName = "11111111-0000-0000-0000-000000000001"; DisplayName = "Zeta"; Location = "france";
                        Internal = [PSCustomObject]@{ properties = [PSCustomObject]@{ azureRegionHint = "francecentral"; environmentSku = "Sandbox"; linkedEnvironmentMetadata = $metadata } } },
                    [PSCustomObject]@{ EnvironmentName = "Default-22222222-0000-0000-0000-000000000002"; DisplayName = "Alpha"; Location = "europe";
                        Internal = [PSCustomObject]@{ properties = [PSCustomObject]@{ azureRegionHint = "westeurope"; environmentSku = "Default"; linkedEnvironmentMetadata = $null } } }
                );
            }
        };
        $wasAdminConnected = $Global:XrmContext.IsAdminConnected;
        try {
            $Global:XrmContext.IsAdminConnected = $true;
            $instances = @(Get-XrmInstances);
        }
        finally {
            $Global:XrmContext.IsAdminConnected = $wasAdminConnected;
        }
        Assert-Test "Two instances, sorted by display name" { $instances.Count -eq 2 -and $instances[0].DisplayName -eq "Alpha" -and $instances[1].DisplayName -eq "Zeta" };
        $zeta = $instances[1];
        Assert-Test "Environment with Dataverse: values mapped, URL without its last slash" {
            $zeta.Id -eq "11111111-0000-0000-0000-000000000001" -and $zeta.Name -eq "pdo-zeta" -and $zeta.UniqueName -eq "unq0001" -and $zeta.Url -eq "https://pdo-zeta.crm12.dynamics.com" -and
            $zeta.ApiUrl -eq "https://pdo-zeta.api.crm12.dynamics.com" -and $zeta.Location -eq "france" -and $zeta.DataCenter -eq "francecentral" -and $zeta.Sku -eq "Sandbox" -and
            $zeta.Type -eq "Sandbox" -and $zeta.Version -eq "9.2.26011.1" -and $zeta.BaseLanguage -eq 1036 -and $zeta.State -eq "Ready" -and @($zeta.CreationTemplates) -contains "D365_CDSSampleApp";
        };
        # The connection string carries the credentials of the current connection: checked, never printed
        Assert-Test "Connection string built on the instance URL" { $zeta.ConnectionString -like "*Url=https://pdo-zeta.crm12.dynamics.com;*" -or $zeta.ConnectionString -like "*Url=https://pdo-zeta.crm12.dynamics.com" };
        Assert-Test "Environment without Dataverse: no URL, other values mapped" { [string]::IsNullOrEmpty($instances[0].Url) -and $instances[0].Sku -eq "Default" -and $instances[0].DataCenter -eq "westeurope" };
        Assert-Test "IsAdminConnected put back" { $Global:XrmContext.IsAdminConnected -eq $wasAdminConnected };
    }
}
finally {
    # Drops the stand-ins
    Import-Module "$PSScriptRoot\..\..\PowerDataOps.psd1" -Force -DisableNameChecking;
    $module = Get-Module PowerDataOps;
}
Assert-Test "Stand-ins removed" { -not (& $module { Get-Variable -Name pdoAddInstance -Scope Script -ErrorAction SilentlyContinue }) -and (& $module { (Get-Command Assert-XrmAdminConnected).ScriptBlock.ToString() }) -like "*IsAdminConnected*" };

Write-TestSummary;
