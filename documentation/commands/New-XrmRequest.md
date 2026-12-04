# Command : `New-XrmRequest` 

## Description

**Initialize Request object instance.** : Get a new Organization Request object instance.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
Name|String|1|true||Request name. (Microsoft Dataverse Web Api Function)

## Outputs
Microsoft.Xrm.Sdk.OrganizationRequest. The request, without parameters: add them with Add-XrmRequestParameter.

## Usage

```Powershell 
New-XrmRequest [-Name] <String> [<CommonParameters>]
``` 

## Examples

```Powershell 
$request = New-XrmRequest -Name "new_CalculateDiscount";
$request | Add-XrmRequestParameter -Name "OrderId" -Value $orderReference | Out-Null;
$response = Invoke-XrmRequest -XrmClient $xrmClient -Request $request;
$discount = $response.Results["Discount"];
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/New-XrmRequest.md


