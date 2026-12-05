<#
    Integration Test: Get-XrmUserBusinessUnit
    Business unit of the connected user (compared with businessunitid of its systemuser row), all columns or the asked ones,
    client from the pipeline; an unknown user raises an error. Read only.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

Write-Section "Get-XrmUserBusinessUnit";

$userId = $Global:XrmClient | Get-XrmWhoAmI;
$user = Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "systemuser" -Id $userId -Columns "businessunitid";
$expectedBusinessUnitId = $user.businessunitid_Value.Id;
Assert-Test "Connected user and its business unit read ($expectedBusinessUnitId)" { $null -ne $expectedBusinessUnitId -and $expectedBusinessUnitId -ne [Guid]::Empty };

$businessUnit = Get-XrmUserBusinessUnit -XrmClient $Global:XrmClient -UserId $userId;
Assert-Test "Business unit row of the user" {
    $null -ne $businessUnit -and $businessUnit.Id -eq $expectedBusinessUnitId -and $businessUnit.Reference.LogicalName -eq "businessunit" -and -not [string]::IsNullOrEmpty($businessUnit.name);
};
Assert-Test "All columns by default (name, createdon, parentbusinessunitid among them)" {
    $null -ne $businessUnit.PSObject.Properties["createdon"] -and $null -ne $businessUnit.PSObject.Properties["name"] -and @($businessUnit.Record.Attributes.Keys).Count -gt 5;
};

$withColumns = $Global:XrmClient | Get-XrmUserBusinessUnit -UserId $userId -Columns "name";
Assert-Test "-Columns name, client from the pipeline: only the asked column read" {
    $withColumns.Id -eq $expectedBusinessUnitId -and $withColumns.name -eq $businessUnit.name -and $null -eq $withColumns.PSObject.Properties["createdon"];
};

$rootBusinessUnit = Get-XrmRootBusinessUnit -XrmClient $Global:XrmClient;
if (-not ($businessUnit | Get-XrmRowValue -Name "parentbusinessunitid" -AsId)) {
    Assert-Test "User in the root business unit: same row as Get-XrmRootBusinessUnit" { $businessUnit.Id -eq $rootBusinessUnit.Id };
}

$unknownUserId = [Guid]::NewGuid();
$unknownError = $null;
try { Get-XrmUserBusinessUnit -XrmClient $Global:XrmClient -UserId $unknownUserId -ErrorAction Stop | Out-Null; } catch { $unknownError = $_.Exception.Message; }
Assert-Test "Unknown user: error naming the user ($unknownError)" { $unknownError -like "*$unknownUserId*" };

Write-TestSummary;
