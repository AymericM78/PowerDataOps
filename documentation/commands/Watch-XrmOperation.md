# Command : `Watch-XrmOperation` 

## Description

**Monitor operation completion.** : Poll operation status from given url until its done.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
OperationUrl|String|1|true||Operation Url provided when admin operation is invoked.
PollingIntervalSeconds|Int32|2|false|5|Delay between each status check. (Default: 5)

## Outputs
System.Void. Each status check (operation state and stages) is written to the host and to the log. The command returns when the operation is no longer running, without raising an error when it failed.

## Usage

```Powershell 
Watch-XrmOperation [-OperationUrl] <String> [[-PollingIntervalSeconds] <Int32>] [<CommonParameters>]
``` 

## Examples

```Powershell 
Connect-XrmAdmin -TenantId $tenantId -ApplicationId $applicationId -ClientSecret $clientSecret;
$response = Copy-PowerAppEnvironment -EnvironmentName $targetEnvironmentId -CopyToRequestDefinition $copyRequest;
Watch-XrmOperation -OperationUrl $response.Headers["Operation-Location"] -PollingIntervalSeconds 30;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Watch-XrmOperation.md


