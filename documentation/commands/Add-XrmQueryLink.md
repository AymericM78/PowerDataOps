# Command : `Add-XrmQueryLink` 

## Description

**Add link entity to given query expression.** : Add new link to given query expression to join to another table / entity.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
Query|QueryExpression|1|true||QueryExpression where link should be add.
FromAttributeName|String|2|true||Gets or sets the logical name of the attribute of the entity that you are linking from.
ToEntityName|String|3|true||Gets or sets the logical name of the entity that you are linking to.
ToAttributeName|String|4|false||Gets or sets the logical name of the attribute of the entity that you are linking to.
Alias|String|5|false||Alias of the linked entity (EntityAlias). Its columns are then returned as alias.column.
JoinOperator|JoinOperator|6|false|Inner|Join operator of the link: Inner, LeftOuter, Natural, Exists, In, Any, NotAny, All, NotAll or MatchFirstRowUsingCrossApply. (Default: Inner)

## Outputs
Microsoft.Xrm.Sdk.Query.LinkEntity. The new link, to add columns and conditions to it (Add-XrmQueryLinkColumns, Add-XrmQueryLinkCondition).

## Usage

```Powershell 
Add-XrmQueryLink [-Query] <QueryExpression> [-FromAttributeName] <String> [-ToEntityName] <String> [[-ToAttributeName] <String>] [[-Alias] <String>] [[-JoinOperator] {Inner | LeftOuter | Natural | MatchFirstRowUsingCrossApply | In | Exists | Any | NotAny | All | NotAll}] [<CommonParameters>]
``` 

## Examples

```Powershell 
$query = New-XrmQueryExpression -LogicalName "contact" -Columns "fullname";
$link = $query | Add-XrmQueryLink -ToEntityName "account" -FromAttributeName "parentcustomerid" -ToAttributeName "accountid" -Alias "parentaccount" -JoinOperator LeftOuter;
$link | Add-XrmQueryLinkColumns -Columns "name" | Out-Null;
$contacts = $xrmClient | Get-XrmMultipleRecords -Query $query;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Add-XrmQueryLink.md


