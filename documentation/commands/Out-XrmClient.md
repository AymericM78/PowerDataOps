# Command : `Out-XrmClient` 

## Description

**Initialize ServiceClient instance from instance object.** : Create a new connection to Microsoft Dataverse from instance object.
The connection is opened with New-XrmClient from the ConnectionString of the instance, so it also becomes the current connection ($Global:XrmClient).

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmInstance|Object|1|true||Microsoft Dataverse instance object, as returned by Get-XrmInstance or Get-XrmInstances.

## Outputs
Microsoft.PowerPlatform.Dataverse.Client.ServiceClient. Microsoft Dataverse connector.

## Usage

```Powershell 
Out-XrmClient [-XrmInstance] <Object> [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = Connect-XrmClient -Url "https://contoso.crm.dynamics.com" -ClientId $appId -ClientSecret $clientSecret;
Connect-XrmAdmin;
$devClient = Get-XrmInstance -Name "contosodev" | Out-XrmClient;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Out-XrmClient.md


