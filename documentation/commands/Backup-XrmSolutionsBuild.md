# Command : `Backup-XrmSolutionsBuild` 

## Description

**Run build action to unpack solutions** : This cmdlet is designed to be fully intergrated in Az DevOps pipeline. 
This cmdlet export given solutions and then start SolutionPackager extract action to working directory.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
ConnectionString|String|1|false|$env:CONNECTIONSTRING|Target instance connection string, use variable 'ConnectionString' from associated variable group.
UnpackPath|String|2|false|$env:SYSTEM_DEFAULTWORKINGDIRECTORY|Folder path where solutions will be extracted. (Default: Agent working directory)
Solutions|String|3|false|$env:SOLUTIONS|Solution uniquenames that will be exported and then unpacked, use variable 'Solutions' from associated variable group.
Managed|Boolean|4|false|False|Specify if solution should be export as managed or unmanaged. (Default: false = unmanaged)
DefaultExportPath|String|5|false|[System.IO.Path]::GetTempPath()|Folder path where solutions will be exported before unpacked. (Default: Agent temp directory)
TimeoutInMinutes|Int32|6|false|10|Maximum wait for the export system job of each solution, in minutes. (Default: 10)
XrmClient|ServiceClient|7|false||Xrm connector initialized to source instance, used instead of ConnectionString. (Default: a connection opened with ConnectionString)

## Outputs
System.String. Folder where each solution was unpacked, one per solution; progress and the SolutionPackager lines are written to the host and to the log.

## Usage

```Powershell 
Backup-XrmSolutionsBuild [[-ConnectionString] <String>] [[-UnpackPath] <String>] [[-Solutions] <String>] [[-Managed] <Boolean>] [[-DefaultExportPath] <String>] [[-TimeoutInMinutes] <Int32>] [[-XrmClient] <ServiceClient>] [<CommonParameters>]
``` 

## Examples

```Powershell 
Backup-XrmSolutionsBuild -ConnectionString $connectionString -Solutions "contoso_core,contoso_sales" -UnpackPath "C:\src\contoso\solutions";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Backup-XrmSolutionsBuild.md


