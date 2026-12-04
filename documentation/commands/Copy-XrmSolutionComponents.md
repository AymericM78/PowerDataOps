# Command : `Copy-XrmSolutionComponents` 

## Description

**Copy Solution Components.** : Add all components from source solution to target one.
A table keeps its behavior: with all its subcomponents (rootcomponentbehavior 0) or without them (1 and 2: added without subcomponents). Root components are added before their subcomponents.
A component that fails is reported and does not stop the others; one error then lists the failed components (TargetObject: ComponentId, ComponentType, Message per component).

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
SourceSolutionUniqueName|String|2|true||Solution unique name where to get components.
TargetSolutionUniqueName|String|3|true||Unmanaged solution unique name where to add components.
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void.

## Usage

```Powershell 
Copy-XrmSolutionComponents [[-XrmClient] <ServiceClient>] [-SourceSolutionUniqueName] <String> [-TargetSolutionUniqueName] <String> [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Copy-XrmSolutionComponents -XrmClient $xrmClient -SourceSolutionUniqueName "contoso_core" -TargetSolutionUniqueName "contoso_hotfix";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Copy-XrmSolutionComponents.md


