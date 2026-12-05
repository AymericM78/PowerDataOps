# Command : `Invoke-XrmSqlCommand` 

## Description

**Connect to TDS endpoint.** : Specify connection parameters to run SQL commands thru TDS Endpoint.
The statement runs on the TDS endpoint of the instance with the access token of the connection. The TDS endpoint is read-only (SELECT) and must be enabled (see Enable-XrmTdsEndpoint).

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|1|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
Command|String|2|true||SQL Statement
IgnoreDbNull|SwitchParameter|named|false|False|Leave out the columns whose value is NULL instead of returning them with a DBNull value. (Default: False)
AccessToken|String|3|false||Access token for the environment, when the client has none to give (connected with AccessToken or AccessTokenProvider: CurrentAccessToken is empty). (Default: CurrentAccessToken of the client)

## Outputs
PSCustomObject. One object per row, with one property per column, in the order of the statement.

## Usage

```Powershell 
Invoke-XrmSqlCommand [[-XrmClient] <ServiceClient>] [-Command] <String> [-IgnoreDbNull] [[-AccessToken] <String>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$accounts = Invoke-XrmSqlCommand -XrmClient $xrmClient -Command "SELECT TOP 10 name, revenue FROM account ORDER BY revenue DESC" -IgnoreDbNull;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Invoke-XrmSqlCommand.md


