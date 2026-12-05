# Command : `Watch-XrmOperation` 

## Description

**Monitor operation completion.** : Poll an admin operation (environment copy, restore...) from its status URL until it ends, display its state and stages when they change, and return its result.
The operation ends in state Succeeded or Completed (success), or Failed, Canceled or Aborted (failure). NotStarted and the other states are waited for.
An operation not ended after TimeoutInMinutes, or a status URL that keeps answering an error (10 checks in a row), raises an error.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
OperationUrl|String|1|true||Operation Url provided when admin operation is invoked.
PollingIntervalSeconds|Int32|2|false|5|Delay between each status check. (Default: 5)
TimeoutInMinutes|Int32|3|false|1440|Maximum time to wait for the operation to end. (Default: 1440, one day)
ThrowOnFailure|SwitchParameter|named|false|False|Raise an error when the operation fails, with its message.

## Outputs
PSCustomObject. OperationUrl, Type, State, Stages (Name, State), Succeeded, Message. The state and stages are also written to the host and to the log when they change.

## Usage

```Powershell 
Watch-XrmOperation [-OperationUrl] <String> [[-PollingIntervalSeconds] <Int32>] [[-TimeoutInMinutes] <Int32>] [-ThrowOnFailure] [<CommonParameters>]
``` 

## Examples

```Powershell 
Connect-XrmAdmin -TenantId $tenantId -ApplicationId $applicationId -ClientSecret $clientSecret;
$response = Copy-PowerAppEnvironment -EnvironmentName $targetEnvironmentId -CopyToRequestDefinition $copyRequest;
$result = Watch-XrmOperation -OperationUrl $response.Headers["Operation-Location"] -PollingIntervalSeconds 30 -TimeoutInMinutes 240 -ThrowOnFailure;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Watch-XrmOperation.md


