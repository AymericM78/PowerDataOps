# Command : `Write-XrmExcelSheet` 

## Description

**Write Excel Sheet.** : Push Microsoft Dataverse rows / entity records to Excel file on a specific sheet.
A new workbook is created with the rows as a formatted table (header row from HeaderMappings), then saved to ExcelFilePath.
Requires Windows and Microsoft Excel (COM automation).

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
ExcelFilePath|String|1|true||Full path to Excel file. An existing file is replaced. A relative path is read from the PowerShell location.
SheetName|String|2|true||Excel sheet name (cut to 31 characters). The table is named Table followed by the sheet name, its characters other than letters, digits and _ replaced by _.
Records|PSObject[]|3|true||Rows to write: rows as returned by Get-XrmMultipleRecords or Get-XrmRecord (values read from their Record entity), SDK entities (formatted value first: choice label, lookup name...),<br/>or other objects (values read from their properties).
HeaderMappings|OrderedDictionary|4|true||Ordered dictionary that maps each record column (attribute logicalname, the key) to its Excel column header (the value). Its order gives the order of the columns.
ColumnsSize|Int32[]|5|false|@()|Array that specify columns width, in column order.
TableStyle|String|6|false|TableStyleMedium15|Specify table template name. (Default: TableStyleMedium15)<br/>More information : https://docs.devexpress.com/OfficeFileAPI/DevExpress.Spreadsheet.BuiltInTableStyleId

## Outputs
System.Void. The workbook is saved to ExcelFilePath.

## Usage

```Powershell 
Write-XrmExcelSheet [-ExcelFilePath] <String> [-SheetName] <String> [-Records] <PSObject[]> [-HeaderMappings] <OrderedDictionary> [[-ColumnsSize] <Int32[]>] [[-TableStyle] <String>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$query = New-XrmQueryExpression -LogicalName "account" -Columns "name", "industrycode", "createdon";
$accounts = Get-XrmMultipleRecords -XrmClient $xrmClient -Query $query;
$headerMappings = [ordered]@{ "name" = "Account name"; "industrycode" = "Industry"; "createdon" = "Created on" };
Write-XrmExcelSheet -ExcelFilePath "C:\Temp\Accounts.xlsx" -SheetName "Accounts" -Records $accounts -HeaderMappings $headerMappings -ColumnsSize 40, 25, 20;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Write-XrmExcelSheet.md


