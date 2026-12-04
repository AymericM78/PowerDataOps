# Command : `Add-XrmQueryOrder` 

## Description

**Add order to query expression.** : Set sort order to query expression.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
Query|QueryExpression|1|true||QueryExpression where sort should be add.
Field|String|2|true||Column / attribute logical name to sort.
OrderType|OrderType|3|true||Specify order on given column : ascending or descending.

## Outputs
Microsoft.Xrm.Sdk.Query.QueryExpression. The query, for pipeline chaining.

## Usage

```Powershell 
Add-XrmQueryOrder [-Query] <QueryExpression> [-Field] <String> [-OrderType] {Ascending | Descending} [<CommonParameters>]
``` 

## Examples

```Powershell 
$query = New-XrmQueryExpression -LogicalName "account" -Columns "name", "createdon";
$query = $query | Add-XrmQueryOrder -Field "createdon" -OrderType Descending;
$accounts = $xrmClient | Get-XrmMultipleRecords -Query $query;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Add-XrmQueryOrder.md


