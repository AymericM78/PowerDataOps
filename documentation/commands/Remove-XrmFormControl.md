# Command : `Remove-XrmFormControl` 

## Description

**Remove a PCF custom control from a form field.** : Remove a Power Apps Component Framework (PCF) custom control binding from a field in a model-driven app form
by modifying the FormXML of the systemform record.
The FormXML is read with its unpublished changes, which are kept. When no PCF control is left for the field, its binding is removed and the field gets its default control back.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
FormReference|EntityReference|2|true||EntityReference of the systemform record to modify.
FieldName|String|3|true||Logical name of the field to remove the control from. The control of the form body is used when the field is also in the header.
ControlName|String|4|false||Full unique name of the PCF control to remove. Optional. If not specified, removes all custom controls from the field.
Publish|Boolean|5|false|True|Publish the table of the form after the update. (Default: true)
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void.

## Usage

```Powershell 
Remove-XrmFormControl [[-XrmClient] <ServiceClient>] [-FormReference] <EntityReference> [-FieldName] <String> [[-ControlName] <String>] [[-Publish] <Boolean>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
$formRef = New-XrmEntityReference -LogicalName "systemform" -Id $formId;
Remove-XrmFormControl -FormReference $formRef -FieldName "industrycode" -ControlName "MscrmControls.FieldControls.OptionSet";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Remove-XrmFormControl.md


