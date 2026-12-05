<#
    Integration Test: Add-XrmForm
    Create a main form from its FormXML, then from a source form (InitializeFrom) for another table:
    -EntityLogicalName was ignored with -SourceReference, the form was created on the table of the source form (M29).
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$suffix = Get-Random -Minimum 10000 -Maximum 99999;
$createdForms = [System.Collections.Generic.List[Microsoft.Xrm.Sdk.EntityReference]]::new();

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
}
finally {
    Write-Section "Cleanup";
    foreach ($createdForm in $createdForms) {
        try { Remove-XrmForm -XrmClient $Global:XrmClient -FormReference $createdForm | Out-Null; } catch { Write-Host "  Form $($createdForm.Id) not removed: $($_.Exception.Message)" -ForegroundColor Yellow; }
    }
    $left = @($createdForms | Where-Object { $Global:XrmClient | Get-XrmRecord -LogicalName "systemform" -Id $_.Id -Columns "name" -IfExists });
    Assert-Test "Test forms removed" { $left.Count -eq 0 };
}

Write-TestSummary;
