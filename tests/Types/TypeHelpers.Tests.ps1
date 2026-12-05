<#
    Integration Test: Type Helpers
    Tests all New-Xrm* cmdlets from src/Types/
    Cmdlets: New-XrmEntity, New-XrmEntityReference, New-XrmEntityCollection,
             New-XrmLabel, New-XrmMoney, New-XrmOptionSetValue, New-XrmOptionSetValues,
             New-XrmContext
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

# ============================================================
# New-XrmEntity
# ============================================================
Write-Section "New-XrmEntity";

# Simple entity
$entity = New-XrmEntity -LogicalName "account";
Assert-Test "New-XrmEntity - LogicalName = 'account'" {
    $entity.LogicalName -eq "account";
};

# Entity with Id
$testId = [Guid]::NewGuid();
$entity = New-XrmEntity -LogicalName "contact" -Id $testId;
Assert-Test "New-XrmEntity with Id" {
    $entity.LogicalName -eq "contact" -and $entity.Id -eq $testId;
};

# Entity with Attributes
$entity = New-XrmEntity -LogicalName "account" -Attributes @{
    "name" = "Test";
    "revenue" = New-XrmMoney -Value 1000;
};
Assert-Test "New-XrmEntity with Attributes (name + revenue)" {
    $entity["name"] -eq "Test" -and $entity["revenue"].Value -eq 1000;
};

# ============================================================
# New-XrmEntityReference
# ============================================================
Write-Section "New-XrmEntityReference";

$ref = New-XrmEntityReference -LogicalName "account" -Id $testId;
Assert-Test "New-XrmEntityReference - LogicalName + Id" {
    $ref.LogicalName -eq "account" -and $ref.Id -eq $testId;
};

# ============================================================
# New-XrmEntityCollection
# ============================================================
Write-Section "New-XrmEntityCollection";

$e1 = New-XrmEntity -LogicalName "account" -Attributes @{ "name" = "A" };
$e2 = New-XrmEntity -LogicalName "account" -Attributes @{ "name" = "B" };
$collection = New-XrmEntityCollection -Entities @($e1, $e2);
Assert-Test "New-XrmEntityCollection - 2 entities" {
    $collection.Entities.Count -eq 2;
};

Assert-Test "New-XrmEntityCollection - returns an EntityCollection, not a List" {
    $collection.GetType().FullName -eq "Microsoft.Xrm.Sdk.EntityCollection";
};

$emptyCollection = New-XrmEntityCollection;
Assert-Test "New-XrmEntityCollection - no argument gives an empty collection" {
    $emptyCollection -is [Microsoft.Xrm.Sdk.EntityCollection] -and $emptyCollection.Entities.Count -eq 0;
};

$email = New-XrmEntity -LogicalName "email" -Attributes @{ "to" = $collection };
$serializer = [System.Runtime.Serialization.DataContractSerializer]::new([Microsoft.Xrm.Sdk.Entity]);
Assert-Test "New-XrmEntityCollection - stored in an attribute, the entity serializes" {
    $serializer.WriteObject([System.IO.MemoryStream]::new(), $email);
    $true;
};

# ============================================================
# New-XrmLabel
# ============================================================
Write-Section "New-XrmLabel";

$labelTest1 = New-XrmLabel -Text "Test Label";
Assert-Test "New-XrmLabel - default lang 1033" {
    $labelTest1.LocalizedLabels[0].Label -eq "Test Label" -and $labelTest1.LocalizedLabels[0].LanguageCode -eq 1033;
};

$labelTest2 = New-XrmLabel -Text "Libelle" -LanguageCode 1036;
Assert-Test "New-XrmLabel - French 1036" {
    $labelTest2.LocalizedLabels[0].Label -eq "Libelle" -and $labelTest2.LocalizedLabels[0].LanguageCode -eq 1036;
};

# ============================================================
# New-XrmMoney
# ============================================================
Write-Section "New-XrmMoney";

$money = New-XrmMoney -Value 99.50;
Assert-Test "New-XrmMoney - Value = 99.50" {
    $money.Value -eq 99.50;
};

# ============================================================
# New-XrmOptionSetValue
# ============================================================
Write-Section "New-XrmOptionSetValue";

$osv = New-XrmOptionSetValue -Value 3;
Assert-Test "New-XrmOptionSetValue - Value = 3" {
    $osv.Value -eq 3;
};

# ============================================================
# New-XrmOptionSetValues
# ============================================================
Write-Section "New-XrmOptionSetValues";

$osvs = New-XrmOptionSetValues -Values @(1, 2, 3);
Assert-Test "New-XrmOptionSetValues - 3 values" {
    $osvs.Count -eq 3 -and $osvs[0].Value -eq 1 -and $osvs[2].Value -eq 3;
};

# ============================================================
# ConvertTo-XrmObject(s) (M15, B34), Get-XrmAuthTypes (B41)
# ============================================================
Write-Section "ConvertTo-XrmObject(s), Get-XrmAuthTypes";

# A column of a link entity with a formatted value: alias.column_Value was the AliasedValue, not its value (M15)
$parentId = [Guid]::NewGuid();
$withAlias = [Microsoft.Xrm.Sdk.Entity]::new("contact", [Guid]::NewGuid());
$withAlias["acc.parentaccountid"] = [Microsoft.Xrm.Sdk.AliasedValue]::new("account", "parentaccountid", [Microsoft.Xrm.Sdk.EntityReference]::new("account", $parentId));
$withAlias.FormattedValues["acc.parentaccountid"] = "Parent";
$withAlias["acc.industrycode"] = [Microsoft.Xrm.Sdk.AliasedValue]::new("account", "industrycode", [Microsoft.Xrm.Sdk.OptionSetValue]::new(7));
$withAlias.FormattedValues["acc.industrycode"] = "Consulting";
$row = $withAlias | ConvertTo-XrmObject;
Assert-Test "Aliased lookup: formatted value, and _Value is the EntityReference (M15)" { $row.'acc.parentaccountid' -eq "Parent" -and $row.'acc.parentaccountid_Value' -is [Microsoft.Xrm.Sdk.EntityReference] -and $row.'acc.parentaccountid_Value'.Id -eq $parentId };
Assert-Test "Aliased choice: _Value is the OptionSetValue" { $row.'acc.industrycode_Value'.Value -eq 7 };

# Entities given with -InputObject came out as one Object[] (B34)
$entityA = [Microsoft.Xrm.Sdk.Entity]::new("account", [Guid]::NewGuid()); $entityA["name"] = "A";
$entityB = [Microsoft.Xrm.Sdk.Entity]::new("account", [Guid]::NewGuid()); $entityB["name"] = "B";
$byParameter = @(ConvertTo-XrmObjects -InputObject @($entityA, $entityB));
$byPipeline = @($entityA, $entityB | ConvertTo-XrmObjects);
Assert-Test "ConvertTo-XrmObjects -InputObject @(a, b): two rows (B34)" { $byParameter.Count -eq 2 -and $byParameter[0].name -eq "A" -and $byParameter[1].name -eq "B" };
Assert-Test "ConvertTo-XrmObjects through the pipeline: two rows" { $byPipeline.Count -eq 2 -and $byPipeline[1].name -eq "B" };

Assert-Test "Get-XrmAuthTypes lists Certificate (B41)" { (Get-XrmAuthTypes) -contains "Certificate" };

# ============================================================
Write-TestSummary;
