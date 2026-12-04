# Command : `Update-XrmRecordFileUpload` 

## Description

**Upload a file to an entity record's file attribute field in Microsoft Dataverse.** : Upload a file to a data row's (entity record's) file field from Microsoft Dataverse table.
The file is sent in blocks of 4 MB (InitializeFileBlocksUpload, UploadBlock, CommitFileBlocksUpload).

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Record|Entity|2|true||Record (row) to update.
FileAttributeLogicalName|String|3|true||Entity file attribute name.
FilePath|String|4|true||Path to file on the OS file system. A relative path is read from the PowerShell location.
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
Microsoft.Xrm.Sdk.OrganizationResponse. The CommitFileBlocksUpload response: FileId and FileSizeInBytes of the stored file.

## Usage

```Powershell 
Update-XrmRecordFileUpload [[-XrmClient] <ServiceClient>] [-Record] <Entity> [-FileAttributeLogicalName] <String> [-FilePath] <String> [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
# Create a new record of a table that has a file column with the logical name new_document
$entityRecord = New-XrmEntity -LogicalName "new_documentstore" -Attributes @{
    "new_name" = "file1";
};
$entityRecord.Id = $xrmClient | Add-XrmRecord -Record $entityRecord;
Update-XrmRecordFileUpload -XrmClient $xrmClient -Record $entityRecord -FileAttributeLogicalName "new_document" -FilePath 'C:\temp\test.docx';
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Update-XrmRecordFileUpload.md


