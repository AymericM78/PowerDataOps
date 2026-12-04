# Command : `Get-XrmCommands` 

## Description

**Retrieve command records from Microsoft Dataverse.** : Get appaction records (command bar buttons) optionally filtered by table.
Commands have no draft: every command is returned, published or not.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
EntityLogicalName|String|2|false||Table / Entity logical name to filter commands by context (contextvalue). Optional.
Columns|String[]|3|false|@("*")|Specify expected columns to retrieve. (Default : all columns)

## Outputs
PSCustomObject[]. Array of appaction records (XrmObject).

## Usage

```Powershell 
Get-XrmCommands [[-XrmClient] <ServiceClient>] [[-EntityLogicalName] <String>] [[-Columns] <String[]>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$commands = Get-XrmCommands;
$accountCommands = Get-XrmCommands -EntityLogicalName "account";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmCommands.md


