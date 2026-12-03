# Command : `Add-XrmLanguagePack` 

## Description

**Activate given language.** : Provision a language in the target instance with ProvisionLanguageAsync, then wait for the end of the system job (several minutes, up to an hour depending on the installed solutions).
Raises an error when the job fails, or when it is not finished after TimeoutInMinutes: the job then keeps running on the platform, check with Get-XrmProvisionedLanguages before starting it again.
Get-XrmProvisionedLanguages may list the language only a minute after the end of the job. A language already provisioned is provisioned again, without error.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Language|Int32|2|true|0|Language name LCID (English = 1033, French = 1036, ...)
TimeoutInMinutes|Int32|3|false|60|Maximum wait for the system job. (Default: 60)
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
Microsoft.Xrm.Sdk.OrganizationResponse. Response of ProvisionLanguageAsync (AsyncOperationId), once the job has succeeded.

## Usage

```Powershell 
Add-XrmLanguagePack [[-XrmClient] <ServiceClient>] [-Language] <Int32> [[-TimeoutInMinutes] <Int32>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Add-XrmLanguagePack -XrmClient $xrmClient -Language 1036;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Add-XrmLanguagePack.md


