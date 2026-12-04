# Command : `Get-XrmAuditHistory` 

## Description

**Retrieve audit for given record.** : Get record audit history for given fields changes

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
RecordReference|EntityReference|2|true||Lookup to target record. (EntityReference)
AttributeFilter|String[]|3|false||Attributes logical names to filter.

## Outputs
PSCustomObject[]. One object per changed column and audit record, latest first: Object, Id, ObjectId, Key, AttributeName, CreatedOn, CreatedOn_Value, User, Operation, Action, OldValue, NewValue (formatted value when there is one).

## Usage

```Powershell 
Get-XrmAuditHistory [[-XrmClient] <ServiceClient>] [-RecordReference] <EntityReference> [[-AttributeFilter] <String[]>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
$accountReference = New-XrmEntityReference -LogicalName "account" -Id $accountId;
$changes = Get-XrmAuditHistory -XrmClient $xrmClient -RecordReference $accountReference -AttributeFilter "name", "telephone1";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmAuditHistory.md


