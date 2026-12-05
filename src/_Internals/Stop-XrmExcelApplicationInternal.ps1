<#
    .SYNOPSIS
    Close an Excel application started by COM automation, and its process.

    .DESCRIPTION
    Quit Excel without prompt, release the COM objects given, then stop EXCEL.EXE when it is still running 5 seconds later.
    The process is found from the window handle of the application (GetWindowThreadProcessId): Process.MainWindowHandle is 0 for a hidden Excel,
    so the process was never found and EXCEL.EXE stayed in memory after each call (M33).

    .PARAMETER Application
    Excel.Application COM object.

    .PARAMETER ComObjects
    Other COM objects to release first (range, sheet, workbook).
#>
function Stop-XrmExcelApplicationInternal {
    param(
        [Parameter(Mandatory = $false)]
        [object]
        $Application,

        [Parameter(Mandatory = $false)]
        [object[]]
        $ComObjects = @()
    )

    if ($null -eq $Application) {
        return;
    }
    $processId = [uint32]0;
    try {
        if (-not ('PowerDataOpsUser32' -as [type])) {
            Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class PowerDataOpsUser32 {
    [DllImport("user32.dll")]
    public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint processId);
}
"@;
        }
        [void][PowerDataOpsUser32]::GetWindowThreadProcessId([IntPtr][long]$Application.Hwnd, [ref]$processId);
    }
    catch {
        Write-Verbose "Excel process not found: $($_.Exception.Message)";
    }

    try {
        # $false, not 'False': a non-empty string is $true for COM
        $Application.DisplayAlerts = $false;
        $Application.Quit();
    }
    catch {
        Write-Verbose "Excel did not quit: $($_.Exception.Message)";
    }
    foreach ($comObject in @($ComObjects) + @($Application)) {
        if ($null -ne $comObject -and [System.Runtime.InteropServices.Marshal]::IsComObject($comObject)) {
            try {
                [void][System.Runtime.InteropServices.Marshal]::FinalReleaseComObject($comObject);
            }
            catch {
                Write-Verbose "COM object not released: $($_.Exception.Message)";
            }
        }
    }
    [GC]::Collect();
    [GC]::WaitForPendingFinalizers();
    [GC]::Collect();

    if ($processId -gt 0) {
        $process = Get-Process -Id $processId -ErrorAction SilentlyContinue;
        if ($process -and $process.ProcessName -eq "EXCEL" -and -not $process.WaitForExit(5000)) {
            Stop-Process -Id $processId -Force -ErrorAction SilentlyContinue -WhatIf:$false;
        }
    }
}
