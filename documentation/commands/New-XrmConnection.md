# Command : `New-XrmConnection` 

## Description

**Initialize new object that represent a Dataverse Connection.** : Build a connection object without calling Dataverse: Name, Url, AuthType, Credentials, UserName, Password, TenantId, Region, ApplicationId, ClientSecret, CertificateThumbprint, Instances and DevOpsSettings (see New-XrmDevOpsSettings), all empty.
With ConnectionString, Url, AuthType, UserName, Password, ApplicationId (ClientId), ClientSecret and CertificateThumbprint (Thumbprint) are read from it.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
ConnectionString|String|1|false||Dataverse connection string to read the connection settings from. (Default: none, the settings stay empty)

## Outputs
PSCustomObject. The connection object.

## Usage

```Powershell 
New-XrmConnection [[-ConnectionString] <String>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$connection = New-XrmConnection -ConnectionString "AuthType=ClientSecret;Url=https://contoso.crm.dynamics.com;ClientId=$clientId;ClientSecret=$clientSecret";
$connection.Url;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/New-XrmConnection.md


