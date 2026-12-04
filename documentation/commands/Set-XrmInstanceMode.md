# Command : `Set-XrmInstanceMode` 

## Description

**Enable or disable admin mode on given instance** : Administration mode will prevent users to access to instance.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
InstanceDomainName|String|1|true||Instance domain name (myinstance => myinstance.crm.dynamics1.com)
Mode|String|2|true||Admin mode (Normal : users can access / AdminOnly : Only admins can access)
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
System.Void.

## Usage

```Powershell 
Set-XrmInstanceMode [-InstanceDomainName] <String> [-Mode] <String> [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
Connect-XrmAdmin;
Set-XrmInstanceMode -InstanceDomainName "contoso-uat" -Mode AdminOnly;
$xrmClient | Import-XrmSolution -SolutionUniqueName "contoso_core" -SolutionFilePath "C:\drop\contoso_core_managed.zip";
Set-XrmInstanceMode -InstanceDomainName "contoso-uat" -Mode Normal;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Set-XrmInstanceMode.md


