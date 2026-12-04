# Command : `Remove-XrmUserRoles` 

## Description

**Remove security roles to user.** : Unassign one or multiple roles to given user.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
UserReference|EntityReference|2|true||Reference of the system user. (EntityReference)
Roles|Guid[]|3|true|@()|Roles unique identifier array to add.
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void.

## Usage

```Powershell 
Remove-XrmUserRoles [[-XrmClient] <ServiceClient>] [-UserReference] <EntityReference> [-Roles] <Guid[]> [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
$user = Get-XrmUser -Email "user@contoso.com";
Remove-XrmUserRoles -UserReference $user.Reference -Roles @($roleId1, $roleId2);
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Remove-XrmUserRoles.md


