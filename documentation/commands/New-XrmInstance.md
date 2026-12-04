# Command : `New-XrmInstance` 

## Description

**Initialize new object that represent a Xrm Instance.** : Build an empty instance object, as filled by Get-XrmInstances from the Power Platform environments: Id, Name (domain name), UniqueName, DisplayName, Url, ApiUrl, Location, DataCenter, Sku, Type, Version, BaseLanguage, State, CreationTemplates, ConnectionString and ParentConnection.
Nothing is created in Power Platform: use Add-XrmInstance to provision an environment.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------

## Outputs
PSCustomObject. Instance object with empty values.

## Usage

```Powershell 
New-XrmInstance [<CommonParameters>]
``` 

## Examples

```Powershell 
$instance = New-XrmInstance;
$instance.DisplayName = "Contoso Dev";
$instance.Url = "https://contoso-dev.crm4.dynamics.com";
$connectionString = $instance | Out-XrmConnectionString;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/New-XrmInstance.md


