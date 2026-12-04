# Command : `Get-XrmRegions` 

## Description

**Retrieve region names.** : Get available datacenter regions.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------

## Outputs
System.String. One region name per item (unitedstates, europe, france...), as completed for Add-XrmInstance -Location.

## Usage

```Powershell 
Get-XrmRegions [<CommonParameters>]
``` 

## Examples

```Powershell 
$regions = Get-XrmRegions;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmRegions.md


