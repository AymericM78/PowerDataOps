# Command : `Get-XrmRecordsFromView` 

## Description

**Retrieve records from a view.** : Get records according to given view name.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
EntityLogicalName|String|2|true||Table logical name of the view.
ViewName|String|3|true||System view (saved query) name. Use auto completion to select proper one. An error is raised when no view or several views of the table have this name.

## Outputs
PSCustomObject[]. Rows returned by the view query (see Get-XrmMultipleRecords).

## Usage

```Powershell 
Get-XrmRecordsFromView [[-XrmClient] <ServiceClient>] [-EntityLogicalName] <String> [-ViewName] <String> [<CommonParameters>]
``` 

## Examples

```Powershell 
$accounts = Get-XrmRecordsFromView -XrmClient $xrmClient -EntityLogicalName "account" -ViewName "Active Accounts";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmRecordsFromView.md


