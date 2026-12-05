<#!
    Integration Test: Write-XrmExcelSheet / Read-XrmExcelSheet
    Validates readable object output and raw array compatibility,
    the inputs of Write-XrmExcelSheet (converted rows, entities, plain objects: M31),
    a sheet name with a space (B40), a header row below empty rows (M32)
    and that no EXCEL.EXE process is left behind (M33).
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

if (-not ($IsWindows -or $PSVersionTable.PSEdition -eq "Desktop") -or -not (Test-Path "Registry::HKEY_CLASSES_ROOT\Excel.Application")) {
    Write-Host "  [SKIP] Excel is not installed: Excel automation needs Windows and Excel." -ForegroundColor Yellow;
    Write-TestSummary;
    return;
}

function Get-ExcelProcessIds {
    return @(Get-Process -Name "EXCEL" -ErrorAction SilentlyContinue | ForEach-Object { $_.Id });
}
$excelBefore = Get-ExcelProcessIds;

Write-Section "Create Source Data";

$excelPrefix = Get-TestName -Prefix 'ReadExcel';
$account1 = New-XrmEntity -LogicalName 'account' -Attributes @{
    'name' = "$excelPrefix-Alpha";
    'accountnumber' = 'ACC-001';
};
$account2 = New-XrmEntity -LogicalName 'account' -Attributes @{
    'name' = "$excelPrefix-Beta";
    'accountnumber' = 'ACC-002';
};

$account1.Id = $Global:XrmClient | Add-XrmRecord -Record $account1;
$account2.Id = $Global:XrmClient | Add-XrmRecord -Record $account2;

Assert-Test "Account 1 created" {
    $account1.Id -ne [Guid]::Empty;
};
Assert-Test "Account 2 created" {
    $account2.Id -ne [Guid]::Empty;
};

$sourceRows = @(
    $Global:XrmClient | Get-XrmRecord -LogicalName 'account' -Id $account1.Id -Columns 'name', 'accountnumber';
    $Global:XrmClient | Get-XrmRecord -LogicalName 'account' -Id $account2.Id -Columns 'name', 'accountnumber';
);

$tempFolder = [System.IO.Path]::GetTempPath();
$excelFilePath = [System.IO.Path]::Combine($tempFolder, "$excelPrefix.xlsx");
$entityFilePath = [System.IO.Path]::Combine($tempFolder, "$excelPrefix-entities.xlsx");
$objectFilePath = [System.IO.Path]::Combine($tempFolder, "$excelPrefix-objects.xlsx");
$offsetFilePath = [System.IO.Path]::Combine($tempFolder, "$excelPrefix-offset.xlsx");
$headerMappings = [ordered]@{
    'name' = 'Name';
    'accountnumber' = 'Account Number';
};

Write-XrmExcelSheet -ExcelFilePath $excelFilePath -SheetName 'Accounts' -Records $sourceRows -HeaderMappings $headerMappings;
Assert-Test "Write-XrmExcelSheet creates the workbook" {
    (Test-Path $excelFilePath) -and ([System.IO.FileInfo]::new($excelFilePath).Length -gt 0);
};

Write-Section "Read Excel Sheet";

$rows = Read-XrmExcelSheet -ExcelFilePath $excelFilePath -SheetName 'Accounts';
Assert-Test "Read-XrmExcelSheet returns two data rows" {
    @($rows).Count -eq 2;
};
Assert-Test "Read-XrmExcelSheet exposes header names as properties" {
    $rows[0].PSObject.Properties.Name -contains 'Name' -and $rows[0].PSObject.Properties.Name -contains 'Account Number';
};
Assert-Test "Read-XrmExcelSheet returns expected first row values" {
    $rows[0].Name -eq $account1['name'] -and $rows[0].'Account Number' -eq $account1['accountnumber'];
};

$rawValues = Read-XrmExcelSheet -ExcelFilePath $excelFilePath -SheetName 'Accounts' -AsArray;
Assert-Test "Read-XrmExcelSheet -AsArray keeps the raw Excel 2D array" {
    $rawValues -is [System.Array] -and $rawValues.Rank -eq 2 -and $rawValues[1, 1] -eq 'Name';
};

Write-Section "Write-XrmExcelSheet inputs (M31, B40)";

# Entities, a sheet name with a space (the table name was "Table" + the sheet name: refused by Excel)
$entities = @(
    $Global:XrmClient | Get-XrmRecord -LogicalName 'account' -Id $account1.Id -Columns 'name', 'accountnumber' -AsEntity;
    $Global:XrmClient | Get-XrmRecord -LogicalName 'account' -Id $account2.Id -Columns 'name', 'accountnumber' -AsEntity;
);
$errorMessage = $null;
try {
    Write-XrmExcelSheet -ExcelFilePath $entityFilePath -SheetName 'My Accounts' -Records $entities -HeaderMappings $headerMappings -ErrorAction Stop;
}
catch {
    $errorMessage = $_.Exception.Message;
}
Assert-Test "Entities and a sheet name with a space: workbook written$(if ($errorMessage) { " ($errorMessage)" })" {
    -not $errorMessage -and (Test-Path $entityFilePath);
};
$entityRows = if (Test-Path $entityFilePath) { Read-XrmExcelSheet -ExcelFilePath $entityFilePath -SheetName 'My Accounts' } else { @() };
Assert-Test "Entities: values written (were empty)" {
    @($entityRows).Count -eq 2 -and $entityRows[1].Name -eq $account2['name'] -and $entityRows[1].'Account Number' -eq 'ACC-002';
};

