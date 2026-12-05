<#
    Integration Test: Add-XrmForm, Upsert-XrmForm, Set-XrmForm
    Create a main form from its FormXML, then from a source form (InitializeFrom) for another table:
    -EntityLogicalName was ignored with -SourceReference, the form was created on the table of the source form (M29).
    Upsert-XrmForm (create with the given Id, then update in place) and Set-XrmForm (name, description, FormXML, -Labels,
    -SolutionUniqueName), read back from the draft: an updated form stays unpublished.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$suffix = Get-Random -Minimum 10000 -Maximum 99999;
$createdForms = [System.Collections.Generic.List[Microsoft.Xrm.Sdk.EntityReference]]::new();
$formPublisherRef = $null;
$formSolutionRef = $null;

Write-Section "Setup - source forms";
$accountForm = @(Get-XrmForms -XrmClient $Global:XrmClient -EntityLogicalName "account" -FormType 2 -Columns "name", "formxml", "objecttypecode") | Select-Object -First 1;
$contactForm = @(Get-XrmForms -XrmClient $Global:XrmClient -EntityLogicalName "contact" -FormType 2 -Columns "name", "formxml", "objecttypecode") | Select-Object -First 1;
Assert-Test "Account and contact main forms found ('$($accountForm.name)', '$($contactForm.name)')" { $null -ne $accountForm -and $null -ne $contactForm };

