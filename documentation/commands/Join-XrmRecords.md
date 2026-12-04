# Command : `Join-XrmRecords` 

## Description

**Associate records in Dataverse.** : Add a link between 1 row (Entity record) and multiple rows in Microsoft Dataverse.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
RecordReference|EntityReference|2|true||Reference of the row to link the others to. (EntityReference)
RecordReferences|EntityReference[]|3|true||Rows / Records references to link to Record. (EntityReference array)
RelationShipName|String|4|true||RelationShip Logical name involve between these records.
RelationShipRole|EntityRole|5|false|Referencing|Role of RecordReference when the relationship links a table to itself: Referencing or Referenced. (Default: Referencing)
IgnoreExistings|Boolean|6|false|True|Prevent exceptions if record associations already exist (error => Cannot insert duplicate key). When several references are given and one link already exists, the platform refuses the whole request: the references are then associated one by one, the existing links skipped. (Default: true)
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void.

## Usage

```Powershell 
Join-XrmRecords [[-XrmClient] <ServiceClient>] [-RecordReference] <EntityReference> [-RecordReferences] <EntityReference[]> [-RelationShipName] <String> [[-RelationShipRole] {Referencing | Referenced}] [[-IgnoreExistings] <Boolean>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
$account = Get-XrmRecord -LogicalName "account" -Id $accountId;
$contactRefs = @(New-XrmEntityReference -LogicalName "contact" -Id $contactId);
Join-XrmRecords -RecordReference $account.Reference -RecordReferences $contactRefs -RelationShipName "contact_customer_accounts";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Join-XrmRecords.md


