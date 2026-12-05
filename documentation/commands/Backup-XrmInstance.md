# Command : `Backup-XrmInstance` 

## Description

**Backup instance** : Add a backup for given instance. A refused request raises an error (before 2.0.0.81 the error details were returned).

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
InstanceDomainName|String|1|true||Instance domain name (myinstance => myinstance.crm.dynamics1.com)
BackupLabel|String|2|true||Name of the backup
BackupDescription|String|3|false||Backup description
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
PSCustomObject. The new backup, as returned by Backup-PowerAppEnvironment.

## Usage

```Powershell 
Backup-XrmInstance [-InstanceDomainName] <String> [-BackupLabel] <String> [[-BackupDescription] <String>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Connect-XrmAdmin -TenantId $tenantId -ApplicationId $applicationId -ClientSecret $clientSecret;
$backup = Backup-XrmInstance -InstanceDomainName "contoso-prod" -BackupLabel "Before release 2.4" -BackupDescription "Taken by the release pipeline";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Backup-XrmInstance.md


