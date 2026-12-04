# Command : `Get-XrmFormControls` 

## Description

**List PCF custom controls configured on a form.** : Parse the FormXML of a systemform record and return all custom control bindings (PCF controls): one row per control and form factor.
The default control kept by each binding (customControl with an id) is not listed.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
FormReference|EntityReference|2|true||EntityReference of the systemform record to inspect.
Unpublished|SwitchParameter|named|false|False|Read the draft of the form when it has one (RetrieveUnpublishedMultiple). (Default: the published form)

## Outputs
PSCustomObject[]. FieldName, ControlId (id of the control in the form), ControlName (PCF control name), FormFactor (0 = Web, 1 = Phone, 2 = Tablet) and Parameters (ordered hashtable: parameter name => value; the bound parameter holds the field name).

## Usage

```Powershell 
Get-XrmFormControls [[-XrmClient] <ServiceClient>] [-FormReference] <EntityReference> [-Unpublished] [<CommonParameters>]
``` 

## Examples

```Powershell 
$formRef = New-XrmEntityReference -LogicalName "systemform" -Id $formId;
$controls = Get-XrmFormControls -FormReference $formRef;
$controls | Format-Table;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmFormControls.md


