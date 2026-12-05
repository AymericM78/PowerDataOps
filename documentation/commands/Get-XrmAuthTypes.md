# Command : `Get-XrmAuthTypes` 

## Description

**Retrieve authentication type names.** : Get available authentication types.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------

## Outputs
System.String. One authentication type name per item: Office365, OAuth, AD, Ifd, ClientSecret, Certificate.

## Usage

```Powershell 
Get-XrmAuthTypes [<CommonParameters>]
``` 

## Examples

```Powershell 
if ((Get-XrmAuthTypes) -notcontains $authType) {
    throw "Unsupported authentication type: $authType";
}
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmAuthTypes.md


