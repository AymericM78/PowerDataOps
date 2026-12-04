# Command : `Invoke-XrmBulkRequest` 

## Description

**Execute Multiple Organization Request.** : Send requests to Microsoft Dataverse for bulk execution, in a single ExecuteMultiple request (at most 1000 requests: Invoke-XrmBulkRequests splits larger sets into batches).

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Requests|OrganizationRequest[]|2|true||Array of organization requests to execute.
ContinueOnError|Boolean|3|false|False|Indicates whether to continue or stop execution if an error occurs. (Default: false = stop at the first error)
ReturnResponses|Boolean|4|false|False|Indicates if response are collected for each request execution. (Default: false = No response)
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
Microsoft.Xrm.Sdk.OrganizationResponse. The ExecuteMultiple response: IsFaulted tells whether a request failed, Responses holds the faults, and one response per request with ReturnResponses ($null when the call is skipped by -WhatIf).

## Usage

```Powershell 
Invoke-XrmBulkRequest [[-XrmClient] <ServiceClient>] [-Requests] <OrganizationRequest[]> [[-ContinueOnError] <Boolean>] [[-ReturnResponses] <Boolean>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
$requests = @("Contoso", "Fabrikam") | ForEach-Object {
    $account = New-XrmEntity -LogicalName "account" -Attributes @{ "name" = $_ };
    Add-XrmRecord -Record $account -AsRequest;
};
$response = $xrmClient | Invoke-XrmBulkRequest -Requests $requests -ContinueOnError $true -ReturnResponses $true;
$response.Responses | Where-Object { $_.Fault } | ForEach-Object { "Request $($_.RequestIndex): $($_.Fault.Message)" };
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Invoke-XrmBulkRequest.md


