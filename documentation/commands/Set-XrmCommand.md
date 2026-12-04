# Command : `Set-XrmCommand` 

## Description

**Update a command bar button in Microsoft Dataverse.** : Update an existing appaction record (command bar button).

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
CommandReference|EntityReference|2|true||EntityReference of the appaction to update.
Name|String|3|false||Ignored, with a warning: the platform does not update the name of a command after its creation. Change the text shown to users with -ButtonLabelText.
Labels|Hashtable|4|false||Ignored, with a warning, as -Name.
LanguageCode|Int32|5|false|1033|Ignored, as -Labels.
ButtonLabelText|String|6|false||Updated button label text.
TooltipTitle|String|7|false||Updated tooltip title text (buttontooltiptitle).
Hidden|Boolean|8|false|False|Updated hidden state.
SolutionUniqueName|String|9|false||Unmanaged solution unique name. When provided, the updated command is automatically added to this solution (component type read from the organization, see Get-XrmSolutionComponentType).
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
Microsoft.Xrm.Sdk.EntityReference. Reference to the updated appaction record.

## Usage

```Powershell 
Set-XrmCommand [[-XrmClient] <ServiceClient>] [-CommandReference] <EntityReference> [[-Name] <String>] [[-Labels] <Hashtable>] [[-LanguageCode] <Int32>] [[-ButtonLabelText] <String>] [[-TooltipTitle] <String>] [[-Hidden] <Boolean>] [[-SolutionUniqueName] <String>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Set-XrmCommand -CommandReference $cmdRef -ButtonLabelText "Approve Request";
Set-XrmCommand -CommandReference $cmdRef -ButtonLabelText "Approve Request" -SolutionUniqueName "MySolution";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Set-XrmCommand.md


