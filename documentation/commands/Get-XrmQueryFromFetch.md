# Command : `Get-XrmQueryFromFetch` 

## Description

**Retrieve query expression from fetch Xml.** : Convert FetchXml to QueryExpression.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
FetchXml|String|2|true||FetchXML query string.

## Outputs
Microsoft.Xrm.Sdk.Query.QueryExpression. The query converted by the FetchXmlToQueryExpression message.

## Usage

```Powershell 
Get-XrmQueryFromFetch [[-XrmClient] <ServiceClient>] [-FetchXml] <String> [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
$fetchXml = '<fetch><entity name="account"><attribute name="name" /><filter><condition attribute="statecode" operator="eq" value="0" /></filter></entity></fetch>';
$query = $xrmClient | Get-XrmQueryFromFetch -FetchXml $fetchXml;
$query = $query | Add-XrmQueryOrder -Field "name" -OrderType Ascending;
$accounts = $xrmClient | Get-XrmMultipleRecords -Query $query;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmQueryFromFetch.md


