# Command : `Sync-XrmWebResources` 

## Description

**Synchronize a webresource folder to Microsoft Dataverse.** : Create or update each webresource content based on local directory.
A file that fails is reported and does not stop the others; the webresources created or updated are published, then one error lists the failed files (TargetObject: FilePath, Message per file).

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
FolderPath|String|2|true||Full path to directory where webresources are stored.
SolutionUniqueName|String|3|true||Microsoft Dataverse solution unique name where to add new webressource.
SynchronizationMode|String|4|false||Specify synchronization pattern : full or delta. (Default: Delta)<br/>Full will update all webresources.<br/>Delta will only update changed webresource based on SynchronizationDeltaHours parameter.
SynchronizationDeltaHours|Int32|5|false|4|Use this parameter with SynchronizationMode = Delta, take local files modified during last x hours. (Default : 4 hours)
SupportedExtensions|String[]|6|false|@("*.htm", "*.html", "*.css", "*.js", "*.xml", "*.png", "*.jpg", "*.jpeg", "*.gif", "*.xap", "*.xsl", "*.ico", "*.svg", "*.resx")|Specify file extensions to handle in synchronization process. (Default : htm, html, css, js, xml, png, jpg, jpeg, gif, xap, xsl, ico, svg, resx)
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void. Each file is reported on the host; the updated webresources are published at the end, failures included.

## Usage

```Powershell 
Sync-XrmWebResources [[-XrmClient] <ServiceClient>] [-FolderPath] <String> [-SolutionUniqueName] <String> [[-SynchronizationMode] <String>] [[-SynchronizationDeltaHours] <Int32>] [[-SupportedExtensions] <String[]>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
$xrmClient | Sync-XrmWebResources -FolderPath "C:\Sources\Contoso\WebResources" -SolutionUniqueName "contoso_core" -SynchronizationMode Delta -SynchronizationDeltaHours 1;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Sync-XrmWebResources.md


