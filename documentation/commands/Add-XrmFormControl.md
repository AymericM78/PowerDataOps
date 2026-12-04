# Command : `Add-XrmFormControl` 

## Description

**Add a PCF custom control to a form field.** : Add a Power Apps Component Framework (PCF) custom control binding onto a field in a model-driven app form
by modifying the FormXML of the systemform record.
The FormXML is read with its unpublished changes, which are kept. The control is written the way the platform stores it:
a controlDescription under the form, for the uniqueid of the field control, with the default control of the field and one customControl per form factor.
The bound property and the parameter types are read from the manifest of the control (customcontrol table). A binding that already exists for the field is replaced.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
FormReference|EntityReference|2|true||EntityReference of the systemform record to modify.
FieldName|String|3|true||Logical name of the field on the form to bind the control to. The control of the form body is used when the field is also in the header.
ControlName|String|4|true||Full unique name of the PCF control (e.g. "MscrmControls.FieldControls.ToggleControl").
Parameters|Hashtable|5|false||Hashtable of control parameters with their static values, named as in the manifest of the control. Optional.<br/>Example: @{ "ShowAsSingleLine" = $true }
Publish|Boolean|6|false|True|Publish the table of the form after the update. (Default: true)
FormFactors|Int32[]|7|false|@(0, 1, 2)|Form factors the control is used on: 0 = Web, 1 = Phone, 2 = Tablet. (Default: 0, 1, 2)
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void.

## Usage

```Powershell 
Add-XrmFormControl [[-XrmClient] <ServiceClient>] [-FormReference] <EntityReference> [-FieldName] <String> [-ControlName] <String> [[-Parameters] <Hashtable>] [[-Publish] <Boolean>] [[-FormFactors] <Int32[]>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
$formRef = New-XrmEntityReference -LogicalName "systemform" -Id $formId;
Add-XrmFormControl -FormReference $formRef -FieldName "industrycode" -ControlName "MscrmControls.FieldControls.OptionSet" -Parameters @{ "ShowAsSingleLine" = $true };
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Add-XrmFormControl.md


