# Command : `Set-XrmOrganizationDbSetting` 

## Description

**Set Organization setting.** : Add or update orgdbsetting value.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Name|String|2|true||Setting name to define, with its exact case (e.g. AllowSaveAsDraftAppointment).
Value|String|3|true||Setting value to define.
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void. The orgdborgsettings column of the organization is updated.

## Usage

```Powershell 
Set-XrmOrganizationDbSetting [[-XrmClient] <ServiceClient>] [-Name] <String> [-Value] <String> [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Set-XrmOrganizationDbSetting -XrmClient $xrmClient -Name "AllowSaveAsDraftAppointment" -Value "true";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Set-XrmOrganizationDbSetting.md


