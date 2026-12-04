# Command : `Split-XrmRecords` 

## Description

**Disassociate records in Dataverse.** : Remove a link between 1 row (Entity record) and multiple rows in Microsoft Dataverse.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
RecordReference|EntityReference|2|true||Reference of the row to unlink the others from. (EntityReference)
RecordReferences|EntityReference[]|3|true||Rows / Records references to split to Record. (EntityReference array)
RelationShipName|String|4|true||RelationShip Logical name involve between these records.
RelationShipRole|EntityRole|5|false|Referencing|Role of RecordReference when the relationship links a table to itself: Referencing or Referenced. (Default: Referencing)
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void.

## Usage

```Powershell 
Split-XrmRecords [[-XrmClient] <ServiceClient>] [-RecordReference] <EntityReference> [-RecordReferences] <EntityReference[]> [-RelationShipName] <String> [[-RelationShipRole] {Referencing | Referenced}] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
$account = Get-XrmRecord -LogicalName "account" -Id $accountId;
$contactRefs = @(New-XrmEntityReference -LogicalName "contact" -Id $contactId);
Split-XrmRecords -RecordReference $account.Reference -RecordReferences $contactRefs -RelationShipName "contact_customer_accounts";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Split-XrmRecords.md


