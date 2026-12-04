# Command : `Sync-XrmRecords` 

## Description

**Synchronize records between two Dataverse instances.** : Reads records from a source instance, transforms attributes according to sync options,
then upserts records in a target instance. Supports optional two-pass dependency sync.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
SourceXrmClient|ServiceClient|1|true||Source Dataverse connector.
TargetXrmClient|ServiceClient|2|true||Target Dataverse connector.
LogicalNames|String[]|3|true||Entity logical names to synchronize.
Columns|String[]|4|false|@("*")|Columns to retrieve from source entities. Default: *
ExcludedAttributes|String[]|5|false|@(
            "createdon",
            "modifiedon",
            "createdby",
            "modifiedby",
            "createdonbehalfby",
            "modifiedonbehalfby",
            "ownerid",
            "owningbusinessunit",
            "owninguser",
            "owningteam",
            "statecode",
            "statuscode",
            "transactioncurrencyid"
        )|Attribute logical names excluded from synchronization. statecode, statuscode and createdon are governed by StateHandling and PreserveCreatedOn, even when listed here (the default list holds them because they cannot be written with the other columns). (Default: createdon, modifiedon, createdby, modifiedby, createdonbehalfby, modifiedonbehalfby, ownerid, owningbusinessunit, owninguser, owningteam, statecode, statuscode, transactioncurrencyid)
IncludeEntityReferences|Boolean|6|false|False|Include EntityReference attributes in synchronization.
TwoPassDependencies|Boolean|7|false|False|Run sync in 2 passes. First pass excludes EntityReference attributes,
second pass includes them.
PreserveCreatedOn|Boolean|8|false|True|Preserve source createdon value using overriddencreatedon when the target table has it. The platform only applies it when the record is created on the target: an existing record keeps its creation date. (Default: true)
StateHandling|String|9|false|Ignore|Controls state/status handling after upsert:
- Ignore
- ApplyStateCode
- ApplyStateAndStatus
BypassCustomPluginExecution|SwitchParameter|named|false|False|Bypass custom plugin execution during upsert.
ContinueOnError|Boolean|10|false|True|Continue processing records when one record fails.
TopCount|Int32|11|false|0|Limit source record retrieval.
OrderByField|String|12|false||Optional order field applied to source query.
OrderType|OrderType|13|false|Descending|Query order direction when OrderByField is provided.
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
PSCustomObject array. One row per table: LogicalName, ReadCount, UpsertedCount (records written by the last pass), FailedCount (records whose last pass failed, or the table when it could not be read), SkippedCount (records not written because of -WhatIf), Duration, Errors (messages, with the pass number).

## Usage

```Powershell 
Sync-XrmRecords [-SourceXrmClient] <ServiceClient> [-TargetXrmClient] <ServiceClient> [-LogicalNames] <String[]> [[-Columns] <String[]>] [[-ExcludedAttributes] <String[]>] [[-IncludeEntityReferences] <Boolean>] [[-TwoPassDependencies] <Boolean>] [[-PreserveCreatedOn] <Boolean>] [[-StateHandling] <String>] [-BypassCustomPluginExecution] [[-ContinueOnError] <Boolean>] [[-TopCount] <Int32>] [[-OrderByField] <String>] [[-OrderType] {Ascending | Descending}] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Sync-XrmRecords -SourceXrmClient $source -TargetXrmClient $target -LogicalNames @("account") -Columns @("name");
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Sync-XrmRecords.md


