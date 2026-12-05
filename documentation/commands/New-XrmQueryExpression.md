# Command : `New-XrmQueryExpression` 

## Description

**Return QueryExpression object instance.** : Initialize new query expression object, with NoLock set.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
LogicalName|String|1|true||Gets or sets the entity name to query.
Columns|String[]|2|false||Gets or sets the columns to return in the query results. "*" returns all columns; without this parameter, only the primary key is returned.
TopCount|Int32|3|false|0|Gets or sets the number of rows to be returned. Without this parameter, no limit is set (the declaration said 1000 until 2.0.0.81, a value that was never applied: B36).

## Outputs
Microsoft.Xrm.Sdk.Query.QueryExpression. The query, for pipeline chaining.

## Usage

```Powershell 
New-XrmQueryExpression [-LogicalName] <String> [[-Columns] <String[]>] [[-TopCount] <Int32>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
$query = New-XrmQueryExpression -LogicalName "account" -Columns "name", "accountnumber" -TopCount 50;
$query = $query | Add-XrmQueryCondition -Field "statecode" -Condition Equal -Values 0;
$accounts = $xrmClient | Get-XrmMultipleRecords -Query $query;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/New-XrmQueryExpression.md


