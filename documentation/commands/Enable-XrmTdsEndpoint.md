# Command : `Enable-XrmTdsEndpoint` 

## Description

**Enable TDS endpoint.** : Configure orgdbsettings parameter to allow SQL commands thru TDS Endpoint.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void. The EnableTDSEndpoint setting is set to true (see Set-XrmOrganizationDbSetting).

## Usage

```Powershell 
Enable-XrmTdsEndpoint [[-XrmClient] <ServiceClient>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Enable-XrmTdsEndpoint -XrmClient $xrmClient;
$accounts = Invoke-XrmSqlCommand -XrmClient $xrmClient -Command "SELECT TOP 10 name FROM account";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Enable-XrmTdsEndpoint.md


