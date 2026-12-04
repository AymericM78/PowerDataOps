# Command : `Invoke-XrmSolutionPackager` 

## Description

**Run solution packager tool.** : Pack or unpack given solution file with Solution Packager.
The telemetry of Solution Packager is turned off (PP_TOOLS_TELEMETRY_OPTOUT) unless the session already sets PP_TOOLS_TELEMETRY_OPTOUT.
The configuration files shipped with Solution Packager do not write telemetry logs in the module folder, which is read-only when the module is installed for all users.
A failure of Solution Packager (exit code other than 0) raises an error with its output, so that a build stops there.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
SolutionFilePath|String|1|true||Full path to solution file (.zip).
SolutionPackagerExeFilePath|String|2|false|[System.IO.Path]::Combine($PSScriptRoot, "..", "Assemblies", "CoreTools", "SolutionPackager.exe")|Full path to solution packager executable. (Default: Assemblies\CoreTools\SolutionPackager.exe in the module)
Action|String|3|true||The action to perform.<br/>The action can be either to extract a solution .zip file to a folder, or to pack a folder into a .zip file.
PackageType|String|4|false|Both|The type of package to process. (Default: Both)<br/>This argument may be omitted in most occasions because the package type can be read from inside the .zip file or component files. <br/>When extracting and Both is specified, managed and unmanaged solution .zip files must be present and are processed into a single folder. <br/>When packing and Both is specified, managed and unmanaged solution .zip files will be produced from one folder.
FolderPath|String|5|false||Full path to a folder where solution will be extracted or packed. <br/>When extracting, this folder is created and populated with component files. <br/>When packing, this folder must already exist and contain previously extracted component files.
ErrorLevel|String|6|false|Error|Indicates the level of logging information to output. (Default: Error)
LogFilePath|String|7|false|[System.IO.Path]::Combine([System.IO.Path]::GetTempPath(), "SolutionPackager.log")|Full path to log file, for Extract and Pack. If the file already exists, new logging information is appended to the file.

## Outputs
String[]. Console output of SolutionPackager, one line per string.

## Usage

```Powershell 
Invoke-XrmSolutionPackager [-SolutionFilePath] <String> [[-SolutionPackagerExeFilePath] <String>] [-Action] <String> [[-PackageType] <String>] [[-FolderPath] <String>] [[-ErrorLevel] <String>] [[-LogFilePath] <String>] [<CommonParameters>]
``` 

## Examples

```Powershell 
$output = Invoke-XrmSolutionPackager -SolutionFilePath "C:\Temp\contoso_core.zip" -Action Extract -FolderPath "C:\Sources\contoso_core";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Invoke-XrmSolutionPackager.md


