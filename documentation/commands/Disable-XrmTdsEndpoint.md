# Command : `Disable-XrmTdsEndpoint` 

## Description

**Disable TDS endpoint.** : Configure orgdbsettings parameter to prevent SQL commands thru TDS Endpoint.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void. The EnableTDSEndpoint setting is set to false (see Set-XrmOrganizationDbSetting).

## Usage

```Powershell 
Disable-XrmTdsEndpoint [[-XrmClient] <ServiceClient>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Disable-XrmTdsEndpoint -XrmClient $xrmClient;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Disable-XrmTdsEndpoint.md


