# Command : `Out-XrmConnectionStringParameter` 

## Description

**Extract parameter value from connectionstring.** : Output connection string parameter value.
The connection string is read as the Dataverse SDK reads it: names without case or spaces, their aliases (AppId or ApplicationId for ClientId, ServiceUri for Url, CertificateThumbprint for Thumbprint...) and quoted values.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
ConnectionString|String|1|true||Connection string.
ParameterName|String|2|true||Parameter name (e.g. Url, AuthType, ClientId).
RaiseErrorIfMising|SwitchParameter|named|false|False|If parameter is not found, throw an exception. (Default: $null is returned)

## Outputs
System.String. The parameter value, or $null when the connection string does not have the parameter.

## Usage

```Powershell 
Out-XrmConnectionStringParameter [-ConnectionString] <String> [-ParameterName] <String> [-RaiseErrorIfMising] [<CommonParameters>]
``` 

## Examples

```Powershell 
$url = $connectionString | Out-XrmConnectionStringParameter -ParameterName "Url";
$clientId = Out-XrmConnectionStringParameter -ConnectionString $connectionString -ParameterName "ClientId" -RaiseErrorIfMising;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Out-XrmConnectionStringParameter.md


