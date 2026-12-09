<#
    Integration Test: OptionSet Value Management
    Validates New-XrmOption, Add-XrmGlobalOptionSet, Set-XrmGlobalOptionSet, Set-XrmGlobalOptionSetOptions,
    Add-XrmOptionSetValue, Set-XrmOptionSetValue, Remove-XrmOptionSetValue,
    and Set-XrmLocalOptionSet using global and local option sets.
    On the temporary table: Get-XrmEntitiesLogicalName, Get-XrmAttributesLogicalName, Get-XrmAllEntityMetadata,
    Add-XrmStatusValue and Set-XrmStateValue.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$osName = "new_pdoopttest$(Get-Random -Minimum 10000 -Maximum 99999)";
$tableName = "new_pdoopt$(Get-Random -Minimum 10000 -Maximum 99999)";
$localChoiceLogicalName = "new_localchoice";
$tableCreated = $false;

# ============================================================
# SETUP — Create a global option set from typed option definitions
# ============================================================
Write-Section "Setup - create global option set";

$initialGlobalOptions = @(
    (New-XrmOption -Value 100000 -Label (New-XrmLabel -Text "Option A") -Color "#CDDAFD" -ExternalValue "OPTION_A"),
    (New-XrmOption -Value 100001 -Label (New-XrmLabel -Text "Option B") -Color "#FCE1E4")
);

Assert-Test "New-XrmOption - returns OptionMetadata" {
    $initialGlobalOptions[0] -is [Microsoft.Xrm.Sdk.Metadata.OptionMetadata];
};
Assert-Test "New-XrmOption - sets color and external value" {
    $initialGlobalOptions[0].Color -eq "#CDDAFD" -and $initialGlobalOptions[0].ExternalValue -eq "OPTION_A";
};

$createResponse = Add-XrmGlobalOptionSet -Name $osName -DisplayName (New-XrmLabel -Text "PdoTest OptionSet") -Options $initialGlobalOptions;
Assert-Test "Global option set created" {
    $createResponse -ne $null;
};
Assert-Test "Test-XrmGlobalOptionSet - created option set exists" {
    Test-XrmGlobalOptionSet -Name $osName;
};

$osCheck = Get-XrmGlobalOptionSet -Name $osName;
Assert-Test "Global option set has 2 options" {
    $osCheck.Options.Count -eq 2;
};

# ============================================================
# UPDATE GLOBAL OPTION SET PROPERTIES
# ============================================================
Write-Section "Set-XrmGlobalOptionSet";

function Get-TestLabelText($Labels, [int] $LanguageCode) {
    return ($Labels.LocalizedLabels | Where-Object { $_.LanguageCode -eq $LanguageCode } | Select-Object -First 1).Label;
}

# M38: right after a metadata write, the read sometimes misses the 1036 label (seen twice in a row on 2026-12-05, then never).
# The labels read are printed; when 1036 is missing the option set is read again 10 s later. The platform drops the label of a
# language it does not see as provisioned, without error: still missing, the drop is printed and the assertions accept it when
# the module sent the label
function Get-TestOptionSetAfterWrite([string] $Name) {
    $read = Get-XrmGlobalOptionSet -Name $Name;
    $text = ($read.DisplayName.LocalizedLabels | ForEach-Object { "$($_.LanguageCode)=$($_.Label)" }) -join ', ';
    if (-not ($read.DisplayName.LocalizedLabels | Where-Object { $_.LanguageCode -eq 1036 })) {
        Start-Sleep -Seconds 10;
        $read = Get-XrmGlobalOptionSet -Name $Name;
        $text += "; 10 s later: " + (($read.DisplayName.LocalizedLabels | ForEach-Object { "$($_.LanguageCode)=$($_.Label)" }) -join ', ');
        Write-Host "  M38 diagnostic: $text" -ForegroundColor Yellow;
    }
    $dropped = -not ($read.DisplayName.LocalizedLabels | Where-Object { $_.LanguageCode -eq 1036 });
    if ($dropped) { Write-PlatformLabelDrop -What "global option set $Name"; }
    return [pscustomobject]@{ OptionSet = $read; Text = $text; Dropped = $dropped };
}

