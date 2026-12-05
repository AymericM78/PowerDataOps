<#
    Integration Test: Get-XrmLabelText, New-XrmDevOpsSettings, New-XrmEntityReferenceCollection
    Offline: no Dataverse call.
    Get-XrmLabelText: requested language, fallback to the lowest language code, keys given as strings, empty labels refused.
    New-XrmDevOpsSettings: empty settings, a new object for each call.
    New-XrmEntityReferenceCollection: an EntityReferenceCollection for one or several references (never a List or an array), usable as a request field.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

# ============================================================
# Get-XrmLabelText
# ============================================================
Write-Section "Get-XrmLabelText";

$labels = @{ 1033 = "Active accounts"; 1036 = "Comptes actifs" };
$french = Get-XrmLabelText -Labels $labels -LanguageCode 1036;
Assert-Test "Requested language returned ($french)" { $french -eq "Comptes actifs" };

$english = Get-XrmLabelText -Labels $labels;
Assert-Test "Default language 1033 ($english)" { $english -eq "Active accounts" };

$fallback = Get-XrmLabelText -Labels @{ 1036 = "Comptes actifs" } -LanguageCode 1033;
Assert-Test "Requested language missing: the only label returned ($fallback)" { $fallback -eq "Comptes actifs" };

$lowest = Get-XrmLabelText -Labels @{ 3082 = "Cuentas"; 1036 = "Comptes"; 1031 = "Konten" } -LanguageCode 1033;
Assert-Test "Requested language missing: the label of the lowest language code ($lowest)" { $lowest -eq "Konten" };

$stringKeys = Get-XrmLabelText -Labels @{ "1033" = "Active accounts"; "1036" = "Comptes actifs" } -LanguageCode 1036;
Assert-Test "Language codes given as strings: requested language found ($stringKeys)" { $stringKeys -eq "Comptes actifs" };

$numberText = Get-XrmLabelText -Labels @{ 1033 = 42 };
Assert-Test "Value returned as a string" { $numberText -is [string] -and $numberText -eq "42" };

$emptyLabelsError = $null;
try { Get-XrmLabelText -Labels @{} -ErrorAction Stop | Out-Null; } catch { $emptyLabelsError = $_.Exception.Message; }
Assert-Test "Empty labels: refused by the parameter validation ($emptyLabelsError)" { $emptyLabelsError -like "*Labels*" };

# ============================================================
# New-XrmDevOpsSettings
# ============================================================
Write-Section "New-XrmDevOpsSettings";

$devOpsSettings = New-XrmDevOpsSettings;
$propertyNames = @($devOpsSettings.PSObject.Properties.Name | Sort-Object);
Assert-Test "Object with OrganizationName, ProjectName and Token ($($propertyNames -join ', '))" {
    ($propertyNames -join ",") -eq "OrganizationName,ProjectName,Token";
};
Assert-Test "Every setting is an empty string" {
    $devOpsSettings.OrganizationName -eq "" -and $devOpsSettings.ProjectName -eq "" -and $devOpsSettings.Token -eq "" -and $devOpsSettings.Token -is [string];
};

$otherSettings = New-XrmDevOpsSettings;
$devOpsSettings.OrganizationName = "contoso";
Assert-Test "A new object for each call: changing one leaves the other empty" { $otherSettings.OrganizationName -eq "" -and -not [object]::ReferenceEquals($devOpsSettings, $otherSettings) };

$connectionWithSettings = New-XrmConnection;
Assert-Test "New-XrmConnection holds empty DevOps settings of the same shape" {
    (@($connectionWithSettings.DevOpsSettings.PSObject.Properties.Name | Sort-Object) -join ",") -eq "OrganizationName,ProjectName,Token" -and $connectionWithSettings.DevOpsSettings.ProjectName -eq "";
};

# ============================================================
# New-XrmEntityReferenceCollection
# ============================================================
Write-Section "New-XrmEntityReferenceCollection";

$refA = New-XrmEntityReference -LogicalName "account" -Id ([Guid]::NewGuid());
$refB = New-XrmEntityReference -LogicalName "contact" -Id ([Guid]::NewGuid());

$collection = New-XrmEntityReferenceCollection -EntityReferences @($refA, $refB);
Assert-Test "Two references: an EntityReferenceCollection ($($collection.GetType().FullName))" { $collection -is [Microsoft.Xrm.Sdk.EntityReferenceCollection] };
Assert-Test "Two references, in the given order" { $collection.Count -eq 2 -and $collection[0].Id -eq $refA.Id -and $collection[1].LogicalName -eq "contact" -and $collection[1].Id -eq $refB.Id };

# Write-Output -NoEnumerate with a positional value returned a List<object> for a value that is not enumerable (patterns.md)
$single = New-XrmEntityReferenceCollection -EntityReferences @($refA);
Assert-Test "One reference: still an EntityReferenceCollection, not a List or an array ($($single.GetType().FullName))" {
    $single -is [Microsoft.Xrm.Sdk.EntityReferenceCollection] -and $single.Count -eq 1 -and $single[0].Id -eq $refA.Id;
};

$byValue = New-XrmEntityReferenceCollection -EntityReferences $refB;
Assert-Test "One reference given without an array" { $byValue -is [Microsoft.Xrm.Sdk.EntityReferenceCollection] -and $byValue.Count -eq 1 -and $byValue[0].Id -eq $refB.Id };

$associateRequest = [Microsoft.Xrm.Sdk.Messages.AssociateRequest]::new();
$assignError = $null;
try { $associateRequest.RelatedEntities = $collection; } catch { $assignError = $_.Exception.Message; }
Assert-Test "Accepted as a typed request field (AssociateRequest.RelatedEntities) $assignError" { $null -eq $assignError -and $associateRequest.RelatedEntities.Count -eq 2 };

$serializer = [System.Runtime.Serialization.DataContractSerializer]::new([Microsoft.Xrm.Sdk.EntityReferenceCollection]);
Assert-Test "The collection serializes" {
    $stream = [System.IO.MemoryStream]::new();
    $serializer.WriteObject($stream, $single);
    $stream.Length -gt 0;
};

$emptyError = $null;
try { New-XrmEntityReferenceCollection -EntityReferences @() -ErrorAction Stop | Out-Null; } catch { $emptyError = $_.Exception.Message; }
Assert-Test "Empty array: refused by the parameter binding ($emptyError)" { $emptyError -like "*EntityReferences*" };

# ============================================================
Write-TestSummary;
