# Command : `Clear-XrmActiveCustomizations` 

## Description

**Clear active customizations for given solution components.** : Performs a cleaning on Active Layer to remove unmanaged customizations for given component types.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
SolutionUniqueName|String|2|true||Solution unique name where to get components to clean.
ComponentTypes|Int32[]|3|false|@(26, 59, 60, 61, 62, 300)|Solution components types number to clean. (Default = 26, 59, 60, 61, 62, 300 = SavedQuery, SavedQueryVisualization, SystemForm, WebResource, SiteMap, Canvas App)
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void. A component that cannot be cleaned is reported as a warning; the others are still processed.

## Usage

```Powershell 
Clear-XrmActiveCustomizations [[-XrmClient] <ServiceClient>] [-SolutionUniqueName] <String> [[-ComponentTypes] <Int32[]>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Clear-XrmActiveCustomizations -XrmClient $xrmClient -SolutionUniqueName "contoso_core" -ComponentTypes 26, 60;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Clear-XrmActiveCustomizations.md