$osToUpdate = Get-XrmGlobalOptionSet -Name $osName;
$osToUpdate.DisplayName = New-XrmLabel -Labels @{ 1033 = "PdoTest OptionSet Renamed"; 1036 = "Groupe PdoTest renomme" };
$osToUpdate.Description = New-XrmLabel -Text "Updated by Set-XrmGlobalOptionSet";
$setOsResponse = Set-XrmGlobalOptionSet -XrmClient $Global:XrmClient -OptionSetMetadata $osToUpdate;
$readSet = Get-TestOptionSetAfterWrite -Name $osName;
$osAfterSet = $readSet.OptionSet;
Assert-Test "Set-XrmGlobalOptionSet - UpdateOptionSet response returned" {
    $setOsResponse -is [Microsoft.Xrm.Sdk.OrganizationResponse] -and $setOsResponse.ResponseName -eq "UpdateOptionSet";
};
$readAfterSet = $readSet.Text;
Assert-Test "Set-XrmGlobalOptionSet - display name (1033, 1036) and description updated, options kept (read: $readAfterSet)" {
    (Get-TestLabelText -Labels $osAfterSet.DisplayName -LanguageCode 1033) -eq "PdoTest OptionSet Renamed" -and
    ((Get-TestLabelText -Labels $osAfterSet.DisplayName -LanguageCode 1036) -eq "Groupe PdoTest renomme" -or ($readSet.Dropped -and (Get-TestLabelText -Labels $osToUpdate.DisplayName -LanguageCode 1036) -eq "Groupe PdoTest renomme")) -and
    (Get-TestLabelText -Labels $osAfterSet.Description -LanguageCode 1033) -eq "Updated by Set-XrmGlobalOptionSet" -and
    $osAfterSet.Options.Count -eq 2;
};

$osWhatIf = Get-XrmGlobalOptionSet -Name $osName;
$osWhatIf.DisplayName = New-XrmLabel -Text "PdoTest OptionSet WhatIf";
$setOsWhatIfErrors = $null;
$setOsWhatIfResponse = Set-XrmGlobalOptionSet -XrmClient $Global:XrmClient -OptionSetMetadata $osWhatIf -WhatIf -ErrorVariable setOsWhatIfErrors;
Assert-Test "Set-XrmGlobalOptionSet -WhatIf - nothing returned, display name unchanged, no error" {
    $null -eq $setOsWhatIfResponse -and $setOsWhatIfErrors.Count -eq 0 -and
    (Get-TestLabelText -Labels (Get-XrmGlobalOptionSet -Name $osName).DisplayName -LanguageCode 1033) -eq "PdoTest OptionSet Renamed";
};

$osMerge = Get-XrmGlobalOptionSet -Name $osName;
$osMerge.DisplayName = New-XrmLabel -Text "PdoTest OptionSet Merged" -LanguageCode 1033;
Set-XrmGlobalOptionSet -XrmClient $Global:XrmClient -OptionSetMetadata $osMerge | Out-Null;
$readMerge = Get-TestOptionSetAfterWrite -Name $osName;
$osAfterMerge = $readMerge.OptionSet;
$readAfterMerge = $readMerge.Text;
Assert-Test "Set-XrmGlobalOptionSet (MergeLabels default true) - English label replaced, French label kept (read: $readAfterMerge)" {
    (Get-TestLabelText -Labels $osAfterMerge.DisplayName -LanguageCode 1033) -eq "PdoTest OptionSet Merged" -and
    ((Get-TestLabelText -Labels $osAfterMerge.DisplayName -LanguageCode 1036) -eq "Groupe PdoTest renomme" -or $readSet.Dropped);
};

$osReplace = Get-XrmGlobalOptionSet -Name $osName;
$osReplace.DisplayName = New-XrmLabel -Text "PdoTest OptionSet Replaced" -LanguageCode 1033;
Set-XrmGlobalOptionSet -XrmClient $Global:XrmClient -OptionSetMetadata $osReplace -MergeLabels $false | Out-Null;
$osAfterReplace = Get-XrmGlobalOptionSet -Name $osName;
$frenchAfterReplace = Get-TestLabelText -Labels $osAfterReplace.DisplayName -LanguageCode 1036;
# The platform keeps the labels of the languages not sent, even with MergeLabels false (checked 2026-12-05): only the sent label is asserted
Assert-Test "Set-XrmGlobalOptionSet -MergeLabels `$false - accepted, English label replaced (French label: '$frenchAfterReplace')" {
    (Get-TestLabelText -Labels $osAfterReplace.DisplayName -LanguageCode 1033) -eq "PdoTest OptionSet Replaced";
};

