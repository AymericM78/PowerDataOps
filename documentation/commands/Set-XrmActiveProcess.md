# Command : `Set-XrmActiveProcess` 

## Description

**Switch the active business process flow of a record.** : Set the business process flow that a record shows (SetProcess message). Without -ProcessInstanceReference the platform starts a new instance of the process for the record, at its first stage, or takes back the existing instance of this process for the record. With -ProcessInstanceReference, that instance (a row of the BPF table) becomes the active one.
The process must be an activated business process flow (workflow of category 4) on the table of the record. Move between stages with Apply-XrmBusinessProcessFlowStage.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
TargetRecordReference|EntityReference|2|true||Entity reference of the record whose active process changes.
ProcessId|Guid|3|true||Business process flow unique identifier (workflow id) to make active.
ProcessInstanceReference|EntityReference|4|false||Entity reference of an existing instance of the process for this record (row of the BPF table, e.g. "leadtoopportunitysalesprocess"). Optional.
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
Microsoft.Xrm.Sdk.OrganizationResponse. Response of the SetProcess request; nothing when it fails or is skipped by -WhatIf.

## Usage

```Powershell 
Set-XrmActiveProcess [[-XrmClient] <ServiceClient>] [-TargetRecordReference] <EntityReference> [-ProcessId] <Guid> [[-ProcessInstanceReference] <EntityReference>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
$leadRef = New-XrmEntityReference -LogicalName "lead" -Id $leadId;
Set-XrmActiveProcess -XrmClient $xrmClient -TargetRecordReference $leadRef -ProcessId $processId;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Set-XrmActiveProcess.md
https://learn.microsoft.com/en-us/dotnet/api/microsoft.crm.sdk.messages.setprocessrequest


