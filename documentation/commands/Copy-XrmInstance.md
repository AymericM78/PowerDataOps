# Command : `Copy-XrmInstance` 

## Description

**Copy instance to another.** : Copy given source instance to target source instance, wait for the copy to end and return its result.
A refused request, a failed copy, or a copy not ended after TimeoutInMinutes raises an error (before 2.0.0.81 a failed copy was announced as ended).

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
SourceInstanceDomainName|String|1|true||Instance domain name (myinstance => myinstance.crm.dynamics1.com) that you want to copy
TargetInstanceDomainName|String|2|true||Instance domain name (myinstance => myinstance.crm.dynamics1.com) that you want to overwrite
CopyType|String|3|true||Copy type : MinimalCopy (schema only) / FullCopy (All)
TimeoutInMinutes|Int32|4|false|1440|Maximum time to wait for the copy to end. (Default: 1440, one day)
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
PSCustomObject. Result of the operation (see Watch-XrmOperation): OperationUrl, Type, State, Stages, Succeeded, Message. The progress is also written to the host and to the log.

## Usage

```Powershell 
Copy-XrmInstance [-SourceInstanceDomainName] <String> [-TargetInstanceDomainName] <String> [-CopyType] <String> [[-TimeoutInMinutes] <Int32>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Connect-XrmAdmin -TenantId $tenantId -ApplicationId $applicationId -ClientSecret $clientSecret;
$result = Copy-XrmInstance -SourceInstanceDomainName "contoso-prod" -TargetInstanceDomainName "contoso-uat" -CopyType MinimalCopy -TimeoutInMinutes 240;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Copy-XrmInstance.md


