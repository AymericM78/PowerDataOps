# Command : `Get-XrmBackup` 

## Description

**Retrieve backup infos** : Retrieve a backup from given instance

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
InstanceDomainName|String|1|true||Instance domain name (myinstance => myinstance.crm.dynamics1.com)
BackupLabel|String|2|false||Name of the backup

## Outputs
PSCustomObject[]. Backups of the instance, as returned by the Power Platform API (label, notes, backupPointDateTime...): only those with the given label when BackupLabel is set.

## Usage

```Powershell 
Get-XrmBackup [-InstanceDomainName] <String> [[-BackupLabel] <String>] [<CommonParameters>]
``` 

## Examples

```Powershell 
Connect-XrmAdmin -TenantId $tenantId -ApplicationId $applicationId -ClientSecret $clientSecret;
$backups = Get-XrmBackup -InstanceDomainName "contoso-prod";
$backup = Get-XrmBackup -InstanceDomainName "contoso-prod" -BackupLabel "Before release 2.4";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmBackup.md