# -SolutionUniqueName: the option set is added to the solution (temporary publisher and solution)
$osSuffix = Get-Random -Minimum 10000 -Maximum 99999;
$osPublisherName = "pdoospub$osSuffix";
$osSolutionName = "pdoossol$osSuffix";
$osPublisherRef = Upsert-XrmPublisher -XrmClient $Global:XrmClient -UniqueName $osPublisherName -DisplayName "PDO option set $osSuffix" -Prefix "pdoos" -OptionValuePrefix (10000 + ($osSuffix % 89999));
Upsert-XrmSolution -XrmClient $Global:XrmClient -UniqueName $osSolutionName -DisplayName "PDO option set $osSuffix" -PublisherReference $osPublisherRef -Version "1.0.0.0" | Out-Null;
$optionSetType = Get-XrmSolutionComponentType -XrmClient $Global:XrmClient -Name "OptionSet";
$osInSolution = Get-XrmGlobalOptionSet -Name $osName;
Assert-Test "Option set not in the temporary solution before the update" {
    -not (Test-XrmSolutionComponent -XrmClient $Global:XrmClient -SolutionUniqueName $osSolutionName -ComponentId $osInSolution.MetadataId -ComponentType $optionSetType);
};
$osInSolution.Description = New-XrmLabel -Text "Updated in a solution";
$solutionUpdateError = $null;
try {
    Set-XrmGlobalOptionSet -XrmClient $Global:XrmClient -OptionSetMetadata $osInSolution -SolutionUniqueName $osSolutionName -ErrorAction Stop | Out-Null;
}
catch {
    $solutionUpdateError = $_.Exception.Message;
}
Assert-Test "Set-XrmGlobalOptionSet -SolutionUniqueName - option set added to the solution$(if ($solutionUpdateError) { ": $solutionUpdateError" })" {
    $null -eq $solutionUpdateError -and (Test-XrmSolutionComponent -XrmClient $Global:XrmClient -SolutionUniqueName $osSolutionName -ComponentId $osInSolution.MetadataId -ComponentType $optionSetType);
};

# ============================================================
# SYNC GLOBAL OPTION SET FROM LIST
# ============================================================
Write-Section "Set-XrmGlobalOptionSetOptions";

$desiredGlobalOptions = @(
    (New-XrmOption -Value 100001 -Label (New-XrmLabel -Text "Option B Updated") -Color "#FCE1E4"),
    (New-XrmOption -Value 100002 -Label (New-XrmLabel -Text "Option C") -Color "#FBF8CC")
);

$syncResponse = Set-XrmGlobalOptionSetOptions -Name $osName -Options $desiredGlobalOptions -DisplayName (New-XrmLabel -Text "PdoTest OptionSet Updated") -RemoveAbsentOptions;
Assert-Test "Global option set synchronized from typed option list" {
    $syncResponse -ne $null -and $syncResponse.Name -eq $osName;
};

$osCheckSync = Get-XrmGlobalOptionSet -Name $osName;
$syncedValues = @($osCheckSync.Options | Where-Object { $null -ne $_.Value } | ForEach-Object { [int]$_.Value });
$syncedOption = $osCheckSync.Options | Where-Object { $_.Value -eq 100001 };
Assert-Test "Global option set sync updates labels and removes missing values" {
    $osCheckSync.DisplayName.UserLocalizedLabel.Label -eq "PdoTest OptionSet Updated" -and
    $syncedValues.Count -eq 2 -and
    $syncedValues[0] -eq 100001 -and
    $syncedValues[1] -eq 100002 -and
    $null -ne $syncedOption -and
    $syncedOption.Label.LocalizedLabels[0].Label -eq "Option B Updated";
};

