# Command : `Export-XrmConnectionToXrmToolBox` 

## Description

**Export instances collection to XML file with connection strings to XrmToolBox connection file.** : Populate XrmToolbox connections with available instance for given user.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmConnection|Object|1|false|$Global:XrmContext.CurrentConnection|Connection whose instances and credentials are exported. (Default: the current connection, $Global:XrmContext.CurrentConnection)
Name|String|2|true||XTB connection name.
OverrideConnectionStringFormat|String|3|false||Provide the ConnectionString template in order to access to instances with different credentials.
XtbConnectionPath|String|4|false|[System.IO.Path]::Combine((Get-XrmAppDataPathInternal), "MscrmTools", "XrmToolBox", "Connections")|XTB connections folder path. A relative path is read from the PowerShell location. (Default: MscrmTools\XrmToolBox\Connections in APPDATA)

## Outputs
System.Void. The connection file <Name>.xml is written in XtbConnectionPath and added to MscrmTools.ConnectionsList.xml when no connection file of this name is listed there yet.

## Usage

```Powershell 
Export-XrmConnectionToXrmToolBox [[-XrmConnection] <Object>] [-Name] <String> [[-OverrideConnectionStringFormat] <String>] [[-XtbConnectionPath] <String>] [<CommonParameters>]
``` 

## Examples

```Powershell 
Connect-XrmAdmin -UserName "user@contoso.fake" -Password $password;
Export-XrmConnectionToXrmToolBox -Name "Contoso"
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Export-XrmConnectionToXrmToolBox.md
https://github.com/AymericM78/PowerDataOps/blob/main/documentation/samples/XrmToolBox%20Connection%20Provisionning.md


