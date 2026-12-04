# Command : `Get-XrmOrganization` 

## Description

**Get Organization object.** : Retrieve default organization record from target instance.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Columns|String[]|2|false|@("*")|Specify expected columns to retrieve. (Default : all columns)

## Outputs
PSCustomObject. The organization row (see Get-XrmMultipleRecords).

## Usage

```Powershell 
Get-XrmOrganization [[-XrmClient] <ServiceClient>] [[-Columns] <String[]>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$organization = Get-XrmOrganization -XrmClient $xrmClient -Columns "name", "languagecode";
$organization.name;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmOrganization.md


