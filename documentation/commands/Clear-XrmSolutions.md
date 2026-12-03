# Command : `Clear-XrmSolutions` 

## Description

**Select solutions to uninstall.** : Select solutions (managed or unmanaged) and uninstall them one after the other (see Uninstall-XrmSolution: system job, watched until its end).
A solution that fails is displayed and the next one is processed.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Columns|String[]|2|false|@("solutionid", "uniquename", "friendlyname", "version", "ismanaged", "installedon", "createdby", "publisherid", "modifiedon", "modifiedby")|Specify expected columns to retrieve. (Default : id, uniquename, friendlyname, version, ismanaged, installedon, createdby, publisherid, modifiedon, modifiedby)
TimeOutInMinutes|Int32|3|false|45|Maximum wait for each solution uninstall, in minutes. The job keeps running on the platform after it. (Default: 45)
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void.

## Usage

```Powershell 
Clear-XrmSolutions [[-XrmClient] <ServiceClient>] [[-Columns] <String[]>] [[-TimeOutInMinutes] <Int32>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Clear-XrmSolutions -XrmClient $xrmClient -TimeOutInMinutes 90;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Clear-XrmSolutions.md


