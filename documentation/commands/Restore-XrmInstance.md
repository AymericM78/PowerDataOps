# Command : `Restore-XrmInstance` 

## Description

**Restore instance at given time.** : Restore a backup of given instance to itself or another instance.
Give either BackupLabel (a labelled backup, see Get-XrmBackup) or RestoreTimeUtc (a point in time); without them, use Copy-XrmInstance.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
SourceInstanceDomainName|String|1|true||Instance domain name (myinstance => myinstance.crm.dynamics1.com) that you want to restore
TargetInstanceDomainName|String|2|false||Instance domain name (myinstance => myinstance.crm.dynamics1.com) where you want to restore. (Default: the source instance)
TargetInstanceNewDisplayName|String|3|false||Display name given to the target instance after the restore. (Default: the current display name of the target instance)
TargetInstanceSecurityGroupId|Guid|4|false||AAD Security Group ID to define on target instance to restrict users access
RestoreTimeUtc|DateTime|5|false||Date time in UTC of restore point
BackupLabel|String|6|false||Name of the backup
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void. The progress of the restore is written to the host and to the log until the operation ends (see Watch-XrmOperation).

## Usage

```Powershell 
Restore-XrmInstance [-SourceInstanceDomainName] <String> [[-TargetInstanceDomainName] <String>] [[-TargetInstanceNewDisplayName] <String>] [[-TargetInstanceSecurityGroupId] <Guid>] [[-RestoreTimeUtc] <DateTime>] [[-BackupLabel] <String>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Connect-XrmAdmin -TenantId $tenantId -ApplicationId $applicationId -ClientSecret $clientSecret;
Restore-XrmInstance -SourceInstanceDomainName "contoso-prod" -TargetInstanceDomainName "contoso-uat" -BackupLabel "Before release 2.4";
``` 


```Powershell 
Restore-XrmInstance -SourceInstanceDomainName "contoso-prod" -TargetInstanceDomainName "contoso-uat" -RestoreTimeUtc ([DateTime]::UtcNow.AddHours(-2)) -TargetInstanceNewDisplayName "Contoso UAT (restored)";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Restore-XrmInstance.md


