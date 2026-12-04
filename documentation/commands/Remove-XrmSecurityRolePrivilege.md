# Command : `Remove-XrmSecurityRolePrivilege` 

## Description

**Remove a privilege from a security role.** : Remove a single privilege from an existing security role using the RemovePrivilegeRole SDK message.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
RoleReference|EntityReference|2|true||Entity reference of the security role.
PrivilegeId|Guid|3|true||Unique identifier of the privilege to remove.
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
Microsoft.Xrm.Sdk.OrganizationResponse. The RemovePrivilegeRole response.

## Usage

```Powershell 
Remove-XrmSecurityRolePrivilege [[-XrmClient] <ServiceClient>] [-RoleReference] <EntityReference> [-PrivilegeId] <Guid> [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
$roleRef = New-XrmEntityReference -LogicalName "role" -Id $roleId;
Remove-XrmSecurityRolePrivilege -RoleReference $roleRef -PrivilegeId $privilegeId;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Remove-XrmSecurityRolePrivilege.md
https://learn.microsoft.com/en-us/power-apps/developer/data-platform/webapi/reference/removeprivilegerole


