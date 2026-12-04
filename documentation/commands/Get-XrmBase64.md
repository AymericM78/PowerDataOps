# Command : `Get-XrmBase64` 

## Description

**Get base 64 from file content.** : Read given file and return its content as base64 content.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
FilePath|String|1|true||Full file path. A relative path is read from the PowerShell location.

## Outputs
System.String. The file content encoded in base 64.

## Usage

```Powershell 
Get-XrmBase64 [-FilePath] <String> [<CommonParameters>]
``` 

## Examples

```Powershell 
$content = Get-XrmBase64 -FilePath "C:\Temp\contoso_logo.png";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmBase64.md


