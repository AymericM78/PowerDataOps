# Command : `Get-XrmAuditPartitions` 

## Description

**Retrieve audit partitions** : Get record audit logs with date range and size.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)

## Outputs
PSCustomObject[]. One object per audit partition: PartitionNumber, StartDate, EndDate, Size.

## Usage

```Powershell 
Get-XrmAuditPartitions [[-XrmClient] <ServiceClient>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
$partitions = $xrmClient | Get-XrmAuditPartitions;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmAuditPartitions.md