try {
    Write-Section "Add-XrmForm from FormXML";
    $formRef = Add-XrmForm -XrmClient $Global:XrmClient -EntityLogicalName "account" -Name "PDO form $suffix" -FormXml $accountForm.formxml -FormType 2 -Description "PDO test";
    if ($formRef) { $createdForms.Add($formRef); }
    $form = $Global:XrmClient | Get-XrmRecord -LogicalName "systemform" -Id $formRef.Id -Columns "name", "objecttypecode", "description";
    Assert-Test "Form created on account" { $null -ne $form -and $form.name -eq "PDO form $suffix" -and ($form | Get-XrmRowValue -Name "objecttypecode") -eq "account" -and $form.description -eq "PDO test" };

    Write-Section "Add-XrmForm -SourceReference -EntityLogicalName (M29)";
    # A contact form as source, an account form XML and account as table: the new form belongs to account
    $copyRef = Add-XrmForm -XrmClient $Global:XrmClient -EntityLogicalName "account" -Name "PDO form from source $suffix" -FormXml $accountForm.formxml -FormType 2 -SourceReference $contactForm.Reference;
    if ($copyRef) { $createdForms.Add($copyRef); }
    $copy = if ($copyRef) { $Global:XrmClient | Get-XrmRecord -LogicalName "systemform" -Id $copyRef.Id -Columns "name", "objecttypecode" } else { $null };
    $copyTable = if ($copy) { $copy | Get-XrmRowValue -Name "objecttypecode" } else { $null };
    Assert-Test "Form initialized from a contact form, created on account ($copyTable)" { $copyTable -eq "account" -and $copy.name -eq "PDO form from source $suffix" };

    $sameRef = Add-XrmForm -XrmClient $Global:XrmClient -Name "PDO form same table $suffix" -FormXml $contactForm.formxml -FormType 2 -SourceReference $contactForm.Reference;
    if ($sameRef) { $createdForms.Add($sameRef); }
    $same = if ($sameRef) { $Global:XrmClient | Get-XrmRecord -LogicalName "systemform" -Id $sameRef.Id -Columns "objecttypecode" } else { $null };
    Assert-Test "Without -EntityLogicalName, the table of the source form" { $same -and ($same | Get-XrmRowValue -Name "objecttypecode") -eq "contact" };

    # An updated form stays unpublished: Retrieve answers the previous values, the draft the new ones
    function Get-TestFormDraft {
        param([Guid]$Id)
        $draftQuery = New-XrmQueryExpression -LogicalName "systemform" -Columns "name", "description", "formxml", "type", "objecttypecode" | Add-XrmQueryCondition -Field "formid" -Condition Equal -Values $Id;
        @(Get-XrmMultipleComponents -XrmClient $Global:XrmClient -Query $draftQuery -Unpublished);
    }

    Write-Section "Setup - temporary publisher and solution";
    $formPublisherRef = Add-XrmPublisher -XrmClient $Global:XrmClient -UniqueName "pdoformpub$suffix" -DisplayName "PDO Form $suffix" -Prefix "pdofm" -OptionValuePrefix (10000 + ($suffix % 89999)) -Description "Integration test publisher";
    $formSolutionUniqueName = "pdoformsol$suffix";
    $formSolutionRef = Add-XrmSolution -XrmClient $Global:XrmClient -UniqueName $formSolutionUniqueName -DisplayName "PDO Form $suffix" -PublisherReference $formPublisherRef -Version "1.0.0.0" -Description "Integration test solution";
    Assert-Test "Temporary publisher and solution created" { $null -ne $formPublisherRef -and $null -ne $formSolutionRef };

    Write-Section "Upsert-XrmForm";
    $upsertFormId = [Guid]::NewGuid();
    $upsertFormRef = Upsert-XrmForm -XrmClient $Global:XrmClient -Id $upsertFormId -EntityLogicalName "account" -Name "PDO upsert form $suffix" -FormXml $accountForm.formxml -FormType 2 -Description "PDO upsert";
    $createdForms.Add((New-XrmEntityReference -LogicalName "systemform" -Id $upsertFormId));
    $upsertedForm = $Global:XrmClient | Get-XrmRecord -LogicalName "systemform" -Id $upsertFormId -Columns "name", "objecttypecode", "type", "description" -IfExists;
    Assert-Test "Upsert-XrmForm - created with the given Id: account main form" {
        $upsertFormRef -is [Microsoft.Xrm.Sdk.EntityReference] -and $upsertFormRef.Id -eq $upsertFormId -and $null -ne $upsertedForm -and $upsertedForm.name -eq "PDO upsert form $suffix" -and
        ($upsertedForm | Get-XrmRowValue -Name "objecttypecode") -eq "account" -and ($upsertedForm | Get-XrmRowValue -Name "type" -Raw) -eq 2 -and $upsertedForm.description -eq "PDO upsert";
    };

    Upsert-XrmForm -XrmClient $Global:XrmClient -Id $upsertFormId -EntityLogicalName "account" -Labels @{ 1033 = "PDO upsert form $suffix EN"; 1036 = "PDO upsert form $suffix FR" } -FormXml $accountForm.formxml -FormType 2 -Description "PDO upsert v2" -SolutionUniqueName $formSolutionUniqueName | Out-Null;
    $upsertedDraft = Get-TestFormDraft -Id $upsertFormId;
    $upsertFormLabels = Get-XrmLocalizedLabel -XrmClient $Global:XrmClient -EntityMoniker $upsertFormRef -AttributeName "name" -AsHashtable;
    Assert-Test "Upsert-XrmForm on an existing form - updated in place (draft name '$($upsertedDraft[0].name)')" {
        $upsertedDraft.Count -eq 1 -and $upsertedDraft[0].name -eq "PDO upsert form $suffix EN" -and $upsertedDraft[0].description -eq "PDO upsert v2";
    };
    Assert-Test "Upsert-XrmForm -Labels - both translations" { $upsertFormLabels[1033] -eq "PDO upsert form $suffix EN" -and $upsertFormLabels[1036] -eq "PDO upsert form $suffix FR" };
    Assert-Test "Upsert-XrmForm -SolutionUniqueName - form added to the solution (type 60)" {
        Test-XrmSolutionComponent -XrmClient $Global:XrmClient -SolutionUniqueName $formSolutionUniqueName -ComponentId $upsertFormId -ComponentType 60;
    };

    Write-Section "Set-XrmForm";
    # On the form created from its FormXML in the first section
    $setFormOutput = @(Set-XrmForm -XrmClient $Global:XrmClient -FormReference $formRef -Name "PDO form $suffix v2" -Description "PDO test v2");
    $setFormDraft = Get-TestFormDraft -Id $formRef.Id;
    Assert-Test "Set-XrmForm - returns the form reference only" { $setFormOutput.Count -eq 1 -and $setFormOutput[0] -is [Microsoft.Xrm.Sdk.EntityReference] -and $setFormOutput[0].Id -eq $formRef.Id };
    Assert-Test "Set-XrmForm -Name -Description - persisted (draft name '$($setFormDraft[0].name)'), table and type kept" {
        $setFormDraft.Count -eq 1 -and $setFormDraft[0].name -eq "PDO form $suffix v2" -and $setFormDraft[0].description -eq "PDO test v2" -and
        ($setFormDraft[0] | Get-XrmRowValue -Name "objecttypecode") -eq "account" -and ($setFormDraft[0] | Get-XrmRowValue -Name "type" -Raw) -eq 2;
    };

    # FormXml: a marker in the first English label of the copied XML
    $markedFormXml = [xml]$accountForm.formxml;
    $formMarkerNode = $markedFormXml.SelectSingleNode("//label[@languagecode='1033']");
    if ($null -eq $formMarkerNode) {
        Write-Host "  [SKIP] No English label in the account form XML: Set-XrmForm -FormXml not exercised" -ForegroundColor Yellow;
    }
    else {
        $formMarker = "PDO marker $suffix";
        $formMarkerNode.SetAttribute("description", $formMarker);
        Set-XrmForm -XrmClient $Global:XrmClient -FormReference $formRef -FormXml $markedFormXml.OuterXml | Out-Null;
        $formXmlDraft = Get-TestFormDraft -Id $formRef.Id;
        Assert-Test "Set-XrmForm -FormXml - draft FormXML holds the marker, name and description kept" {
            $formXmlDraft[0].formxml -like "*$formMarker*" -and $formXmlDraft[0].name -eq "PDO form $suffix v2" -and $formXmlDraft[0].description -eq "PDO test v2";
        };
    }

    # SetLocLabels writes the label of the base language (1033) into the name, whatever -LanguageCode picked
    Set-XrmForm -XrmClient $Global:XrmClient -FormReference $formRef -Labels @{ 1033 = "PDO form $suffix EN"; 1036 = "PDO form $suffix FR" } | Out-Null;
    $setFormLabels = Get-XrmLocalizedLabel -XrmClient $Global:XrmClient -EntityMoniker $formRef -AttributeName "name" -AsHashtable;
    $labelsFormDraft = Get-TestFormDraft -Id $formRef.Id;
    Assert-Test "Set-XrmForm -Labels - name from the English label ('$($labelsFormDraft[0].name)'), both translations" {
        $labelsFormDraft[0].name -eq "PDO form $suffix EN" -and $setFormLabels[1033] -eq "PDO form $suffix EN" -and $setFormLabels[1036] -eq "PDO form $suffix FR";
    };

    Set-XrmForm -XrmClient $Global:XrmClient -FormReference $formRef -Name "PDO form $suffix v3" -SolutionUniqueName $formSolutionUniqueName | Out-Null;
    $solutionFormDraft = Get-TestFormDraft -Id $formRef.Id;
    Assert-Test "Set-XrmForm -SolutionUniqueName - form added to the solution (type 60), name written" {
        $solutionFormDraft[0].name -eq "PDO form $suffix v3" -and (Test-XrmSolutionComponent -XrmClient $Global:XrmClient -SolutionUniqueName $formSolutionUniqueName -ComponentId $formRef.Id -ComponentType 60);
    };
}
finally {
    Write-Section "Cleanup";
    foreach ($createdForm in $createdForms) {
        try { Remove-XrmForm -XrmClient $Global:XrmClient -FormReference $createdForm | Out-Null; } catch { Write-Host "  Form $($createdForm.Id) not removed: $($_.Exception.Message)" -ForegroundColor Yellow; }
    }
    $left = @($createdForms | Where-Object { $Global:XrmClient | Get-XrmRecord -LogicalName "systemform" -Id $_.Id -Columns "name" -IfExists });
    Assert-Test "Test forms removed" { $left.Count -eq 0 };
    if ($formSolutionRef) { try { $Global:XrmClient | Remove-XrmRecord -LogicalName "solution" -Id $formSolutionRef.Id -ErrorAction Stop; } catch { Write-Host "  Solution not removed: $($_.Exception.Message)" -ForegroundColor Yellow; } }
    if ($formPublisherRef) { try { $Global:XrmClient | Remove-XrmRecord -LogicalName "publisher" -Id $formPublisherRef.Id -ErrorAction Stop; } catch { Write-Host "  Publisher not removed: $($_.Exception.Message)" -ForegroundColor Yellow; } }
}

Write-TestSummary;
