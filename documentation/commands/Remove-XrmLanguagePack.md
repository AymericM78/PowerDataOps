# Command : `Remove-XrmLanguagePack` 

## Description

**Desactivate given language** : Deprovision a language from the target instance. DeprovisionLanguage is synchronous (the platform has no asynchronous message): the request waits up to TimeoutInMinutes for its response.
The language is disabled: it leaves Get-XrmProvisionedLanguages and the platform keeps it in its list of deprovisioned languages (RetrieveDeprovisionedLanguages).

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Language|Int32|2|true|0|Language name LCID (English = 1033, French = 1036, ...)
TimeoutInMinutes|Int32|3|false|30|Maximum wait for the response. (Default: 30)
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
Microsoft.Xrm.Sdk.OrganizationResponse. Response of DeprovisionLanguage.

## Usage

```Powershell 
Remove-XrmLanguagePack [[-XrmClient] <ServiceClient>] [-Language] <Int32> [[-TimeoutInMinutes] <Int32>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Remove-XrmLanguagePack -XrmClient $xrmClient -Language 1036;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Remove-XrmLanguagePack.md


