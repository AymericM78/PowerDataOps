# Command : `Get-XrmSolutionComponentName` 

## Description

**Get Solution Component name from Id.** : Retrieve component name from its number.
Classic component types come from a fixed table. By default the name is the one this command has always returned, with spaces for several types ("Option Set", "Plugin Assembly", "Email Template"). With -PlatformName it is the name the platform reads in RemoveActiveCustomizations and in the component layers: the schema name of the table, case included (OptionSet, PluginAssembly, Template). Test-XrmComponentCustomization, Remove-XrmActiveCustomizations and Get-XrmSolutionComponentType accept both. The types added by solution-aware tables (connection references, custom APIs, environment variables...) depend on the organization: when XrmClient is available they are read from solutioncomponentdefinition, and both forms are then the same.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
SolutionComponentType|Int32|1|true|0|Solution component type number.
XrmClient|ServiceClient|2|false|$Global:XrmClient|Xrm connector initialized to target instance, used for the types that are not in the fixed table. Use latest one by default. (Dataverse ServiceClient)
Cache|Hashtable|3|false||Hashtable owned by the caller, used to store and reuse the names read from the organization. (Default: no cache)
PlatformName|SwitchParameter|named|false|False|Return the name the platform reads (schema name of the table: "OptionSet") instead of the name returned by default ("Option Set"). (Default: false)

## Outputs
System.String. Component type name.

## Usage

```Powershell 
Get-XrmSolutionComponentName [-SolutionComponentType] <Int32> [[-XrmClient] <ServiceClient>] [[-Cache] <Hashtable>] [-PlatformName] [<CommonParameters>]
``` 

## Examples

```Powershell 
$name = Get-XrmSolutionComponentName -SolutionComponentType 26;   # SavedQuery
``` 


```Powershell 
$name = Get-XrmSolutionComponentName -SolutionComponentType 9 -PlatformName;   # OptionSet ("Option Set" without -PlatformName)
``` 


```Powershell 
$name = Get-XrmSolutionComponentName -SolutionComponentType $component.componenttype_Value.Value -XrmClient $xrmClient;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmSolutionComponentName.md
https://docs.microsoft.com/en-us/dynamics365/customer-engagement/web-api/solutioncomponent?view=dynamics-ce-odata-9


