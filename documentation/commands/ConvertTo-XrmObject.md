# Command : `ConvertTo-XrmObject` 

## Description

**Transform Entity to custom object.** : Represent Entity object to custom object.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
Record|Entity|1|true||Entity record / table row (Entity).

## Outputs
PSCustomObject. Row with Id, LogicalName, Record (the Entity), Reference (EntityReference) and one property per column: the formatted value when there is one (the raw value is then in a second property suffixed with _Value), otherwise the value.

## Usage

```Powershell 
ConvertTo-XrmObject [-Record] <Entity> [<CommonParameters>]
``` 

## Examples

```Powershell 
$entity = Get-XrmRecord -XrmClient $xrmClient -LogicalName "account" -Id $accountId -Columns "name", "industrycode" -AsEntity;
$account = $entity | ConvertTo-XrmObject;
$industryLabel = $account.industrycode;
$industryValue = $account.industrycode_Value;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/ConvertTo-XrmObject.md


