# Command : `Get-XrmMultipleRecords` 

## Description

**Retrieve multiple records with QueryExpression.** : Get rows from Microsoft Dataverse table with specified query (QueryBase).
This command use pagination to pull all records.
By default the rows are converted to custom objects and written to the pipeline one by one: no row gives nothing and one row gives a single object. Use AsArray to always get an array, and AsEntity to get the SDK Entity objects.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Query|QueryBase|2|true||Query that select and filter data from Microsoft Dataverse table: QueryExpression, QueryByAttribute or FetchExpression (QueryBase).<br/>A FetchExpression (e.g. New-XrmFetchExpression) is read page by page until the last row, unless it sets its own limit: a fetch with top, count or page returns the rows it asks for, in one call (count="5000" stops at 5,000 rows). An aggregate fetch is read in one call too.
PageSize|Int32|3|false|1000|Specify row count per page to pull. (Default: 1000)
ShowProgress|SwitchParameter|named|false|False|Display a progress bar while pages are retrieved.
AsArray|SwitchParameter|named|false|False|Return the rows as one array, never unrolled: an empty array when nothing matches, an array of one row for a single match.<br/>The array is written as ONE object: assign it to a variable ($rows = Get-XrmMultipleRecords ... -AsArray), do not wrap the call in @(). @(... -AsArray) is an array of one element holding the whole result: a foreach on it runs once, with every row at once.
AsEntity|SwitchParameter|named|false|False|Return the SDK Entity objects instead of converted custom objects (no formatted value columns).

## Outputs
Custom Objects array. Rows (= Entity records) are converted to custom object to simplify data operations. With AsEntity: Microsoft.Xrm.Sdk.Entity.

## Usage

```Powershell 
Get-XrmMultipleRecords [[-XrmClient] <ServiceClient>] [-Query] <QueryBase> [[-PageSize] <Int32>] [-ShowProgress] [-AsArray] [-AsEntity] [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
$queryAccounts = New-XrmQueryExpression -LogicalName "account" -Columns "*" `
                | Add-XrmQueryCondition -Field "name" -Condition Like -Values "D%" `
                | Add-XrmQueryCondition -Field "createdon" -Condition LastXMonths -Values 20;
$accounts = Get-XrmMultipleRecords -XrmClient $xrmClient -Query $queryAccounts;
``` 


```Powershell 
# Assign, then loop on the variable. Never @(Get-XrmMultipleRecords ... -AsArray): that nests the result in a one-element array
$accounts = Get-XrmMultipleRecords -XrmClient $xrmClient -Query $queryAccounts -AsArray;
Write-Host "$($accounts.Count) account(s)";
foreach ($account in $accounts) { $account | Get-XrmRowValue -Name "name"; }
``` 


```Powershell 
<entity name="contact"><attribute name="fullname" /></entity></fetch>';
$contacts = Get-XrmMultipleRecords -XrmClient $xrmClient -Query $fetch -AsArray;
``` 


```Powershell 
$entities = Get-XrmMultipleRecords -XrmClient $xrmClient -Query $queryAccounts -AsEntity -AsArray;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmMultipleRecords.md


