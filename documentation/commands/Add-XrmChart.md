# Command : `Add-XrmChart` 

## Description

**Create a new chart in Microsoft Dataverse.** : Create a new savedqueryvisualization record (system chart).

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
XrmClient|ServiceClient|named|false|$Global:XrmClient|Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
EntityLogicalName|String|named|true||Table / Entity logical name the chart belongs to.
Name|String|named|true||Chart display name.
Labels|Hashtable|named|true||Hashtable of language code to display name. Alternative to -Name. The stored 'name' is resolved from -LanguageCode (fallback: lowest language code), and every provided language is persisted as a real translation via SetLocLabels so each user sees the label in their own language. Example: @{ 1033 = "Revenue"; 1036 = "Chiffre d'affaires" }
LanguageCode|Int32|named|false|1033|Language of -Labels whose text is written in 'name' with the record (fallback: lowest language code). Default: 1033. The translations of -Labels are written next (SetLocLabels): once published, each user sees the text of their language. Until then, Get-XrmRecord returns the text of -LanguageCode after a create and the previous name after an update, and an unpublished read returns the text of the reading user's language. Read one language with Get-XrmLocalizedLabel.
DataDescription|String|named|true||Data description XML defining the chart data source.
PresentationDescription|String|named|true||Presentation description XML defining the chart visual.
Description|String|named|false||Chart description.
SolutionUniqueName|String|named|false||Unmanaged solution unique name. When provided, the created chart is automatically added to this solution.
WhatIf|SwitchParameter|named|false||
Confirm|SwitchParameter|named|false||

## Outputs
Microsoft.Xrm.Sdk.EntityReference. Reference to the created savedqueryvisualization record.

## Usage

```Powershell 
Add-XrmChart [-XrmClient <ServiceClient>] -EntityLogicalName <String> -Name <String> [-LanguageCode <Int32>] -DataDescription <String> -PresentationDescription <String> [-Description <String>] [-SolutionUniqueName <String>] [-WhatIf] [-Confirm] [<CommonParameters>]

Add-XrmChart [-XrmClient <ServiceClient>] -EntityLogicalName <String> -Labels <Hashtable> [-LanguageCode <Int32>] -DataDescription <String> -PresentationDescription <String> [-Description <String>] [-SolutionUniqueName <String>] [-WhatIf] [-Confirm] [<CommonParameters>]
``` 

## Examples

```Powershell 
$ref = Add-XrmChart -EntityLogicalName "account" -Name "Revenue Chart" -DataDescription $dataXml -PresentationDescription $presXml;
$ref = Add-XrmChart -EntityLogicalName "account" -Name "Revenue Chart" -DataDescription $dataXml -PresentationDescription $presXml -SolutionUniqueName "MySolution";
``` 


```Powershell 
$ref = Add-XrmChart -EntityLogicalName "account" -Labels @{ 1033 = "Revenue"; 1036 = "Chiffre d'affaires" } -LanguageCode 1036 -DataDescription $dataXml -PresentationDescription $presXml;
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Add-XrmChart.md


