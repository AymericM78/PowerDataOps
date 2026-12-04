# Command : `Get-XrmTheme` 

## Description

**Retrieve theme record.** : Get theme by its name with expected columns.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Name|String|2|true||Theme name to retrieve.
Columns|String[]|3|false|*|Specify expected columns to retrieve. (Default : All columns)

## Outputs
PSCustomObject. The theme row (see Get-XrmRecord). Throws an error when no theme has this name.

## Usage

```Powershell 
Get-XrmTheme [[-XrmClient] <ServiceClient>] [-Name] <String> [[-Columns] <String[]>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$theme = Get-XrmTheme -XrmClient $xrmClient -Name "Contoso" -Columns "name", "navbarbackgroundcolor", "globallinkcolor";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmTheme.md


