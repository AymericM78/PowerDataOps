# Command : `Get-XrmEntitiesLogicalName` 

## Description

**Retrieve entities logicalname** : Get list of entity / table logical names.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)

## Outputs
String[]. Logical names of every table, sorted.

## Usage

```Powershell 
Get-XrmEntitiesLogicalName [[-XrmClient] <ServiceClient>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$tableNames = Get-XrmEntitiesLogicalName -XrmClient $xrmClient;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmEntitiesLogicalName.md


