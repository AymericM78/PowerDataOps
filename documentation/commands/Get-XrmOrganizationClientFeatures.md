# Command : `Get-XrmOrganizationClientFeatures` 

## Description

**Get Organization Client Features.** : Retrieve all or specified client features from default organization (see : Get-XrmOrganization)

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Name|String|2|false||Client feature name to retrieve. (Default: all client features)

## Outputs
System.Collections.Hashtable. Client feature values (string) by name, read from the clientfeatureset column. Empty when the organization has none or Name is not defined.

## Usage

```Powershell 
Get-XrmOrganizationClientFeatures [[-XrmClient] <ServiceClient>] [[-Name] <String>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$clientFeatures = Get-XrmOrganizationClientFeatures -XrmClient $xrmClient;
$clientFeatures.GetEnumerator() | Sort-Object -Property Name;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmOrganizationClientFeatures.md