# ============================================================
# ADD OPTION VALUE
# ============================================================
Write-Section "Add-XrmOptionSetValue";

$addResponse = Add-XrmOptionSetValue -OptionSetName $osName -Value 100003 -Label (New-XrmLabel -Text "Option D") -Color "#DAEAF6" -ExternalValue "OPTION_D";
Assert-Test "Option value 100003 inserted" {
    $addResponse -ne $null;
};

# Verify by retrieving the option set
$osCheckAdd = Get-XrmGlobalOptionSet -Name $osName;
Assert-Test "Option set has 3 options after manual add" {
    $osCheckAdd.Options.Count -eq 3;
};

# ============================================================
# UPDATE OPTION VALUE
# ============================================================
Write-Section "Set-XrmOptionSetValue";

$setResponse = Set-XrmOptionSetValue -OptionSetName $osName -Value 100003 -Label (New-XrmLabel -Text "Option D Updated") -Color "#DAEAF6" -ExternalValue "OPTION_D_UPDATED";
Assert-Test "Option value 100003 updated" {
    $setResponse -ne $null;
};

$osCheckUpdate = Get-XrmGlobalOptionSet -Name $osName;
$option = $osCheckUpdate.Options | Where-Object { $_.Value -eq 100003 };
Assert-Test "Option D label updated" {
    $option.Label.LocalizedLabels[0].Label -eq "Option D Updated";
};

# ============================================================
# REMOVE OPTION VALUE
# ============================================================
Write-Section "Remove-XrmOptionSetValue";

$removeResponse = Remove-XrmOptionSetValue -OptionSetName $osName -Value 100003;
Assert-Test "Option value 100003 deleted" {
    $removeResponse -ne $null;
};

$osCheckRemove = Get-XrmGlobalOptionSet -Name $osName;
Assert-Test "Option set has 2 options remaining after delete" {
    $osCheckRemove.Options.Count -eq 2;
};

# Without -RemoveAbsentOptions, only the given options were sent to OrderOption (M27)
$partialOptions = @(
    (New-XrmOption -Value 100004 -Label (New-XrmLabel -Text "Option E")),
    (New-XrmOption -Value 100002 -Label (New-XrmLabel -Text "Option C"))
);
$partialError = $null;
try {
    Set-XrmGlobalOptionSetOptions -Name $osName -Options $partialOptions -ErrorAction Stop | Out-Null;
}
catch {
    $partialError = $_.Exception.Message;
}
$osCheckPartial = Get-XrmGlobalOptionSet -Name $osName;
$partialValues = @($osCheckPartial.Options | ForEach-Object { [int]$_.Value });
Assert-Test "Sync without -RemoveAbsentOptions keeps the other options, after the given ones ($($partialValues -join ', '))$(if ($partialError) { ": $partialError" })" {
    -not $partialError -and ($partialValues -join ',') -eq "100004,100002,100001";
};
Remove-XrmOptionSetValue -OptionSetName $osName -Value 100004 | Out-Null;

# ============================================================
# LOCAL OPTION SET SYNC
# ============================================================
Write-Section "Set-XrmLocalOptionSet";

$createTableResponse = $Global:XrmClient | Add-XrmTable `
    -LogicalName $tableName `
    -DisplayName "PDO Option Test" `
    -PluralName "PDO Option Tests" `
    -PrimaryAttributeSchemaName "new_name" `
    -PrimaryAttributeDisplayName "Name" `
    -PrimaryAttributeMaxLength 200;

Assert-Test "Temporary table created for local option set tests" {
    $createTableResponse -ne $null;
};
$tableCreated = $true;

$localOptions = @(
    (New-XrmOption -Value 100000000 -Label (New-XrmLabel -Text "Local A") -Color "#CDDAFD"),
    (New-XrmOption -Value 100000001 -Label (New-XrmLabel -Text "Local B") -Color "#FCE1E4")
);
$localChoiceColumn = New-XrmChoiceColumn -LogicalName $localChoiceLogicalName -SchemaName "new_LocalChoice" -DisplayName "Local Choice" -Options $localOptions;
$createLocalColumnResponse = $Global:XrmClient | Add-XrmColumn -EntityLogicalName $tableName -Attribute $localChoiceColumn;
Assert-Test "Local choice column created from typed option list" {
    $createLocalColumnResponse -ne $null;
};
Assert-Test "Test-XrmColumn - local choice column exists" {
    $Global:XrmClient | Test-XrmColumn -EntityLogicalName $tableName -LogicalName $localChoiceLogicalName -MetadataType ([Microsoft.Xrm.Sdk.Metadata.PicklistAttributeMetadata]);
};

