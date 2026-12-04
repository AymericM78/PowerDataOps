# Command : `Remove-XrmConnectionRole` 

## Description

**Delete a connection role from Microsoft Dataverse.** : Remove a connectionrole record.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
ConnectionRoleReference|EntityReference|2|true||EntityReference of the connectionrole record to delete.
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void.

## Usage

```Powershell 
Remove-XrmConnectionRole [[-XrmClient] <ServiceClient>] [-ConnectionRoleReference] <EntityReference> [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
$roleRef = New-XrmEntityReference -LogicalName "connectionrole" -Id $roleId;
Remove-XrmConnectionRole -ConnectionRoleReference $roleRef;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Remove-XrmConnectionRole.md
https://learn.microsoft.com/en-us/power-apps/developer/data-platform/describe-relationship-entities-connection-roles


