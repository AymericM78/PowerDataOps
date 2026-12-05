# Command : `New-XrmContext` 

## Description

**Initialize new object that represent a Xrm Context.** : Core module cmdlet that create new object to store context information.
The connection details (URL, organization, online or on-premises, user id read with a WhoAmI request) are only filled when XrmClient is passed explicitly.
New-XrmClient stores its result in $Global:XrmContext.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector whose connection fills the context (Dataverse ServiceClient). Only when passed: $Global:XrmClient is not read by default (B35), so the context is empty without it.
ConnectionString|String|2|false||Connection string whose parameters (Url, AuthType, UserName, ClientId...) fill the CurrentConnection property (see New-XrmConnection).

## Outputs
PSCustomObject. Context with UserId, IsOnPremise, IsOnline, IsAdminConnected, IsUserConnected, IsDevOps, CurrentConnection, CurrentInstance, CurrentUrl and IsEncrypted.

## Usage

```Powershell 
New-XrmContext [[-XrmClient] <ServiceClient>] [[-ConnectionString] <String>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
$context = New-XrmContext -XrmClient $xrmClient -ConnectionString $connectionString;
$isOnline = $context.IsOnline;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/New-XrmContext.md


