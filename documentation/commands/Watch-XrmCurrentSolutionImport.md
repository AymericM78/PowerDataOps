# Command : `Watch-XrmCurrentSolutionImport` 

## Description

**Monitor current solution import.** : Poll a solution import job (the latest started one by default) until it completes, display its progress and return its result.
The result is read in the job data: Status is its succeeded attribute (success, warning or failure); a failure, or a component that failed, makes the import failed,
with the error text of the first failed component as message.
A job not completed after TimeoutInMinutes raises an error.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
ImportJobId|Guid|2|false||Import job unique identifier, e.g. the ImportJobId given to ImportSolution. (Default: the latest started import job)
PollingIntervalSeconds|Int32|3|false|5|Delay between each status check. (Default: 5)
TimeoutInMinutes|Int32|4|false|60|Maximum time to wait for the job to complete. (Default: 60)
ThrowOnFailure|SwitchParameter|named|false|False|Raise an error when the import fails, with its message.

## Outputs
PSCustomObject. ImportJobId, SolutionName, Progress, Status, Succeeded, Message. The progress is also displayed in the host.

## Usage

```Powershell 
Watch-XrmCurrentSolutionImport [[-XrmClient] <ServiceClient>] [[-ImportJobId] <Guid>] [[-PollingIntervalSeconds] <Int32>] [[-TimeoutInMinutes] <Int32>] [-ThrowOnFailure] [<CommonParameters>]
``` 

## Examples

```Powershell 
$result = Watch-XrmCurrentSolutionImport -XrmClient $xrmClient -TimeoutInMinutes 30 -ThrowOnFailure;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Watch-XrmCurrentSolutionImport.md


