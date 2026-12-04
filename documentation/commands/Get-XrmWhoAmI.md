# Command : `Get-XrmWhoAmI` 

## Description

**Retrieve current user id.** : Get system user unique identifier.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)

## Outputs
System.Guid. Id of the system user the connector is signed in as.

## Usage

```Powershell 
Get-XrmWhoAmI [[-XrmClient] <ServiceClient>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
$userId = $xrmClient | Get-XrmWhoAmI;
$roles = $xrmClient | Get-XrmUserRoles -UserId $userId -Columns "name";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmWhoAmI.md


