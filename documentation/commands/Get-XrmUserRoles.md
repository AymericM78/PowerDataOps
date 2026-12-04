# Command : `Get-XrmUserRoles` 

## Description

**Retrieve user assigned security roles.** : Get security roles associated to given user.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
UserId|Guid|2|true||System user unique identifier.
Columns|String[]|3|false|@("*")|Specify expected columns to retrieve. (Default : all columns)

## Outputs
PSCustomObject[]. Role rows (XrmObject) assigned to the user directly (roles inherited from teams are not included).

## Usage

```Powershell 
Get-XrmUserRoles [[-XrmClient] <ServiceClient>] [-UserId] <Guid> [[-Columns] <String[]>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
$user = $xrmClient | Get-XrmUser -Email "john.doe@contoso.com" -Columns "fullname";
$roles = $xrmClient | Get-XrmUserRoles -UserId $user.Id -Columns "name", "businessunitid";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmUserRoles.md


