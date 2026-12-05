# Command : `Read-XrmExcelSheet` 

## Description

**Read Excel Sheet.** : Read a worksheet and return a collection of objects using the header row as property names.
Use -AsArray to keep the legacy raw Excel array behavior.
Requires Windows and Microsoft Excel (COM automation).

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
ExcelFilePath|String|1|true||Full path to Excel file. A relative path is read from the PowerShell location.
SheetName|String|2|true||Excel sheet name.
HeaderRowIndex|Int32|3|false|1|Row number of the sheet that contains the column headers (row 3 when the table starts at A3). Default: the first row that holds a value.
AsArray|SwitchParameter|named|false|False|Return the raw Excel value array instead of PSCustomObject rows.

## Outputs
PSCustomObject. One object per non-empty row below the header row, with one property per column header (an empty header gives ColumnN, a repeated one gets a number suffix). With AsArray: System.Object[,], the raw values of the used range (1-based indexes; a single value for a one-cell range).

## Usage

```Powershell 
Read-XrmExcelSheet [-ExcelFilePath] <String> [-SheetName] <String> [[-HeaderRowIndex] <Int32>] [-AsArray] [<CommonParameters>]
``` 

## Examples

```Powershell 
$rows = Read-XrmExcelSheet -ExcelFilePath "C:\Temp\Accounts.xlsx" -SheetName "Accounts";
foreach ($row in $rows) {
    $account = New-XrmEntity -LogicalName "account" -Attributes @{ "name" = $row.Name };
    Add-XrmRecord -XrmClient $xrmClient -Record $account | Out-Null;
}
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Read-XrmExcelSheet.md


