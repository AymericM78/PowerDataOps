# Command : `Get-XrmOrganizationDbSetting` 

## Description

**Get Organization setting.** : Retrieve organization setting (orgdbsetting) from target instance.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Name|String|2|false||Setting name to retrieve (e.g. EnableTDSEndpoint). (Default: all settings)

## Outputs
System.String. With Name: the setting value as stored (e.g. "true"), $null when the setting is not defined. Without Name: System.Xml.XmlElement, the OrgSettings node, with one property per defined setting.

## Usage

```Powershell 
Get-XrmOrganizationDbSetting [[-XrmClient] <ServiceClient>] [[-Name] <String>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$isTdsEndpointEnabled = (Get-XrmOrganizationDbSetting -XrmClient $xrmClient -Name "EnableTDSEndpoint") -eq "true";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmOrganizationDbSetting.md


