# Command : `Set-XrmCredentials` 

## Description

**Initialize PSCredential object.** : Create PSCredential from given login and password.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
Login|String|1|true||Username.
Password|String|2|true||Password value in plain text.

## Outputs
System.Management.Automation.PSCredential. The credentials.

## Usage

```Powershell 
Set-XrmCredentials [-Login] <String> [-Password] <String> [<CommonParameters>]
``` 

## Examples

```Powershell 
$credentials = Set-XrmCredentials -Login "admin@contoso.onmicrosoft.com" -Password $password;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Set-XrmCredentials.md