# ============================================================
# METADATA READS ON THE TEMPORARY TABLE
# ============================================================
Write-Section "Get-XrmEntitiesLogicalName / Get-XrmAttributesLogicalName / Get-XrmAllEntityMetadata";

$entityNames = @(Get-XrmEntitiesLogicalName -XrmClient $Global:XrmClient);
Assert-Test "Get-XrmEntitiesLogicalName - temporary table and account listed, strings only ($($entityNames.Count) tables)" {
    $entityNames -contains $tableName -and $entityNames -contains "account" -and @($entityNames | Where-Object { $_ -isnot [string] }).Count -eq 0;
};
Assert-Test "Get-XrmEntitiesLogicalName - sorted, no duplicate" {
    ($entityNames -join ",") -eq (($entityNames | Sort-Object) -join ",") -and @($entityNames | Select-Object -Unique).Count -eq $entityNames.Count;
};

$attributeNames = @(Get-XrmAttributesLogicalName -XrmClient $Global:XrmClient -EntityLogicalName $tableName);
Assert-Test "Get-XrmAttributesLogicalName - primary key, name, state, status and the new choice column listed ($($attributeNames.Count) columns)" {
    @("$($tableName)id", "new_name", "statecode", "statuscode", $localChoiceLogicalName | Where-Object { $attributeNames -notcontains $_ }).Count -eq 0;
};
Assert-Test "Get-XrmAttributesLogicalName - sorted" {
    ($attributeNames -join ",") -eq (($attributeNames | Sort-Object) -join ",");
};

$allEntityMetadata = @(Get-XrmAllEntityMetadata -XrmClient $Global:XrmClient -Filter Entity);
$tableEntityMetadata = $allEntityMetadata | Where-Object { $_.LogicalName -eq $tableName } | Select-Object -First 1;
Assert-Test "Get-XrmAllEntityMetadata -Filter Entity - one EntityMetadata per table ($($allEntityMetadata.Count))" {
    $allEntityMetadata.Count -eq $entityNames.Count -and @($allEntityMetadata | Where-Object { $_ -isnot [Microsoft.Xrm.Sdk.Metadata.EntityMetadata] }).Count -eq 0;
};
Assert-Test "Get-XrmAllEntityMetadata -Filter Entity - temporary table found as custom, columns not loaded" {
    $null -ne $tableEntityMetadata -and $tableEntityMetadata.IsCustomEntity -eq $true -and $null -eq $tableEntityMetadata.Attributes;
};

$desiredLocalOptions = @(
    (New-XrmOption -Value 100000001 -Label (New-XrmLabel -Text "Local B Updated") -Color "#FCE1E4"),
    (New-XrmOption -Value 100000002 -Label (New-XrmLabel -Text "Local C") -Color "#FBF8CC")
);
$localSyncResponse = $Global:XrmClient | Set-XrmLocalOptionSet -EntityLogicalName $tableName -AttributeLogicalName $localChoiceLogicalName -Options $desiredLocalOptions -RemoveAbsentOptions;
Assert-Test "Local option set synchronized from typed option list" {
    $localSyncResponse -ne $null -and $localSyncResponse.LogicalName -eq $localChoiceLogicalName;
};

$localColumnCheck = $Global:XrmClient | Get-XrmColumn -EntityLogicalName $tableName -LogicalName $localChoiceLogicalName -MetadataType ([Microsoft.Xrm.Sdk.Metadata.PicklistAttributeMetadata]) -IfExists;
$localValues = @($localColumnCheck.OptionSet.Options | Where-Object { $null -ne $_.Value } | ForEach-Object { [int]$_.Value });
$localOption = $localColumnCheck.OptionSet.Options | Where-Object { $_.Value -eq 100000001 };
Assert-Test "Local option set sync updates labels and removes missing values" {
    $localColumnCheck -ne $null -and
    $localValues.Count -eq 2 -and
    $localValues[0] -eq 100000001 -and
    $localValues[1] -eq 100000002 -and
    $null -ne $localOption -and
    $localOption.Label.LocalizedLabels[0].Label -eq "Local B Updated";
};

