# Command : `Get-XrmAuditHistory` 

## Description

**Retrieve audit for given record.** : Get record audit history for given fields changes.
Every page of the history is read (RetrieveRecordChangeHistory returns it page by page). Only the column changes are returned: the audit records without old or new values (associate, share...) are left out.
Audit records are written asynchronously: a change made a few seconds ago may not be listed yet.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
RecordReference|EntityReference|2|true||Lookup to target record. (EntityReference)
AttributeFilter|String[]|3|false||Attributes logical names to filter, case ignored.
PageSize|Int32|4|false|5000|Number of audit records read per request. (Default: 5000)

## Outputs
PSCustomObject[]. One object per changed column and audit record, latest first: Object, Id, ObjectId, Key, AttributeName, CreatedOn, CreatedOn_Value, User, Operation, Action, OldValue, NewValue (formatted value when there is one).

## Usage

```Powershell 
Get-XrmAuditHistory [[-XrmClient] <ServiceClient>] [-RecordReference] <EntityReference> [[-AttributeFilter] <String[]>] [[-PageSize] <Int32>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
$accountReference = New-XrmEntityReference -LogicalName "account" -Id $accountId;
$changes = Get-XrmAuditHistory -XrmClient $xrmClient -RecordReference $accountReference -AttributeFilter "name", "telephone1";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmAuditHistory.md
https://learn.microsoft.com/en-us/power-apps/developer/data-platform/auditing/retrieve-audit-data


