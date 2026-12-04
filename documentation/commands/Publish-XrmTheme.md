# Command : `Publish-XrmTheme` 

## Description

**Publish theme.** : Apply theme to target instance
The PublishTheme message makes the theme the default theme of the instance.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Name|String|2|true||Theme name to publish.
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
Microsoft.Xrm.Sdk.OrganizationResponse. The PublishTheme response.

## Usage

```Powershell 
Publish-XrmTheme [[-XrmClient] <ServiceClient>] [-Name] <String> [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Publish-XrmTheme -XrmClient $xrmClient -Name "Contoso";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Publish-XrmTheme.md


