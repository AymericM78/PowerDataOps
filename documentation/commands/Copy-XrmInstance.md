# Command : `Copy-XrmInstance` 

## Description

**Copy instance to another.** : Copy given source instance to target source instance.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
SourceInstanceDomainName|String|1|true||Instance domain name (myinstance => myinstance.crm.dynamics1.com) that you want to copy
TargetInstanceDomainName|String|2|true||Instance domain name (myinstance => myinstance.crm.dynamics1.com) that you want to overwrite
CopyType|String|3|true||Copy type : MinimalCopy (schema only) / FullCopy (All)
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void. The progress of the copy is written to the host and to the log until the operation ends (see Watch-XrmOperation).

## Usage

```Powershell 
Copy-XrmInstance [-SourceInstanceDomainName] <String> [-TargetInstanceDomainName] <String> [-CopyType] <String> [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Connect-XrmAdmin -TenantId $tenantId -ApplicationId $applicationId -ClientSecret $clientSecret;
Copy-XrmInstance -SourceInstanceDomainName "contoso-prod" -TargetInstanceDomainName "contoso-uat" -CopyType MinimalCopy;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Copy-XrmInstance.md


