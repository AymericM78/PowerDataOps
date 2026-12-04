# Command : `New-XrmDevOpsSettings` 

## Description

**Initialize new object that represent a DevOps Connection settings.** : Core module cmdlet that create new object to store Azure DevOps information.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------

## Outputs
PSCustomObject. Settings with empty OrganizationName, ProjectName and Token, read by Invoke-XrmDevOpsApi from $Global:XrmContext.CurrentConnection.DevOpsSettings.

## Usage

```Powershell 
New-XrmDevOpsSettings [<CommonParameters>]
``` 

## Examples

```Powershell 
$devOpsSettings = New-XrmDevOpsSettings;
$devOpsSettings.OrganizationName = "contoso";
$devOpsSettings.ProjectName = "CRM";
$devOpsSettings.Token = $personalAccessToken;
$Global:XrmContext.CurrentConnection.DevOpsSettings = $devOpsSettings;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/New-XrmDevOpsSettings.md


