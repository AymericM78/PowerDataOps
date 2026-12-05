<#
    Integration Test: solution component types (brief S01)
    Get-XrmSolutionComponentType (organization first, classic table as fallback) and Get-XrmSolutionComponentName fallback.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

Write-Section "Get-XrmSolutionComponentType";

$definitionQuery = New-XrmQueryExpression -LogicalName "solutioncomponentdefinition" -Columns "solutioncomponenttype", "name" | Add-XrmQueryCondition -Field "primaryentityname" -Condition Equal -Values "connectionreference";
$definition = Get-XrmMultipleRecords -XrmClient $Global:XrmClient -Query $definitionQuery -AsEntity | Select-Object -First 1;
$expectedConnectionReferenceType = [int]$definition["solutioncomponenttype"];

Assert-Test "connectionreference: code of the organization ($expectedConnectionReferenceType)" {
    (Get-XrmSolutionComponentType -XrmClient $Global:XrmClient -LogicalName "connectionreference") -eq $expectedConnectionReferenceType;
};
Assert-Test "environmentvariabledefinition: 380" { (Get-XrmSolutionComponentType -XrmClient $Global:XrmClient -LogicalName "environmentvariabledefinition") -eq 380 };
Assert-Test "savedquery (not in solutioncomponentdefinition): 26 from the classic table" { (Get-XrmSolutionComponentType -XrmClient $Global:XrmClient -LogicalName "savedquery") -eq 26 };
Assert-Test "-Name 'SavedQuery': 26" { (Get-XrmSolutionComponentType -XrmClient $Global:XrmClient -Name "SavedQuery") -eq 26 };
Assert-Test "-Name of a solution-aware table: organization code" { (Get-XrmSolutionComponentType -XrmClient $Global:XrmClient -Name $definition["name"]) -eq $expectedConnectionReferenceType };

$unknownError = $null;
try { Get-XrmSolutionComponentType -XrmClient $Global:XrmClient -LogicalName "pdo_nosuchtable" | Out-Null; } catch { $unknownError = $_.Exception.Message; }
Assert-Test "Unknown table raises an error" { $unknownError -like "*pdo_nosuchtable*" };

$cache = @{};
Get-XrmSolutionComponentType -XrmClient $Global:XrmClient -LogicalName "connectionreference" -Cache $cache | Out-Null;
Get-XrmSolutionComponentType -XrmClient $Global:XrmClient -LogicalName "savedquery" -Cache $cache | Out-Null;
Assert-Test "-Cache: filled by the caller's hashtable" { $cache.Count -eq 2 -and $cache["logicalname|connectionreference"] -eq $expectedConnectionReferenceType };

Write-Section "Get-XrmSolutionComponentName";
Assert-Test "Classic type without client: 26 => SavedQuery" { (Get-XrmSolutionComponentName -SolutionComponentType 26) -eq "SavedQuery" };
Assert-Test "App module: 80 => AppModule, and back" {
    (Get-XrmSolutionComponentName -XrmClient $Global:XrmClient -SolutionComponentType 80) -eq "AppModule" -and (Get-XrmSolutionComponentType -XrmClient $Global:XrmClient -Name "AppModule") -eq 80;
};
Assert-Test "Organization type: name from solutioncomponentdefinition (was 'Unknown solution component type')" {
    (Get-XrmSolutionComponentName -XrmClient $Global:XrmClient -SolutionComponentType $expectedConnectionReferenceType) -eq $definition["name"];
};

