# Command : `Get-XrmBusinessProcessFlowStage` 

## Description

**Retrieve a business process flow stage.** : Get a process stage record by stage name and process identifier.
The stage named exactly StageName is returned (same case first: a process can have "Publish" and "publish"); without one, the only stage whose name ends with StageName. Several stages left: error.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
StageName|String|2|true||Name of the BPF stage to retrieve.
ProcessId|Guid|3|true||Business process flow unique identifier (workflow id).

## Outputs
PSCustomObject. The processstage row, with its Id and Reference (no other column is read). An error is thrown when no stage matches.

## Usage

```Powershell 
Get-XrmBusinessProcessFlowStage [[-XrmClient] <ServiceClient>] [-StageName] <String> [-ProcessId] <Guid> [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
$stage = Get-XrmBusinessProcessFlowStage -XrmClient $xrmClient -StageName "Qualify" -ProcessId $bpfProcessId;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmBusinessProcessFlowStage.md


