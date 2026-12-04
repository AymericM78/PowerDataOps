# Command : `Get-XrmOrganizationFeatures` 

## Description

**Get Organization Features** : Retrieve all or specified features from default organization (see : Get-XrmOrganization)

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Name|String|2|false||Feature name to retrieve. (Default: all features)

## Outputs
System.Collections.Hashtable. Feature values (string) by name, read from the featureset column. Empty when the organization has none or Name is not defined.

## Usage

```Powershell 
Get-XrmOrganizationFeatures [[-XrmClient] <ServiceClient>] [[-Name] <String>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$features = Get-XrmOrganizationFeatures -XrmClient $xrmClient;
$features.GetEnumerator() | Sort-Object -Property Name;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmOrganizationFeatures.md


