# Command : `ConvertTo-XrmObjects` 

## Description

**Transform Entity Collection to custom object collection.** : Represent Entity objects to custom objects array.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
InputObject|Entity[]|1|true||Entity record / table rows (Entity array).

## Outputs
PSCustomObject[]. One row per Entity, as built by ConvertTo-XrmObject.

## Usage

```Powershell 
ConvertTo-XrmObjects [-InputObject] <Entity[]> [<CommonParameters>]
``` 

## Examples

```Powershell 
$query = New-XrmQueryExpression -LogicalName "systemform" -Columns "name", "formxml";
$request = New-XrmRequest -Name "RetrieveUnpublishedMultiple";
$request | Add-XrmRequestParameter -Name "Query" -Value $query | Out-Null;
$response = Invoke-XrmRequest -XrmClient $xrmClient -Request $request;
$forms = $response.Results["EntityCollection"].Entities | ConvertTo-XrmObjects;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/ConvertTo-XrmObjects.md


