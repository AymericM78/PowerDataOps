# Command : `Get-XrmUsersRoles` 

## Description

**Retrieve assigned security roles for all users.** : Get all users with associated roles. This could help to determine unused roles or bad configurations.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Columns|String[]|2|false|@("fullname", "internalemailaddress")|Specify expected columns to retrieve. (Default : fullname, internalemailaddress)
Query|QueryBase|3|false||Query used to select user records. Columns is then ignored. (Default: all users)

## Outputs
PSCustomObject[]. One object per user and assigned role: UserName, RoleName, UserObject (user row) and RoleObject (role row).

## Usage

```Powershell 
Get-XrmUsersRoles [[-XrmClient] <ServiceClient>] [[-Columns] <String[]>] [[-Query] <QueryBase>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
$query = New-XrmQueryExpression -LogicalName "systemuser" -Columns "fullname" | Add-XrmQueryCondition -Field "isdisabled" -Condition Equal -Values $false;
$usersRoles = $xrmClient | Get-XrmUsersRoles -Query $query;
$usersRoles | Group-Object -Property RoleName | Sort-Object -Property Count;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmUsersRoles.md


