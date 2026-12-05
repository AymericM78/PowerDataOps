# Command : `New-XrmMoneyColumn` 

## Description

**Build a MoneyAttributeMetadata for a Dataverse column.** : Creates a configured Microsoft.Xrm.Sdk.Metadata.MoneyAttributeMetadata object
that can be passed to Add-XrmColumn.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
LogicalName|String|1|true||Column logical name.
SchemaName|String|2|true||Column schema name.
DisplayName|String|3|true||Column display name.
Precision|Int32|4|false|2|Decimal precision (0 to 4). Given alone, PrecisionSource is set to 0 so that the platform uses it.
MinValue|Decimal|5|false|0|Minimum accepted value.
MaxValue|Decimal|6|false|1000000000|Maximum accepted value.
Description|String|7|false||Column description label.
RequiredLevel|AttributeRequiredLevel|8|false|None|Required level. Default: None.
EnableForInteractiveExperience|SwitchParameter|named|false|False|Enables the column for interactive dashboards (sets IsGlobalFilterEnabled and IsSortableEnabled).
LanguageCode|Int32|9|false|1033|Label language code. Default: 1033.
PrecisionSource|Int32|10|false|0|Where the precision comes from: 0 = the Precision parameter, 1 = the pricing decimal precision of the organization, 2 = the precision of the currency of the record.<br/>Default: 0 when Precision is given, else not set (the platform default applies). Before 2.0.0.81 it was never set, so Precision could be ignored (B14).

## Outputs
Microsoft.Xrm.Sdk.Metadata.MoneyAttributeMetadata.

## Usage

```Powershell 
New-XrmMoneyColumn [-LogicalName] <String> [-SchemaName] <String> [-DisplayName] <String> [[-Precision] <Int32>] [[-MinValue] <Decimal>] [[-MaxValue] <Decimal>] [[-Description] <String>] [[-RequiredLevel] {None | SystemRequired | ApplicationRequired | Recommended}] [-EnableForInteractiveExperience] [[-LanguageCode] <Int32>] [[-PrecisionSource] <Int32>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$attribute = New-XrmMoneyColumn -LogicalName "new_amount" -SchemaName "new_Amount" -DisplayName "Amount";
Add-XrmColumn -EntityLogicalName "account" -Attribute $attribute;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/New-XrmMoneyColumn.md
https://learn.microsoft.com/power-apps/developer/data-platform/define-custom-columns