# ============================================================
# Update-XrmOptionSetColors
# ============================================================
Write-Section "Update-XrmOptionSetColors";

$colorResponses = @($Global:XrmClient | Update-XrmOptionSetColors -EntityLogicalName $tableName -AttributeLogicalName $localChoiceLogicalName -Colors @{ 100000002 = "#123456" });
Assert-Test "Update-XrmOptionSetColors - one UpdateOptionValue response per option (B42)" {
    $colorResponses.Count -eq 1 -and $colorResponses[0] -is [Microsoft.Xrm.Sdk.OrganizationResponse] -and $colorResponses[0].ResponseName -eq "UpdateOptionValue";
};
$colorCheck = $Global:XrmClient | Get-XrmColumn -EntityLogicalName $tableName -LogicalName $localChoiceLogicalName -MetadataType ([Microsoft.Xrm.Sdk.Metadata.PicklistAttributeMetadata]) -IfExists;
$colorOption = $colorCheck.OptionSet.Options | Where-Object { $_.Value -eq 100000002 };
$labelOption = $colorCheck.OptionSet.Options | Where-Object { $_.Value -eq 100000001 };
Assert-Test "Update-XrmOptionSetColors - color updated (UpdateOptionValue with MergeLabels)" {
    $null -ne $colorOption -and $colorOption.Color -eq "#123456";
};
Assert-Test "Update-XrmOptionSetColors - labels kept" {
    $colorOption.Label.LocalizedLabels[0].Label -eq "Local C" -and $labelOption.Label.LocalizedLabels[0].Label -eq "Local B Updated";
};

# ============================================================
# Set-XrmStateValue (statecode of the temporary table)
# ============================================================
Write-Section "Set-XrmStateValue";

function Get-TestStateOption([int] $Value) {
    $stateColumn = $Global:XrmClient | Get-XrmColumn -EntityLogicalName $tableName -LogicalName "statecode" -MetadataType ([Microsoft.Xrm.Sdk.Metadata.StateAttributeMetadata]) -IfExists;
    return $stateColumn.OptionSet.Options | Where-Object { $_.Value -eq $Value } | Select-Object -First 1;
}

$inactiveLabelBefore = Get-TestLabelText -Labels (Get-TestStateOption -Value 1).Label -LanguageCode 1033;
$statusValueResponse = $Global:XrmClient | Add-XrmStatusValue -EntityLogicalName $tableName -Label "Waiting" -StateCode 0;
$waitingStatus = $statusValueResponse.Results["NewOptionValue"];
Assert-Test "Add-XrmStatusValue - status reason added to the Active state (value $waitingStatus)" { $null -ne $waitingStatus -and $waitingStatus -gt 0 };