# Plain objects, hashtables and SDK values on an entity built locally
$localEntity = New-XrmEntity -LogicalName 'account' -Attributes @{
    'name' = New-XrmEntityReference -LogicalName 'account' -Id $account1.Id;
    'accountnumber' = New-XrmOptionSetValue -Value 7;
};
$localEntity['name'].Name = "Reference name";
$objects = @(
    [PSCustomObject]@{ name = "Object row"; accountnumber = 42 },
    @{ name = "Hashtable row"; accountnumber = "H-1" },
    $localEntity
);
Write-XrmExcelSheet -ExcelFilePath $objectFilePath -SheetName 'A sheet name longer than thirty-one characters' -Records $objects -HeaderMappings $headerMappings;
$objectRows = Read-XrmExcelSheet -ExcelFilePath $objectFilePath -SheetName 'A sheet name longer than thirty';
Assert-Test "Sheet name cut at 31 characters" {
    @($objectRows).Count -eq 3;
};
Assert-Test "Plain object and hashtable rows written" {
    $objectRows[0].Name -eq "Object row" -and [string]$objectRows[0].'Account Number' -eq "42" -and $objectRows[1].Name -eq "Hashtable row" -and $objectRows[1].'Account Number' -eq "H-1";
};
Assert-Test "SDK values written as their value (reference name, option value)" {
    $objectRows[2].Name -eq "Reference name" -and [string]$objectRows[2].'Account Number' -eq "7";
};

Write-Section "Header row below empty rows (M32)";

# Move the table down: header on row 3, rows 1 and 2 empty, so the used range starts at row 3
Copy-Item -LiteralPath $excelFilePath -Destination $offsetFilePath -Force;
$excelApplication = New-Object -ComObject Excel.Application;
$workbook = $null; $sheet = $null; $insertedRows = $null;
try {
    $excelApplication.DisplayAlerts = $false;
    $workbook = $excelApplication.Workbooks.Open($offsetFilePath);
    $sheet = $workbook.Sheets.Item('Accounts');
    $insertedRows = $sheet.Range("1:2");
    $insertedRows.Insert() | Out-Null;
    $workbook.Save();
    $workbook.Close($false);
}
finally {
    # Same cleanup as the module: every COM object released, else this Excel stays in memory and fails the M33 check below
    & (Get-Module PowerDataOps) { param($application, $comObjects) Stop-XrmExcelApplicationInternal -Application $application -ComObjects $comObjects; } $excelApplication @($insertedRows, $sheet, $workbook);
}

$offsetRows = Read-XrmExcelSheet -ExcelFilePath $offsetFilePath -SheetName 'Accounts' -HeaderRowIndex 3;
Assert-Test "-HeaderRowIndex 3 reads the header of row 3 (read a data row before)" {
    @($offsetRows).Count -eq 2 -and $offsetRows[0].Name -eq $account1['name'];
};
$defaultRows = Read-XrmExcelSheet -ExcelFilePath $offsetFilePath -SheetName 'Accounts';
Assert-Test "Without -HeaderRowIndex, the first used row is the header" {
    @($defaultRows).Count -eq 2 -and $defaultRows[1].'Account Number' -eq 'ACC-002';
};
$errorMessage = $null;
try {
    Read-XrmExcelSheet -ExcelFilePath $offsetFilePath -SheetName 'Accounts' -HeaderRowIndex 1 -ErrorAction Stop | Out-Null;
}
catch {
    $errorMessage = $_.Exception.Message;
}
Assert-Test "-HeaderRowIndex 1 on an empty row: clear error ($errorMessage)" {
    $errorMessage -like "*does not contain header row 1*row 3*";
};

Write-Section "No Excel process left (M33)";

$deadline = (Get-Date).AddSeconds(15);
do {
    $leftOver = @(Get-ExcelProcessIds | Where-Object { $excelBefore -notcontains $_ });
    if ($leftOver.Count -eq 0) { break; }
    Start-Sleep -Seconds 1;
} while ((Get-Date) -lt $deadline);
Assert-Test "No EXCEL.EXE started by the test is still running ($($leftOver.Count) left)" {
    $leftOver.Count -eq 0;
};
# Not stopped here: an Excel opened by the user during the test would be stopped too

Write-Section "Cleanup";
foreach ($path in @($excelFilePath, $entityFilePath, $objectFilePath, $offsetFilePath)) {
    if (Test-Path -LiteralPath $path) {
        Remove-Item -LiteralPath $path -Force;
    }
}
$Global:XrmClient | Remove-XrmRecord -LogicalName 'account' -Id $account1.Id;
$Global:XrmClient | Remove-XrmRecord -LogicalName 'account' -Id $account2.Id;
Assert-Test "Temporary workbooks deleted" {
    -not (Test-Path $excelFilePath) -and -not (Test-Path $offsetFilePath);
};
Assert-Test "Temporary accounts deleted" {
    -not ($Global:XrmClient | Get-XrmRecord -LogicalName 'account' -Id $account1.Id -Columns 'name' -IfExists);
};

Write-TestSummary;
