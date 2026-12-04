# Command : `New-XrmOptionSetValues` 

## Description

**Initialize OptionSetValueCollection object instance.** : Get new OptionSetValueCollection object from given int value array.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
Values|Int32[]|1|true||Array of option integer value.

## Outputs
Microsoft.Xrm.Sdk.OptionSetValueCollection. The initialized OptionSetValueCollection object.

## Usage

```Powershell 
New-XrmOptionSetValues [-Values] <Int32[]> [<CommonParameters>]
``` 

## Examples

```Powershell 
$optionSets = New-XrmOptionSetValues -Values @(1, 2, 3);
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/New-XrmOptionSetValues.md


