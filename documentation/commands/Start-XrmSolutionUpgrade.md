# Command : `Start-XrmSolutionUpgrade` 

## Description

**Start delete and promote operation for solution.** : Replace managed solution by new one after import.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
SolutionUniqueName|String|2|true||Solution unique name to upgrade.
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void. The cmdlet waits for the DeleteAndPromote system job and throws when it fails.

## Usage

```Powershell 
Start-XrmSolutionUpgrade [[-XrmClient] <ServiceClient>] [-SolutionUniqueName] <String> [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Import-XrmSolution -XrmClient $xrmClient -SolutionUniqueName "contoso_core" -SolutionFilePath "C:\Temp\contoso_core_managed.zip" -Upgrade $true;
Start-XrmSolutionUpgrade -XrmClient $xrmClient -SolutionUniqueName "contoso_core";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Start-XrmSolutionUpgrade.md


