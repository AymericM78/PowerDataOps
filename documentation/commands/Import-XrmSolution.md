# Command : `Import-XrmSolution` 

## Description

**Import solution.** : Performs solution import to target instance.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
SolutionUniqueName|String|2|true||Solution unique name to import.
SolutionFilePath|String|3|true||Full path to solution file (.zip).
PublishWorkflows|Boolean|4|false|True|Gets or sets whether any processes (workflows) included in the solution should be activated after they are imported. (Default : true)
OverwriteUnmanagedCustomizations|Boolean|5|false|False|Gets or sets whether any unmanaged customizations that have been applied over existing managed solution components should be overwritten. (Default : false)
ConvertToManaged|Boolean|6|false|False|Direct the system to convert any matching unmanaged customizations into your managed solution. (Default : false)
Upgrade|Boolean|7|false|False|Gets or sets whether to import the solution as a holding solution with immediate application of the upgrade. (Default : false)
SkipProductUpdateDependencies|Boolean|8|false|True|Gets or sets whether enforcement of dependencies related to product updates should be skipped. (Default : true)
StartUpgrade|Boolean|9|false|False|Start Upgrade operation immediatly after solution import. (Default : false)
StageAndUpgrade|Boolean|10|false|False|Import solution, stage it for upgrade, and apply the upgrade in one action. (Default : false)
PassThru|SwitchParameter|named|false|False|Return the status of the import system job (see Watch-XrmAsynchOperation). (Default: nothing is returned)
TimeoutInMinutes|Int32|11|false|60|Maximum time to wait for the import system job. (Default: 60)
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
PSCustomObject. With PassThru only: Id, StatusCode, Status, Message, FriendlyMessage of the import system job.

## Usage

```Powershell 
Import-XrmSolution [[-XrmClient] <ServiceClient>] [-SolutionUniqueName] <String> [-SolutionFilePath] <String> [[-PublishWorkflows] <Boolean>] [[-OverwriteUnmanagedCustomizations] <Boolean>] [[-ConvertToManaged] <Boolean>] [[-Upgrade] <Boolean>] [[-SkipProductUpdateDependencies] <Boolean>] [[-StartUpgrade] <Boolean>] [[-StageAndUpgrade] <Boolean>] [-PassThru] [[-TimeoutInMinutes] <Int32>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
$status = Import-XrmSolution -XrmClient $xrmClient -SolutionUniqueName "contoso_crm" -SolutionFilePath "C:\Temp\contoso_crm.zip" -PassThru;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Import-XrmSolution.md


