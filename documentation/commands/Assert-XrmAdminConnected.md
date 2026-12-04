# Command : `Assert-XrmAdminConnected` 

## Description

**Check that the session is connected with Connect-XrmAdmin.** : This command is done each time we need to run admin operation.
This mean that we need to proceed to Connect-XrmAdmin before.
It loads the module Microsoft.PowerApps.Administration.PowerShell, then raises an error when Connect-XrmAdmin was not run. The admin roles of the account are not checked.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------

## Outputs
System.Void. An error is raised when the session is not connected with Connect-XrmAdmin.

## Usage

```Powershell 
Assert-XrmAdminConnected [<CommonParameters>]
``` 

## Examples

```Powershell 
Assert-XrmAdminConnected;
$environments = Get-AdminPowerAppEnvironment;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Assert-XrmAdminConnected.md


