# Command : `Set-XrmOrganizationFeature` 

## Description

**Set Organization Feature.** : Define specific feature for default organization (see : Get-XrmOrganization)
The featureset column is written again with the current features and the given one, added or replaced. Nothing is updated when the feature already has this value.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Name|String|2|true||Feature name to set.
Value|String|3|true||Feature value to set.
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void. The organization is updated.

## Usage

```Powershell 
Set-XrmOrganizationFeature [[-XrmClient] <ServiceClient>] [-Name] <String> [-Value] <String> [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Set-XrmOrganizationFeature -XrmClient $xrmClient -Name $featureName -Value "true";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Set-XrmOrganizationFeature.md


