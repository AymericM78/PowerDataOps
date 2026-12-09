# Command : `Assert-XrmTdsEndpointEnabled` 

## Description

**Check if TDS endpoint is enabled.** : Assert orgdbsettings EnableTDSEndpoint parameter is true to allow SQL commands thru TDS Endpoint.
A setting that is not set at all does not raise an error: the platform default applies ("Enable TDS endpoint" in the Power Platform admin center feature settings), and a disabled endpoint then fails at the SQL connection with the platform's message. Only an explicit value other than true raises the error.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)

## Outputs
System.Void. Throws an error when the TDS endpoint is disabled.

## Usage

```Powershell 
Assert-XrmTdsEndpointEnabled [[-XrmClient] <ServiceClient>] [<CommonParameters>]
``` 

## Examples

```Powershell 
try {
    Assert-XrmTdsEndpointEnabled -XrmClient $xrmClient;
}
catch {
    Enable-XrmTdsEndpoint -XrmClient $xrmClient;
}
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Assert-XrmTdsEndpointEnabled.md