# ============================================================
# Platform names (M21): "Option Set" was refused by RemoveActiveCustomizations and found no layer
# ============================================================
Write-Section "Platform names of the component types (M21)";
Assert-Test "-PlatformName: 9 => OptionSet, 91 => PluginAssembly, 92 => SdkMessageProcessingStep, 300 => CanvasApp, 36 => Template" {
    (Get-XrmSolutionComponentName -SolutionComponentType 9 -PlatformName) -ceq "OptionSet" -and (Get-XrmSolutionComponentName -SolutionComponentType 91 -PlatformName) -ceq "PluginAssembly" -and
    (Get-XrmSolutionComponentName -SolutionComponentType 92 -PlatformName) -ceq "SdkMessageProcessingStep" -and (Get-XrmSolutionComponentName -SolutionComponentType 300 -PlatformName) -ceq "CanvasApp" -and
    (Get-XrmSolutionComponentName -SolutionComponentType 36 -PlatformName) -ceq "Template";
};
Assert-Test "Without -PlatformName: the names of 2.0.0.80 (output kept): 'Option Set', 'SDK Message Processing Step', 'Email Template', 'SavedQuery'" {
    (Get-XrmSolutionComponentName -SolutionComponentType 9) -ceq "Option Set" -and (Get-XrmSolutionComponentName -SolutionComponentType 92) -ceq "SDK Message Processing Step" -and
    (Get-XrmSolutionComponentName -SolutionComponentType 36) -ceq "Email Template" -and (Get-XrmSolutionComponentName -SolutionComponentType 26) -ceq "SavedQuery";
};
Assert-Test "Each name without -PlatformName resolves to the platform name of its own type" {
    $table = & (Get-Module PowerDataOps) { Get-XrmSolutionComponentTypeTableInternal };
    $mismatches = @($table.Keys | Where-Object { $_ -notin @(371, 372) } | Where-Object {
        $code = $_; $name = Get-XrmSolutionComponentName -SolutionComponentType $code;
        (& (Get-Module PowerDataOps) { param($n) Resolve-XrmSolutionComponentNameInternal -Name $n } $name) -cne $table[$code];
    });
    $mismatches.Count -eq 0;
};
Assert-Test "Former names still accepted by -Name: 'Option Set' => 9, 'Email Template' => 36, 'SDK Message Processing Step' => 92" {
    (Get-XrmSolutionComponentType -XrmClient $Global:XrmClient -Name "Option Set") -eq 9 -and (Get-XrmSolutionComponentType -XrmClient $Global:XrmClient -Name "Email Template") -eq 36 -and
    (Get-XrmSolutionComponentType -XrmClient $Global:XrmClient -Name "SDK Message Processing Step") -eq 92;
};
Assert-Test "Every name of the table without spaces, except the types that are not tables" {
    $table = & (Get-Module PowerDataOps) { Get-XrmSolutionComponentTypeTableInternal };
    @($table.Keys | Where-Object { $table[$_] -match ' ' -and $_ -notin @(4, 5, 6, 7, 8, 11, 12, 13, 21, 166) }).Count -eq 0;
};

$m21OptionSetName = "new_pdom21$(Get-Random -Minimum 10000 -Maximum 99999)";
$m21OptionSet = [Microsoft.Xrm.Sdk.Metadata.OptionSetMetadata]::new();
$m21OptionSet.Name = $m21OptionSetName;
$m21OptionSet.DisplayName = New-XrmLabel -Text "PDO M21";
$m21OptionSet.IsGlobal = $true;
$m21OptionSet.Options.Add((New-XrmOption -Value 100000 -Label (New-XrmLabel -Text "A")));
$m21Response = $Global:XrmClient | Add-XrmGlobalOptionSet -OptionSetMetadata $m21OptionSet;
$m21OptionSetId = $m21Response.Results["OptionSetId"];
try {
    $current = Test-XrmComponentCustomization -XrmClient $Global:XrmClient -ComponentId $m21OptionSetId -SolutionComponentName "OptionSet" -ReturnDetails;
    $former = Test-XrmComponentCustomization -XrmClient $Global:XrmClient -ComponentId $m21OptionSetId -SolutionComponentName "Option Set" -ReturnDetails;
    Assert-Test "Active layer of a new option set found with 'OptionSet' and with 'Option Set' (no layer before)" {
        $current.LayerId -ne [Guid]::Empty -and $former.LayerId -ne [Guid]::Empty -and $former.SolutionComponentName -ceq "OptionSet";
    };
    $removeError = $null;
    try { Remove-XrmActiveCustomizations -XrmClient $Global:XrmClient -SolutionComponentName "Option Set" -ComponentId $m21OptionSetId -ErrorAction Stop | Out-Null; } catch { $removeError = $_.Exception.Message; }
    Assert-Test "RemoveActiveCustomizations with 'Option Set': the platform reads the name (was 'Invalid Platform Name') ($removeError)" {
        $removeError -notlike "*Invalid Platform Name*" -and $removeError -like "*unmanaged*";
    };
}
finally {
    $Global:XrmClient | Remove-XrmGlobalOptionSet -Name $m21OptionSetName | Out-Null;
}
Assert-Test "Test option set removed" { -not (Test-XrmGlobalOptionSet -XrmClient $Global:XrmClient -Name $m21OptionSetName) };

Write-TestSummary;
