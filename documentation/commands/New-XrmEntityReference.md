# Command : `New-XrmEntityReference` 

## Description

**Initialize EntityReference object instance.** : Get new EntityReference object from lookup information.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
LogicalName|String|1|true||Table / Entity logical name.
Key|String|2|false||Lookup to alternate key name.
Value|Object|3|true||Record unique identifier (Guid), or the alternate key value when Key is given. Alias: Id.

## Outputs
Microsoft.Xrm.Sdk.EntityReference. Reference to the row, by id or by alternate key.

## Usage

```Powershell 
New-XrmEntityReference [-LogicalName] <String> [[-Key] <String>] [-Value] <Object> [<CommonParameters>]
``` 

## Examples

```Powershell 
$accountReference = New-XrmEntityReference -LogicalName "account" -Id $accountId;
``` 


```Powershell 
$accountReference = New-XrmEntityReference -LogicalName "account" -Key "new_externalid" -Value "ERP-0042";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/New-XrmEntityReference.md


