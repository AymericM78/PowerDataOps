# Command : `Restore-XrmInstance` 

## Description

**Restore instance at given time.** : Restore a backup of given instance to itself or another instance.
Give either BackupLabel (a labelled backup, see Get-XrmBackup) or RestoreTimeUtc (a point in time); without them, use Copy-XrmInstance.
Wait for the restore to end and return its result. A refused request, a failed restore, or a restore not ended after TimeoutInMinutes raises an error
(before 2.0.0.81 an accepted restore raised an empty error, and a failed one was announced as ended).

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
SourceInstanceDomainName|String|1|true||Instance domain name (myinstance => myinstance.crm.dynamics1.com) that you want to restore
TargetInstanceDomainName|String|2|false||Instance domain name (myinstance => myinstance.crm.dynamics1.com) where you want to restore. (Default: the source instance)
TargetInstanceNewDisplayName|String|3|false||Display name given to the target instance after the restore. (Default: the current display name of the target instance)
TargetInstanceSecurityGroupId|Guid|4|false||AAD Security Group ID to define on target instance to restrict users access
RestoreTimeUtc|DateTime|5|false||Date time in UTC of restore point
BackupLabel|String|6|false||Name of the backup
TimeoutInMinutes|Int32|7|false|1440|Maximum time to wait for the restore to end. (Default: 1440, one day)
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
PSCustomObject. Result of the operation (see Watch-XrmOperation): OperationUrl, Type, State, Stages, Succeeded, Message. The progress is also written to the host and to the log.

## Usage

```Powershell 
Restore-XrmInstance [-SourceInstanceDomainName] <String> [[-TargetInstanceDomainName] <String>] [[-TargetInstanceNewDisplayName] <String>] [[-TargetInstanceSecurityGroupId] <Guid>] [[-RestoreTimeUtc] <DateTime>] [[-BackupLabel] <String>] [[-TimeoutInMinutes] <Int32>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Connect-XrmAdmin -TenantId $tenantId -ApplicationId $applicationId -ClientSecret $clientSecret;
$result = Restore-XrmInstance -SourceInstanceDomainName "contoso-prod" -TargetInstanceDomainName "contoso-uat" -BackupLabel "Before release 2.4";
``` 


```Powershell 
Restore-XrmInstance -SourceInstanceDomainName "contoso-prod" -TargetInstanceDomainName "contoso-uat" -RestoreTimeUtc ([DateTime]::UtcNow.AddHours(-2)) -TargetInstanceNewDisplayName "Contoso UAT (restored)";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Restore-XrmInstance.md


