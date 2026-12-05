# Command : `Connect-XrmAdmin` 

## Description

**Use Add-PowerAppsAccount cmdlet signs in the user or application account and saves the sign in information to cache.** : Use this command to embed Power Apps Admin cmdlets
The module Microsoft.PowerApps.Administration.PowerShell is loaded here, on first use, not when PowerDataOps is imported. It is not installed automatically: install it with Install-Module -Name Microsoft.PowerApps.Administration.PowerShell -Scope CurrentUser.
Without parameter, the credentials of the current connection are used (user name and password, client secret or certificate); a connection without credentials (interactive, access token) gives an interactive sign-in, refused with an error when the session cannot show one.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
UserName|String|1|false||User login
Password|String|2|false||User password
TenantId|String|3|false||AAD tenant ID (use with ApplicationId / ClientSecret or CertificateThumbprint)
ApplicationId|String|4|false||AAD Application ID
ClientSecret|String|5|false||AAD Application secret
CertificateThumbprint|String|6|false||AAD Application Certificate Thumbprint
IsEncrypted|Boolean|7|false|False|Specify if password or secret are encrypted with the XrmToolBox scheme (the one of its connection file). This scheme uses fixed, public keys:<br/>it hides the value from a reader, it does not protect it. Keep secrets in a vault or a secret variable (B32).

## Outputs
System.Void. The connection state is kept in $Global:XrmContext (IsAdminConnected), which the admin commands check.

## Usage

```Powershell 
Connect-XrmAdmin [[-UserName] <String>] [[-Password] <String>] [[-TenantId] <String>] [[-ApplicationId] <String>] [[-ClientSecret] <String>] [[-CertificateThumbprint] <String>] [[-IsEncrypted] <Boolean>] [<CommonParameters>]
``` 

## Examples

```Powershell 
Connect-XrmAdmin -TenantId $tenantId -ApplicationId $applicationId -ClientSecret $clientSecret;
$instances = Get-XrmInstances;
``` 


```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
Connect-XrmAdmin;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Connect-XrmAdmin.md


