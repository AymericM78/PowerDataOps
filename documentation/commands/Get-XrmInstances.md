# Command : `Get-XrmInstances` 

## Description

**Retrieve instances collection.** : Get Microsoft Dataverse instance object collection according to current user rights.
Requires Connect-XrmAdmin: the environments are read through the Power Apps admin connection.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------

## Outputs
PSCustomObject[]. Instance objects (see New-XrmInstance) sorted by display name, each with the connection string built from the current connection.

## Usage

```Powershell 
Get-XrmInstances [<CommonParameters>]
``` 

## Examples

```Powershell 
Connect-XrmAdmin -TenantId $tenantId -ApplicationId $applicationId -ClientSecret $clientSecret;
$instances = Get-XrmInstances;
$sandboxes = $instances | Where-Object -Property "Sku" -EQ -Value "Sandbox";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmInstances.md


