# Command : `Upsert-XrmAssembly` 

## Description

**Create or update plugin / workflow assembly.** : Add new or update existing assembly content from local dll file.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
AssemblyPath|String|2|true||Full file path to dll. A relative path is read from the PowerShell location.
SolutionUniqueName|String|3|false||Microsoft Dataverse solution unique name where to add new assembly.
IsolationMode|Int32|4|false|2|Specify if assembly will be deploy in sandbox or not, on creation only. (Default = 2 \| 1 = Not sandboxed, 2 = Sandbox)
SourceType|Int32|5|false|0|Specify where assembly will be stored, on creation only. (Default = 0 \| 0 = Database, 1 = Disk, 2 = Normal (OnPremise), 3 = AzureWebApp)
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
Microsoft.Xrm.Sdk.EntityReference. Reference of the created or updated assembly.

## Usage

```Powershell 
Upsert-XrmAssembly [[-XrmClient] <ServiceClient>] [-AssemblyPath] <String> [[-SolutionUniqueName] <String>] [[-IsolationMode] <Int32>] [[-SourceType] <Int32>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
$xrmClient | Upsert-XrmAssembly -AssemblyPath "C:\Sources\Contoso.Plugins\bin\Release\Contoso.Plugins.dll" -SolutionUniqueName "contoso_core";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Upsert-XrmAssembly.md


