# Command : `Out-XrmConnectionString` 

## Description

**Build Connection String from instance object.** : Output connection string from given Microsoft Dataverse instance object.
The URL comes from the instance. The credentials come from the connection of the instance (ParentConnection) when it has an authentication type, otherwise from the current connection ($Global:XrmContext.CurrentConnection):
- Office365 or OAuth: OAuth connection string (sample application id and redirect URI, LoginPrompt=Auto), with the user name and password when the connection has them;
- AD or Ifd: same authentication type, with the user name and password;
- ClientSecret: application id (ClientId) and client secret;
- Certificate: application id (ClientId) and certificate thumbprint;
- no authentication type: URL only.
The password and the client secret are encrypted for XrmToolBox when $Global:XrmContext.IsEncrypted is set. A value that needs it is quoted.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmInstance|Object|1|true||Microsoft Dataverse instance object (see New-XrmInstance, Get-XrmInstance, Get-XrmConnection).

## Outputs
System.String. The connection string, with SkipDiscovery=true and a final ';'.

## Usage

```Powershell 
Out-XrmConnectionString [-XrmInstance] <Object> [<CommonParameters>]
``` 

## Examples

```Powershell 
Connect-XrmAdmin -TenantId $tenantId -ApplicationId $applicationId -ClientSecret $clientSecret;
$instance = Get-XrmInstance -Name "contoso-dev";
$connectionString = $instance | Out-XrmConnectionString;
$xrmClient = New-XrmClient -ConnectionString $connectionString;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Out-XrmConnectionString.md


