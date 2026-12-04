# Command : `Get-XrmRootBusinessUnit` 

## Description

**Retrieve root business unit.** : Get top  business unit of organization.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Columns|String[]|2|false|@("*")|Specify expected columns to retrieve. (Default : all columns)

## Outputs
PSCustomObject. Business unit row (XrmObject) that has no parent.

## Usage

```Powershell 
Get-XrmRootBusinessUnit [[-XrmClient] <ServiceClient>] [[-Columns] <String[]>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
$rootBusinessUnit = $xrmClient | Get-XrmRootBusinessUnit -Columns "name";
$team = New-XrmEntity -LogicalName "team" -Attributes @{ "name" = "Contoso Sales"; "businessunitid" = $rootBusinessUnit.Reference };
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmRootBusinessUnit.md