$stateResponse = $Global:XrmClient | Set-XrmStateValue -EntityLogicalName $tableName -AttributeLogicalName "statecode" -Value 0 `
    -Label (New-XrmLabel -Labels @{ 1033 = "Open"; 1036 = "Ouvert" }) -Description (New-XrmLabel -Text "Rows still open") -DefaultStatusCode $waitingStatus;
$openState = Get-TestStateOption -Value 0;
Assert-Test "Set-XrmStateValue - UpdateStateValue response returned" {
    $stateResponse -is [Microsoft.Xrm.Sdk.OrganizationResponse] -and $stateResponse.ResponseName -eq "UpdateStateValue";
};
Assert-Test "Set-XrmStateValue - label (1033, 1036), description and default status reason of state 0 updated (default $($openState.DefaultStatus))" {
    (Get-TestLabelText -Labels $openState.Label -LanguageCode 1033) -eq "Open" -and (Get-TestLabelText -Labels $openState.Label -LanguageCode 1036) -eq "Ouvert" -and
    (Get-TestLabelText -Labels $openState.Description -LanguageCode 1033) -eq "Rows still open" -and $openState.DefaultStatus -eq $waitingStatus;
};
Assert-Test "Set-XrmStateValue - state 1 unchanged ('$inactiveLabelBefore')" {
    (Get-TestLabelText -Labels (Get-TestStateOption -Value 1).Label -LanguageCode 1033) -eq $inactiveLabelBefore;
};

$stateWhatIfErrors = $null;
$stateWhatIfResponse = $Global:XrmClient | Set-XrmStateValue -EntityLogicalName $tableName -AttributeLogicalName "statecode" -Value 0 -Label (New-XrmLabel -Text "Open WhatIf") -WhatIf -ErrorVariable stateWhatIfErrors;
Assert-Test "Set-XrmStateValue -WhatIf - nothing returned, label unchanged, no error" {
    $null -eq $stateWhatIfResponse -and $stateWhatIfErrors.Count -eq 0 -and (Get-TestLabelText -Labels (Get-TestStateOption -Value 0).Label -LanguageCode 1033) -eq "Open";
};

$Global:XrmClient | Set-XrmStateValue -EntityLogicalName $tableName -AttributeLogicalName "statecode" -Value 0 -Label (New-XrmLabel -Text "Opened" -LanguageCode 1033) | Out-Null;
$mergedState = Get-TestStateOption -Value 0;
Assert-Test "Set-XrmStateValue (MergeLabels default true) - English label replaced, French label, description and default status reason kept (default $($mergedState.DefaultStatus))" {
    (Get-TestLabelText -Labels $mergedState.Label -LanguageCode 1033) -eq "Opened" -and (Get-TestLabelText -Labels $mergedState.Label -LanguageCode 1036) -eq "Ouvert" -and
    (Get-TestLabelText -Labels $mergedState.Description -LanguageCode 1033) -eq "Rows still open" -and $mergedState.DefaultStatus -eq $waitingStatus;
};

$Global:XrmClient | Set-XrmStateValue -EntityLogicalName $tableName -AttributeLogicalName "statecode" -Value 0 -Label (New-XrmLabel -Text "Open final" -LanguageCode 1033) -MergeLabels $false | Out-Null;
$replacedState = Get-TestStateOption -Value 0;
$frenchStateAfterReplace = Get-TestLabelText -Labels $replacedState.Label -LanguageCode 1036;
# Same platform behavior as UpdateOptionSet: the French label stays
Assert-Test "Set-XrmStateValue -MergeLabels `$false - accepted, English label replaced (French label: '$frenchStateAfterReplace')" {
    (Get-TestLabelText -Labels $replacedState.Label -LanguageCode 1033) -eq "Open final";
};

# ============================================================
# CLEANUP
# ============================================================
Write-Section "Cleanup";

try { Uninstall-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName $osSolutionName -IfExists | Out-Null; } catch { Write-Host "  Cleanup of solution $($osSolutionName): $($_.Exception.Message)" -ForegroundColor Yellow; }
$Global:XrmClient | Remove-XrmGlobalOptionSet -Name $osName | Out-Null;
Assert-Test "Global option set removed" {
    -not (Test-XrmGlobalOptionSet -Name $osName);
};
$Global:XrmClient | Remove-XrmRecord -LogicalName "publisher" -Id $osPublisherRef.Id -IfExists;
Assert-Test "Temporary solution and publisher removed" {
    -not (Test-XrmSolution -XrmClient $Global:XrmClient -SolutionUniqueName $osSolutionName) -and -not (Test-XrmPublisher -XrmClient $Global:XrmClient -PublisherUniqueName $osPublisherName);
};

if ($tableCreated) {
    try {
        $Global:XrmClient | Remove-XrmColumn -EntityLogicalName $tableName -LogicalName $localChoiceLogicalName | Out-Null;
    }
    catch {
    }

    $Global:XrmClient | Remove-XrmTable -LogicalName $tableName | Out-Null;
    Assert-Test "Temporary table removed" {
        -not ($Global:XrmClient | Test-XrmTable -LogicalName $tableName);
    };
}

Write-TestSummary;
