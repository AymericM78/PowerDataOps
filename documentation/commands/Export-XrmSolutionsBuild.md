# Command : `Export-XrmSolutionsBuild` 

## Description

**Run build action to export solutions.** : This cmdlet is designed to be fully intergrated in Az DevOps pipeline.
This cmdlet export given solutions in order to add them to build artifacts.
The source environment is only read, unless ClearCreateStepFilteringAttributes is true.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
ConnectionString|String|1|false|$env:CONNECTIONSTRING|Target instance connection string, use variable 'ConnectionString' from associated variable group.
ExportPath|String|2|false|$env:BUILD_ARTIFACTSTAGINGDIRECTORY|Folder path where solutions will be exported. (Default: Agent Artifacts Staging directory)
Solutions|String|3|false|$env:SOLUTIONS|Solution uniquenames that will be exported and then unpacked, use variable 'Solutions' from associated variable group.
Managed|Boolean|4|false|True|Specify if solution should be export as managed or unmanaged. (Default: true = managed)
ExportCalendarSettings|Boolean|5|false|False|Specify if exported solution should include Calendar settings (Default: false)
ExportCustomizationSettings|Boolean|6|false|False|Specify if exported solution should include Customization settings (Default: false)
ExportEmailTrackingSettings|Boolean|7|false|False|Specify if exported solution should include Email Tracking settings (Default: false)
ExportAutoNumberingSettings|Boolean|8|false|False|Specify if exported solution should include AutoNumbering settings (Default: false)
ExportIsvConfig|Boolean|9|false|False|Specify if exported solution should include Isv settings (Default: false)
ExportOutlookSynchronizationSettings|Boolean|10|false|False|Specify if exported solution should include Outlook Synchronization settings (Default: false)
ExportGeneralSettings|Boolean|11|false|False|Specify if exported solution should include General settings (Default: false)
ExportMarketingSettings|Boolean|12|false|False|Specify if exported solution should include Marketing settings (Default: false)
ExportRelationshipRoles|Boolean|13|false|False|Specify if exported solution should include RelationshipRoles (Default: false)
ForceSyncExport|SwitchParameter|named|false|False|Export with the synchronous ExportSolution message instead of the asynchronous one. (Default: asynchronous export)
ClearCreateStepFilteringAttributes|Boolean|14|false|False|Before the export, clear the filtering attributes of the plug-in steps registered on the Create message, in the source environment. Only the unmanaged steps that belong to the exported solutions are updated (filtering attributes only apply to Update; a Create step that has some failed to import in 2022). (Default: false = the source environment is not modified)
XrmClient|ServiceClient|15|false||Xrm connector initialized to source instance, used instead of ConnectionString. (Default: a connection opened with ConnectionString)
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void. Progress is written to the host and to the log.

## Usage

```Powershell 
Export-XrmSolutionsBuild [[-ConnectionString] <String>] [[-ExportPath] <String>] [[-Solutions] <String>] [[-Managed] <Boolean>] [[-ExportCalendarSettings] <Boolean>] [[-ExportCustomizationSettings] <Boolean>] [[-ExportEmailTrackingSettings] <Boolean>] [[-ExportAutoNumberingSettings] <Boolean>] [[-ExportIsvConfig] <Boolean>] [[-ExportOutlookSynchronizationSettings] <Boolean>] [[-ExportGeneralSettings] <Boolean>] [[-ExportMarketingSettings] <Boolean>] [[-ExportRelationshipRoles] <Boolean>] [-ForceSyncExport] [[-ClearCreateStepFilteringAttributes] <Boolean>] [[-XrmClient] <ServiceClient>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Export-XrmSolutionsBuild -ConnectionString $connectionString -ExportPath "C:\drop" -Solutions "contoso_core,contoso_sales" -Managed $true;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Export-XrmSolutionsBuild.md


