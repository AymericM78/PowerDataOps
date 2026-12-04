# Command : `Import-XrmDocumentTemplate` 

## Description

**Import a local file content into a Dataverse document template.** : Read a file from disk and update the content of an existing Dataverse document template record.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|named|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
TemplateReference|EntityReference|named|true||EntityReference of the Dataverse document template.
TemplateName|String|named|true||Name of the Dataverse document template.
AssociatedEntityLogicalName|String|named|false||Optional logical name of the entity associated with the document template. Use it to disambiguate templates with the same name.
FilePath|String|named|true||Full path of the local file to import into the template.
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
Microsoft.Xrm.Sdk.EntityReference. The updated document template reference.

## Usage

```Powershell 
Import-XrmDocumentTemplate [-XrmClient <ServiceClient>] -TemplateReference <EntityReference> -FilePath <String> [-WhatIf] [-Confirm] [<CommonParameters>]

Import-XrmDocumentTemplate [-XrmClient <ServiceClient>] -TemplateName <String> [-AssociatedEntityLogicalName <String>] -FilePath <String> [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Import-XrmDocumentTemplate -TemplateName "Facture-Template" -FilePath "C:\Temp\FactureTemplate.docx";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Import-XrmDocumentTemplate.md
https://github.com/AymericM78/PowerDataOps/blob/main/documentation/usage.md


