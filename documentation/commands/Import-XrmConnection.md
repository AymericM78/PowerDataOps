# Command : `Import-XrmConnection` 

## Description

**Import XrmToolBox connection from file.** : Populate XrmToolbox connection object from XML file.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
FilePath|String|1|true||XTB connections file path (.xml). A relative path is read from the PowerShell location.

## Outputs
PSCustomObject. The connection (see New-XrmConnection) with its Name, FilePath and Instances (Name, Url, UniqueName, ConnectionString, ParentConnection).

## Usage

```Powershell 
Import-XrmConnection [-FilePath] <String> [<CommonParameters>]
``` 

## Examples

```Powershell 
$connection = Import-XrmConnection -FilePath "C:\Temp\XrmToolBox\Connections\Contoso.xml";
$connection.Instances | Select-Object -Property Name, Url;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Import-XrmConnection.md


