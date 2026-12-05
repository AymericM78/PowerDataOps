<#
    .SYNOPSIS
    Write Excel Sheet.

    .DESCRIPTION
    Push Microsoft Dataverse rows / entity records to Excel file on a specific sheet.
    A new workbook is created with the rows as a formatted table (header row from HeaderMappings), then saved to ExcelFilePath.
    Requires Windows and Microsoft Excel (COM automation).

    .PARAMETER ExcelFilePath
    Full path to Excel file. An existing file is replaced. A relative path is read from the PowerShell location.

    .PARAMETER SheetName
    Excel sheet name (cut to 31 characters). The table is named Table followed by the sheet name, its characters other than letters, digits and _ replaced by _.

    .PARAMETER Records
    Rows to write: rows as returned by Get-XrmMultipleRecords or Get-XrmRecord (values read from their Record entity), SDK entities (formatted value first: choice label, lookup name...),
    or other objects (values read from their properties).

    .PARAMETER HeaderMappings
    Ordered dictionary that maps each record column (attribute logicalname, the key) to its Excel column header (the value). Its order gives the order of the columns.

    .PARAMETER ColumnsSize
    Array that specify columns width, in column order.

    .PARAMETER TableStyle
    Specify table template name. (Default: TableStyleMedium15)
    More information : https://docs.devexpress.com/OfficeFileAPI/DevExpress.Spreadsheet.BuiltInTableStyleId

    .OUTPUTS
    System.Void. The workbook is saved to ExcelFilePath.

    .EXAMPLE
    $query = New-XrmQueryExpression -LogicalName "account" -Columns "name", "industrycode", "createdon";
    $accounts = Get-XrmMultipleRecords -XrmClient $xrmClient -Query $query;
    $headerMappings = [ordered]@{ "name" = "Account name"; "industrycode" = "Industry"; "createdon" = "Created on" };
    Write-XrmExcelSheet -ExcelFilePath "C:\Temp\Accounts.xlsx" -SheetName "Accounts" -Records $accounts -HeaderMappings $headerMappings -ColumnsSize 40, 25, 20;

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Write-XrmExcelSheet.md
#>
function Write-XrmExcelSheet {
    [CmdletBinding()]
    [OutputType([System.Void])]
    param
    (     
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [String]
        $ExcelFilePath,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [String]
        $SheetName,

        [Parameter(Mandatory = $true)]
        [PsObject[]]
        $Records,

        [Parameter(Mandatory = $true)]
        [System.Collections.Specialized.OrderedDictionary]
        $HeaderMappings,

        [Parameter(Mandatory = $false)]
        [int[]]
        $ColumnsSize = @(),

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [String]
        $TableStyle = "TableStyleMedium15"
    )
    begin {   
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew(); 
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters); 
    }    
    process {
        Assert-XrmWindowsInternal -Feature "Excel automation (COM)";
        # Relative to the PowerShell location, not to the folder of the process (M25)
        if ($ExcelFilePath) { $ExcelFilePath = Resolve-XrmPathInternal -Path $ExcelFilePath; }

        $workbook = $null;
        $sheet = $null;
        $sheetContentRange = $null;
        $listObject = $null;
        $excelApplication = New-Object -ComObject Excel.Application;
        try {
            $excelApplication.Visible = $false;
            $excelApplication.ScreenUpdating = $false;
            # $false, not 'False': a non-empty string is $true for COM (M33)
            $excelApplication.DisplayAlerts = $false;
            $workbook = $excelApplication.Workbooks.Add();

            Write-HostAndLog "Adding Excel Sheet '$SheetName' ..." -ForegroundColor Gray;
            $sheet = $workbook.Sheets.Add();
            if ($SheetName.Length -gt 31) {
                $SheetName = $SheetName.Remove(31);
            }
            $sheet.Name = $SheetName;
            Write-HostAndLog "Adding Excel Sheet '$SheetName' done!" -ForegroundColor Green;

            $rowCount = $Records.Count + 1;
            $columnCount = $HeaderMappings.Count;

            $excelData = [string[, ]]::new($rowCount, $columnCount);
            $rowNumber = 0;
            $columnNumber = 0;
            foreach ($headerMappingKey in $HeaderMappings.Keys) {
                $excelData[$rowNumber, $columnNumber] = [string]$HeaderMappings[$headerMappingKey];
                $columnNumber++;
            }

            $current = 0;
            $total = $Records.Count;
            foreach ($object in $Records) {
                $current++;
                Write-Progress -Activity "Provisioning Excel data" -Status "Processing record ...[$current/$total]" -PercentComplete (($current / $total) * 100) -Id 1051;

                $rowNumber++;
                $columnNumber = 0;

                # A row of Get-XrmMultipleRecords carries its entity in Record; an entity given directly gave $null for every column (M31)
                $record = $null;
                if ($object -is [Microsoft.Xrm.Sdk.Entity]) {
                    $record = $object;
                }
                elseif ($object.PSObject.Properties["Record"] -and $object.Record -is [Microsoft.Xrm.Sdk.Entity]) {
                    $record = $object.Record;
                }

                foreach ($headerMappingKey in $HeaderMappings.Keys) {
                    if ($record) {
                        if ($record.FormattedValues.ContainsKey($headerMappingKey)) {
                            $value = $record.FormattedValues[$headerMappingKey];
                        }
                        else {
                            $value = $record[$headerMappingKey];
                        }
                    }
                    elseif ($object -is [System.Collections.IDictionary]) {
                        $value = $object[$headerMappingKey];
                    }
                    else {
                        $property = $object.PSObject.Properties[$headerMappingKey];
                        $value = $(if ($property) { $property.Value } else { $null });
                    }
                    # SDK values without formatted value (entity built locally): their value, not their type name
                    if ($value -is [Microsoft.Xrm.Sdk.AliasedValue]) { $value = $value.Value; }
                    if ($value -is [Microsoft.Xrm.Sdk.OptionSetValue] -or $value -is [Microsoft.Xrm.Sdk.Money]) { $value = $value.Value; }
                    elseif ($value -is [Microsoft.Xrm.Sdk.EntityReference]) { $value = $(if ($value.Name) { $value.Name } else { $value.Id }); }
                    $excelData[$rowNumber, $columnNumber] = $value;
                    $columnNumber++;
                }
            }
            Write-Progress -Activity "Provisioning Excel data" -Id 1051 -Completed;

            # Push data to Excel
            Write-HostAndLog "Writing data to Excel ..." -ForegroundColor Gray;
            $startCell = $sheet.Cells[1, 1];
            $endCell = $sheet.Cells[($rowCount), $columnCount];
            $sheetContentRange = $sheet.Range($startCell, $endCell);
            $sheetContentRange.Value2 = $excelData;
            Write-HostAndLog "Writing data to Excel done!" -ForegroundColor Green;

            # Apply table format. A table name has letters, digits and _ only: "Table$SheetName" failed for a sheet name with a space (M31, B40)
            Write-HostAndLog "Formatting Excel table ..." -ForegroundColor Gray;
            $tableName = "Table" + ($SheetName -replace '[^A-Za-z0-9_]', '_');
            $xlSrcRange = 1;
            $xlYes = 1;
            $listObject = $sheet.ListObjects.Add($xlSrcRange, $sheetContentRange, [System.Type]::Missing, $xlYes, [System.Type]::Missing);
            $listObject.Name = $tableName;
            $listObject.TableStyle = $TableStyle;
            Write-HostAndLog "Formatting Excel table done!" -ForegroundColor Green;

            # Resize columns
            if ($ColumnsSize.Length -gt 0) {
                Write-HostAndLog "Resizing columns ..." -ForegroundColor Gray;
                for ($i = 0; $i -lt $ColumnsSize.Count; $i++) {
                    $sheet.Columns($i + 1).ColumnWidth = $ColumnsSize[$i];
                }
                Write-HostAndLog "Resizing columns done!" -ForegroundColor Green;
            }

            Write-HostAndLog "Saving Excel file to '$ExcelFilePath' ..." -ForegroundColor Gray;
            if (Test-Path -LiteralPath $ExcelFilePath) {
                Remove-Item -LiteralPath $ExcelFilePath -Force -WhatIf:$false;
            }
            $workbook.SaveAs($ExcelFilePath);
            Write-HostAndLog "Saving Excel file to '$ExcelFilePath' done!" -ForegroundColor Green;
        }
        finally {
            if ($null -ne $workbook) {
                try { $workbook.Close($false); } catch { Write-Verbose "Workbook not closed: $($_.Exception.Message)"; }
            }
            # EXCEL.EXE stayed in memory after each call (M33)
            Stop-XrmExcelApplicationInternal -Application $excelApplication -ComObjects @($listObject, $sheetContentRange, $sheet, $workbook);
        }
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }    
}

Export-ModuleMember -Function Write-XrmExcelSheet -Alias *;