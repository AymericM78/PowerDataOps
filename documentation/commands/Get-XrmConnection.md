# Command : `Get-XrmConnection` 

## Description

**Get connections from XrmToolBox.** : Browse and retrieve information from XrmToolBox saved connections.
With Name, the connection file is read and becomes the current connection ($Global:XrmContext.CurrentConnection); with InstanceName too, the instance becomes the current instance ($Global:XrmContext.CurrentInstance).

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
ListAvailable|SwitchParameter|named|false|False|Specify if you want to see all connections or all instances.<br/>Without Name: list the saved connections. With Name: output the instances of the connection before the connection.
XtbConnectionPath|String|1|false|[System.IO.Path]::Combine((Get-XrmAppDataPathInternal), "MscrmTools", "XrmToolBox", "Connections")|XTB connections folder path. A relative path is read from the PowerShell location. (Default: MscrmTools\XrmToolBox\Connections in APPDATA)

## Outputs
PSCustomObject. With Name: the connection (Name, FilePath, Instances...), preceded by its instances with ListAvailable. With Name and InstanceName: the instance (Name, Url, UniqueName, ConnectionString...). With ListAvailable only: one object per saved connection, with its Name.

## Usage

```Powershell 
Get-XrmConnection [-ListAvailable] [[-XtbConnectionPath] <String>] [<CommonParameters>]
``` 

## Examples

```Powershell 
Get-XrmConnection -ListAvailable;
``` 


```Powershell 
$instance = Get-XrmConnection -Name "Contoso" -InstanceName "Contoso - Dev";
$instance.Url;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmConnection.md


