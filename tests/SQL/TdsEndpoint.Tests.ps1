<#
    Integration Test: Assert-XrmTdsEndpointEnabled, Enable-XrmTdsEndpoint, Disable-XrmTdsEndpoint
    Changes the EnableTDSEndpoint setting of the organization (orgdborgsettings). Its value is read first and put back in a finally block
    with Enable- / Disable-XrmTdsEndpoint. A setting that was not set cannot be put back as such: the platform merges orgdborgsettings
    (a setting left out of the update is kept, checked on 2026-12-05), so it is set to 'true', the platform default
    ("Enable TDS endpoint: On" in the Power Platform admin center feature settings).
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$settingName = "EnableTDSEndpoint";
$disabledMessage = "TDS EndPoint is disabled! Please use Enable-XrmTdsEndpoint to configure it.";

function Get-TdsSetting {
    $organization = Get-XrmOrganization -XrmClient $Global:XrmClient -Columns "orgdborgsettings";
    $settingsXml = [xml]$(if ([string]::IsNullOrWhiteSpace($organization.orgdborgsettings)) { "<OrgSettings />" } else { $organization.orgdborgsettings });
    $node = $settingsXml.OrgSettings.SelectSingleNode($settingName);
    return [PSCustomObject]@{ Present = ($null -ne $node); Value = $(if ($node) { $node.InnerText } else { $null }); Organization = $organization };
}
function Get-AssertError {
    param([switch]$FromPipeline)
    try {
        if ($FromPipeline) { $Global:XrmClient | Assert-XrmTdsEndpointEnabled; } else { Assert-XrmTdsEndpointEnabled -XrmClient $Global:XrmClient; }
        return $null;
    }
    catch {
        return $_.Exception.Message;
    }
}

Write-Section "Current value";
$original = Get-TdsSetting;
Write-Host "    EnableTDSEndpoint: $(if ($original.Present) { "'$($original.Value)'" } else { 'not set' })" -ForegroundColor Gray;
$originalAssertError = Get-AssertError;
Assert-Test "Assert-XrmTdsEndpointEnabled matches the current value ($originalAssertError)" {
    if (-not $original.Present -or $original.Value -eq "true") { $null -eq $originalAssertError } else { $originalAssertError -eq $disabledMessage };
};

Write-Section "Setting not set or set to another value (stand-in for Get-XrmOrganizationDbSetting)";
# The setting cannot be removed from orgdborgsettings: the absent case is played with a stand-in in the module scope
$module = Get-Module PowerDataOps;
$originalGetter = & $module { (Get-Command Get-XrmOrganizationDbSetting -CommandType Function).ScriptBlock };
try {
    foreach ($case in @(@{ Value = $null; Error = $false }, @{ Value = ""; Error = $false }, @{ Value = "false"; Error = $true }, @{ Value = "True"; Error = $false })) {
        & $module { param($value) Set-Item -Path function:script:Get-XrmOrganizationDbSetting -Value ([scriptblock]::Create("return $(if ($null -eq $value) { '$null' } else { "'$value'" });")) } $case.Value;
        $caseError = Get-AssertError;
        Assert-Test "Setting $(if ($null -eq $case.Value) { 'not set' } else { "'$($case.Value)'" }): $(if ($case.Error) { 'error' } else { 'no error' }) ($caseError)" {
            if ($case.Error) { $caseError -eq $disabledMessage } else { $null -eq $caseError };
        };
    }
}
finally {
    & $module { param($scriptBlock) Set-Item -Path function:script:Get-XrmOrganizationDbSetting -Value $scriptBlock } $originalGetter;
}
Assert-Test "Get-XrmOrganizationDbSetting restored" { (& $module { (Get-Command Get-XrmOrganizationDbSetting -CommandType Function).ScriptBlock.ToString() }) -eq $originalGetter.ToString() };

try {
    Write-Section "Enable-XrmTdsEndpoint";
    $target = $(if ($original.Value -eq "true") { "false" } else { "true" });
    if ($target -eq "true") {
        $whatIfOutput = Enable-XrmTdsEndpoint -XrmClient $Global:XrmClient -WhatIf -ErrorVariable whatIfErrors;
    }
    else {
        $whatIfOutput = Disable-XrmTdsEndpoint -XrmClient $Global:XrmClient -WhatIf -ErrorVariable whatIfErrors;
    }
    $afterWhatIf = Get-TdsSetting;
    Assert-Test "-WhatIf: nothing returned, no error, setting unchanged" { $null -eq $whatIfOutput -and $whatIfErrors.Count -eq 0 -and $afterWhatIf.Present -eq $original.Present -and $afterWhatIf.Value -eq $original.Value };

    $enableOutput = Enable-XrmTdsEndpoint -XrmClient $Global:XrmClient;
    $afterEnable = Get-TdsSetting;
    Assert-Test "Setting stored as 'true', nothing returned" { $afterEnable.Value -eq "true" -and $null -eq $enableOutput };
    Assert-Test "Assert-XrmTdsEndpointEnabled: no error once enabled" { $null -eq (Get-AssertError) };
    Assert-Test "Other database settings kept" {
        $before = [xml]$(if ([string]::IsNullOrWhiteSpace($original.Organization.orgdborgsettings)) { "<OrgSettings />" } else { $original.Organization.orgdborgsettings });
        $after = [xml]$afterEnable.Organization.orgdborgsettings;
        @($before.OrgSettings.ChildNodes | Where-Object { $_.LocalName -ne $settingName -and $after.OrgSettings.SelectSingleNode($_.LocalName).InnerText -ne $_.InnerText }).Count -eq 0;
    };

    Write-Section "Disable-XrmTdsEndpoint";
    $disableOutput = $Global:XrmClient | Disable-XrmTdsEndpoint;
    $afterDisable = Get-TdsSetting;
    Assert-Test "Client from the pipeline: setting stored as 'false', nothing returned" { $afterDisable.Value -eq "false" -and $null -eq $disableOutput };
    $disabledError = Get-AssertError -FromPipeline;
    Assert-Test "Assert-XrmTdsEndpointEnabled (client from the pipeline): error once disabled ($disabledError)" { $disabledError -eq $disabledMessage };

    $Global:XrmClient | Enable-XrmTdsEndpoint;
    Assert-Test "Enabled again from the pipeline" { (Get-TdsSetting).Value -eq "true" -and $null -eq (Get-AssertError -FromPipeline) };
}
finally {
    Write-Section "Restore";
    $current = Get-TdsSetting;
    if ($current.Present -ne $original.Present -or $current.Value -ne $original.Value) {
        if ($original.Value -eq "true") {
            Enable-XrmTdsEndpoint -XrmClient $Global:XrmClient;
        }
        elseif ($original.Value -eq "false") {
            Disable-XrmTdsEndpoint -XrmClient $Global:XrmClient;
        }
        else {
            # Not set, or set to another value: the platform default (a setting cannot be removed from orgdborgsettings)
            Enable-XrmTdsEndpoint -XrmClient $Global:XrmClient;
        }
    }
}
$restored = Get-TdsSetting;
if ($original.Present -and $original.Value -in @("true", "false")) {
    Assert-Test "Setting put back ('$($restored.Value)')" { $restored.Present -and $restored.Value -eq $original.Value };
}
else {
    Assert-Test "Setting not set before the test: set to the platform default 'true' ($(if ($restored.Present) { "'$($restored.Value)'" } else { 'not set' }))" { $restored.Value -eq "true" };
}

Write-TestSummary;
