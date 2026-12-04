# Command : `Get-XrmInstance` 

## Description

**Retrieve instance by name** : Get Microsoft Dataverse instance object by its domainname / urlhostname

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
Name|String|1|true||Instance domain name for instance url (myinstance => myinstance.crm.dynamics1.com)

## Outputs
PSCustomObject. Instance object (see New-XrmInstance), with the connection string built from the current connection. An error is raised when no instance has this domain name.

## Usage

```Powershell 
Get-XrmInstance [-Name] <String> [<CommonParameters>]
``` 

## Examples

```Powershell 
Connect-XrmAdmin -TenantId $tenantId -ApplicationId $applicationId -ClientSecret $clientSecret;
$instance = Get-XrmInstance -Name "contoso-dev";
$xrmClient = New-XrmClient -ConnectionString $instance.ConnectionString;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmInstance.md


