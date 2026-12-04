# Command : `Get-XrmSolutionVersion` 

## Description

**Get solution version.** : Get version number from given solution.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
SolutionUniqueName|String|2|true||Solution unique name to retrieve.

## Outputs
String. Version number of the solution (e.g. 1.0.0.12), $null when the solution is not found.

## Usage

```Powershell 
Get-XrmSolutionVersion [[-XrmClient] <ServiceClient>] [-SolutionUniqueName] <String> [<CommonParameters>]
``` 

## Examples

```Powershell 
$version = Get-XrmSolutionVersion -XrmClient $xrmClient -SolutionUniqueName "contoso_core";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmSolutionVersion.md


