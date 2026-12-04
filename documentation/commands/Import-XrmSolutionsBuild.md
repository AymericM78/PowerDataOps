# Command : `Import-XrmSolutionsBuild` 

## Description

**Run build action to import solutions** : This cmdlet is designed to be fully intergrated in Az DevOps pipeline.
This cmdlet import given solutions from artifacts.
The file of each solution is searched in ArtifactsPath and its subfolders, by exact name, in this order: <name>_managed.zip, <name>.zip, then the versioned names written by Export-XrmSolution -AddVersionToFileName (<name>_1_0_0_0_managed.zip, <name>_1_0_0_0.zip; highest version first).
A solution is upgraded (StageAndUpgrade: the components removed from the new version are deleted) when Upgrade is true, when it is listed in SolutionsImportUpgrade, or when its unique name contains "plugin".

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
ConnectionString|String|1|false|$env:CONNECTIONSTRING|Target instance connection string, use variable 'ConnectionString' from associated variable group.
ArtifactsPath|String|2|false|[System.IO.Path]::Combine("$($Env:SYSTEM_DEFAULTWORKINGDIRECTORY)", "Solutions", "drop")|Folder path where solutions will be imported. (Default: Agent default working directory)
SolutionsImportOrder|String|3|false|$($env:SOLUTIONS_IMPORTORDER)|Solution uniquenames that will be imported in given order, use variable 'Solutions.ImportOrder' from associated variable group.
SolutionsImportIgnore|String|4|false|$($env:SOLUTIONS_IMPORTIGNORE)|Solution uniquenames, separated by commas, that are not imported, use variable 'Solutions.ImportIgnore' from associated variable group.
SolutionsImportUpgrade|String|5|false|$($env:SOLUTIONS_IMPORTUPGRADE)|Solution uniquenames, separated by commas, that are imported as an upgrade, use variable 'Solutions.ImportUpgrade' from associated variable group.
Upgrade|Boolean|8|false|False|Import every solution as an upgrade. (Default: false = only the solutions of SolutionsImportUpgrade and the ones whose name contains "plugin")
XrmClient|ServiceClient|named|false||Xrm connector initialized to target instance, used instead of ConnectionString. (Default: a connection opened with ConnectionString)
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void. Progress is written to the host and to the log.

## Usage

```Powershell 
Import-XrmSolutionsBuild [[-ConnectionString] <String>] [[-ArtifactsPath] <String>] [[-SolutionsImportOrder] <String>] [[-SolutionsImportIgnore] <String>] [[-SolutionsImportUpgrade] <String>] [[-Upgrade] <Boolean>] [-XrmClient <ServiceClient>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Import-XrmSolutionsBuild -ConnectionString $connectionString -ArtifactsPath "C:\drop" -SolutionsImportOrder "contoso_core,contoso_sales" -SolutionsImportUpgrade "contoso_core";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Import-XrmSolutionsBuild.md


