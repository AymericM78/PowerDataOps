# Command : `Get-XrmEntityMetadata` 

## Description

**Retrieve entity metadata** : Get entity / table metadata.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
LogicalName|String|2|true||Table / Entity logical name.
Filter|EntityFilters|3|false|All|Filter to apply on metadata.
RetrieveAsIfPublished|Boolean|4|false|True|Retrieve metadata as if published.
IfExists|SwitchParameter|named|false|False|Return $null instead of throwing when the table does not exist. Other errors are still thrown.

## Outputs
Microsoft.Xrm.Sdk.Metadata.EntityMetadata. Metadata of the table, with the parts selected by Filter ($null with IfExists when the table does not exist).

## Usage

```Powershell 
Get-XrmEntityMetadata [[-XrmClient] <ServiceClient>] [-LogicalName] <String> [[-Filter] {Entity | Default | Attributes | Privileges | Relationships | All}] [[-RetrieveAsIfPublished] <Boolean>] [-IfExists] [<CommonParameters>]
``` 

## Examples

```Powershell 
$accountMetadata = Get-XrmEntityMetadata -XrmClient $xrmClient -LogicalName "account" -Filter Attributes;
``` 


```Powershell 
$projectMetadata = Get-XrmEntityMetadata -XrmClient $xrmClient -LogicalName "new_project" -Filter Entity -IfExists;
if (-not $projectMetadata) {
    Write-Host "Table new_project not found";
}
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmEntityMetadata.md


