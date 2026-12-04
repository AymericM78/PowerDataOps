# Command : `Set-XrmThemeColor` 

## Description

**Change theme color.** : Set theme accent color.
Update the link and header color (globallinkcolor, headercolor) and the navigation bar background color (navbarbackgroundcolor) of the theme. Publish the theme to apply the change (see Publish-XrmTheme).

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Name|String|2|true||Theme name to update.
LabelAndLinkColor|String|3|true||Color of the links and headers (globallinkcolor, headercolor), as a hexadecimal code (e.g. #0078D4).
BackgroundColor|String|4|true||Background color of the navigation bar (navbarbackgroundcolor), as a hexadecimal code (e.g. #002050).
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
Microsoft.Xrm.Sdk.EntityReference. Reference of the updated theme.

## Usage

```Powershell 
Set-XrmThemeColor [[-XrmClient] <ServiceClient>] [-Name] <String> [-LabelAndLinkColor] <String> [-BackgroundColor] <String> [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Set-XrmThemeColor -XrmClient $xrmClient -Name "Contoso" -LabelAndLinkColor "#0078D4" -BackgroundColor "#002050";
Publish-XrmTheme -XrmClient $xrmClient -Name "Contoso";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Set-XrmThemeColor.md


