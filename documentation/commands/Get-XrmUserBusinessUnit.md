# Command : `Get-XrmUserBusinessUnit` 

## Description

**Retrieve user business unit.** : Get user parent business unit.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
UserId|Guid|2|true||System user unique identifier.
Columns|String[]|3|false|@("*")|Specify expected columns to retrieve. (Default : all columns)

## Outputs
PSCustomObject. Business unit row (XrmObject) of the user.

## Usage

```Powershell 
Get-XrmUserBusinessUnit [[-XrmClient] <ServiceClient>] [-UserId] <Guid> [[-Columns] <String[]>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$xrmClient = New-XrmClient -ConnectionString $connectionString;
$user = $xrmClient | Get-XrmUser -Email "john.doe@contoso.com" -Columns "fullname";
$businessUnit = $xrmClient | Get-XrmUserBusinessUnit -UserId $user.Id -Columns "name", "parentbusinessunitid";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmUserBusinessUnit.md


