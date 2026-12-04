# Command : `Get-XrmThemes` 

## Description

**Retrieve theme records.** : Get themes with expected columns.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Columns|String[]|2|false|*|Specify expected columns to retrieve. (Default : All columns)

## Outputs
PSCustomObject. One row per theme (see Get-XrmMultipleRecords).

## Usage

```Powershell 
Get-XrmThemes [[-XrmClient] <ServiceClient>] [[-Columns] <String[]>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$themes = Get-XrmThemes -XrmClient $xrmClient;
$themes | Select-Object -Property name, isdefaulttheme;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmThemes.md


