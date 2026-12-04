# Command : `Set-XrmSolutionVersion` 

## Description

**Set solution version.** : Update specified solution by its uniquename with given version number.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
SolutionUniqueName|String|2|true||Solution unique name to update.
Version|String|3|true||Version number to set.
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void. A warning is displayed when the solution is not found.

## Usage

```Powershell 
Set-XrmSolutionVersion [[-XrmClient] <ServiceClient>] [-SolutionUniqueName] <String> [-Version] <String> [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Set-XrmSolutionVersion -XrmClient $xrmClient -SolutionUniqueName "contoso_core" -Version "1.2.0.5";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Set-XrmSolutionVersion.md


