# Command : `New-XrmFetchExpression` 

## Description

**Return a fetch expression from fetch xml** : Initialize new fetch expression object.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
FetchXml|String|1|true||FetchXML query string.

## Outputs
Microsoft.Xrm.Sdk.Query.FetchExpression. The query, to pass to Get-XrmMultipleRecords.

## Usage

```Powershell 
New-XrmFetchExpression [-FetchXml] <String> [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
$fetch = New-XrmFetchExpression -FetchXml '<fetch><entity name="contact"><attribute name="fullname" /><attribute name="emailaddress1" /></entity></fetch>';
$contacts = $xrmClient | Get-XrmMultipleRecords -Query $fetch;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/New-XrmFetchExpression.md


