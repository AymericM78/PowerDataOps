<#
    Integration Test: Set-XrmSettingValue (environment level)
    Changes the environment value of the setting ShareButtonOnViewsDashboards (Share button on views and dashboards, user interface only).
    The value is read first (RetrieveSetting), with the organizationsetting rows of the setting; in a finally block the rows created by the
    test are deleted (the setting goes back to its default) or the original value is set again.
    The app level (-AppUniqueName) is covered by AppModule\AppModuleLifecycle through Set-XrmAppSettingValue.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$settingName = "ShareButtonOnViewsDashboards";

function Get-EffectiveSetting {
    $request = New-XrmRequest -Name "RetrieveSetting";
    $request | Add-XrmRequestParameter -Name "SettingName" -Value $settingName | Out-Null;
    $response = $Global:XrmClient | Invoke-XrmRequest -Request $request;
    return [string]$response.Results["SettingDetail"].Value;
}
function Get-SettingRows {
    $query = New-XrmQueryExpression -LogicalName "organizationsetting" -Columns "value";
    $link = $query | Add-XrmQueryLink -ToEntityName "settingdefinition" -FromAttributeName "settingdefinitionid" -ToAttributeName "settingdefinitionid" -Alias "def";
    $link | Add-XrmQueryLinkCondition -Field "uniquename" -Condition Equal -Values $settingName | Out-Null;
    return , (Get-XrmMultipleRecords -XrmClient $Global:XrmClient -Query $query -AsArray);
}

Write-Section "Current value";
$originalValue = Get-EffectiveSetting;
$originalRows = Get-SettingRows;
$originalRowIds = @($originalRows | ForEach-Object { $_.Id });
Write-Host "    $settingName = '$originalValue' ($($originalRows.Count) environment row(s))" -ForegroundColor Gray;
Assert-Test "Current value read (true or false)" { $originalValue -in @("true", "false") };
$newValue = $(if ($originalValue -eq "true") { "false" } else { "true" });

try {
    Write-Section "Set-XrmSettingValue -WhatIf";
    $whatIfOutput = Set-XrmSettingValue -XrmClient $Global:XrmClient -SettingName $settingName -Value $newValue -WhatIf -ErrorVariable whatIfErrors;
    Assert-Test "-WhatIf: nothing returned, no error, value and rows unchanged" {
        $null -eq $whatIfOutput -and $whatIfErrors.Count -eq 0 -and (Get-EffectiveSetting) -eq $originalValue -and (Get-SettingRows).Count -eq $originalRows.Count;
    };

    Write-Section "Set-XrmSettingValue";
    $response = $Global:XrmClient | Set-XrmSettingValue -SettingName $settingName -Value $newValue;
    Assert-Test "SaveSettingValue response returned" { $response -is [Microsoft.Xrm.Sdk.OrganizationResponse] -and $response.ResponseName -eq "SaveSettingValue" };
    $effective = Get-EffectiveSetting;
    $rows = Get-SettingRows;
    Assert-Test "Environment value changed ($originalValue -> $effective)" { $effective -eq $newValue };
    Assert-Test "One environment row holds the value" { $rows.Count -eq 1 -and $rows[0].value -eq $newValue };

    Set-XrmSettingValue -XrmClient $Global:XrmClient -SettingName $settingName -Value $originalValue | Out-Null;
    $rowsAgain = Get-SettingRows;
    Assert-Test "Set again: the same row updated, value back to '$originalValue'" { (Get-EffectiveSetting) -eq $originalValue -and $rowsAgain.Count -eq 1 -and $rowsAgain[0].Id -eq $rows[0].Id };

    Write-Section "Errors";
    $unknownError = $null;
    try { Set-XrmSettingValue -XrmClient $Global:XrmClient -SettingName "pdo_no_such_setting" -Value "1" -ErrorAction Stop | Out-Null; } catch { $unknownError = $_.Exception.Message; }
    Assert-Test "Unknown setting: error naming it ($unknownError)" { $unknownError -like "*pdo_no_such_setting*" };

    $emptyNameError = $null;
    try { Set-XrmSettingValue -XrmClient $Global:XrmClient -SettingName "" -Value "1" -ErrorAction Stop | Out-Null; } catch { $emptyNameError = $_.Exception.Message; }
    Assert-Test "Empty setting name: refused by the parameter validation" { $emptyNameError -like "*SettingName*" };
}
finally {
    Write-Section "Restore";
    # Assigned first: the function returns the array as one object
    $currentRows = Get-SettingRows;
    foreach ($row in $currentRows) {
        if ($originalRowIds -notcontains $row.Id) {
            try { $Global:XrmClient | Remove-XrmRecord -LogicalName "organizationsetting" -Id $row.Id; } catch { Write-Host "  Row $($row.Id) not deleted: $($_.Exception.Message)" -ForegroundColor Red; }
        }
    }
    if ((Get-EffectiveSetting) -ne $originalValue) {
        Set-XrmSettingValue -XrmClient $Global:XrmClient -SettingName $settingName -Value $originalValue | Out-Null;
    }
}
$restoredRows = Get-SettingRows;
Assert-Test "Value and environment rows put back ('$(Get-EffectiveSetting)', $($restoredRows.Count) row(s))" {
    (Get-EffectiveSetting) -eq $originalValue -and $restoredRows.Count -eq $originalRows.Count;
};

Write-TestSummary;
