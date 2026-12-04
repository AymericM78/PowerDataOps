# Command : `Set-XrmOrganizationClientFeature` 

## Description

**Set Organization Client Feature.** : Define specific client feature for default organization (see : Get-XrmOrganization)
The clientfeatureset column is written again with the current client features and the given one, added or replaced.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Name|String|2|true||Client feature name to set.
Value|String|3|true||Client feature value to set.
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void. The organization is updated.

## Usage

```Powershell 
Set-XrmOrganizationClientFeature [[-XrmClient] <ServiceClient>] [-Name] <String> [-Value] <String> [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Set-XrmOrganizationClientFeature -XrmClient $xrmClient -Name $clientFeatureName -Value "true";
$value = (Get-XrmOrganizationClientFeatures -XrmClient $xrmClient -Name $clientFeatureName)[$clientFeatureName];
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Set-XrmOrganizationClientFeature.md


