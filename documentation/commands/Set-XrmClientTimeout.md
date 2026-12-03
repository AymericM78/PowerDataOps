# Command : `Set-XrmClientTimeout` 

## Description

**Change the timeout of an existing connection.** : Set the maximum wait for the response of the requests sent with this client, until it is changed again or put back with Revert. Every command that uses the client benefits from it.
For one long request, Invoke-XrmRequest -TimeoutInMinutes leaves the client unchanged. At connection, use New-XrmClient -MaxCrmConnectionTimeOutMinutes.
A clone of the client (Invoke-XrmParallelRequests) gets the default timeout.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Revert|SwitchParameter|named|true|False|Restore default timeout value. (4 minutes)
DurationInMinutes|Int32|named|true|0|Timeout duration in minutes.

## Outputs
System.Void.

## Usage

```Powershell 
Set-XrmClientTimeout [[-XrmClient] <ServiceClient>] -DurationInMinutes <Int32> [<CommonParameters>]

Set-XrmClientTimeout [[-XrmClient] <ServiceClient>] -Revert [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient | Set-XrmClientTimeout -DurationInMinutes 30;
# Long synchronous commands
$xrmClient | Set-XrmClientTimeout -Revert;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Set-XrmClientTimeout.md


