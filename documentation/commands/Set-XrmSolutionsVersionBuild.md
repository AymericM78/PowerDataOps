# Command : `Set-XrmSolutionsVersionBuild` 

## Description

**Run build action to upgrade solutions versions** : This cmdlet is designed to be fully intergrated in Az DevOps pipeline. 
This cmdlet update solution version number.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
ConnectionString|String|1|false|$env:CONNECTIONSTRING|Target instance connection string, use variable 'ConnectionString' from associated variable group.
BuildId|String|2|false|$env:BUILD_BUILDID|Unique ID for current build. (Default : Azure DevOps BuildId variable)
Version|String|3|false|$env:VERSION|Version number format. Use variable 'Version' from associated variable group. <br/>And replace 'X' by BuildId or DateTime format (like 'yyyy.MM.dd.hh' by '2021.02.28.17').
Solutions|String|4|false|$env:SOLUTIONS|Solution uniquenames to update, use variable 'Solutions' from associated variable group.
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void. Progress is written to the host and to the log.

## Usage

```Powershell 
Set-XrmSolutionsVersionBuild [[-ConnectionString] <String>] [[-BuildId] <String>] [[-Version] <String>] [[-Solutions] <String>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
Set-XrmSolutionsVersionBuild -ConnectionString $connectionString -Solutions "contoso_core,contoso_sales" -Version "2.0.yyMMdd.X" -BuildId "42";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Set-XrmSolutionsVersionBuild.md


