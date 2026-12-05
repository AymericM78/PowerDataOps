<#
    .SYNOPSIS
    Delete the execution logs older than a number of days.

    .DESCRIPTION
    Called once when the module loads, on the module's own log folder only (never on a -LogFilePath of Write-HostAndLog).
    Deletes the *.log files of that folder whose last write is older than RetentionDays days. A file that cannot be deleted
    (written by another session) is skipped. Never stops the module load: any error is written as verbose output.
    -WhatIf:$false: a script run as "pwsh script.ps1 -WhatIf" sets $WhatIfPreference globally (K02); this is the module's own plumbing.

    .PARAMETER FolderPath
    Folder holding the logs.

    .PARAMETER RetentionDays
    Number of days to keep, from the environment variable PDO_LOG_RETENTION_DAYS. Empty: 30. 0: nothing is deleted.
    A value that is not a whole number is ignored (30, with a warning).
#>
function Remove-XrmOldLogsInternal {
    param(
        [string]
        $FolderPath,

        [string]
        $RetentionDays
    )

    $days = 30;
    if (-not [string]::IsNullOrWhiteSpace($RetentionDays)) {
        $parsed = 0;
        if ([int]::TryParse($RetentionDays.Trim(), [ref]$parsed) -and $parsed -ge 0) {
            $days = $parsed;
        }
        else {
            Write-Warning "PowerDataOps: PDO_LOG_RETENTION_DAYS = '$RetentionDays' is not a number of days: logs older than 30 days are deleted.";
        }
    }
    if ($days -eq 0 -or [string]::IsNullOrWhiteSpace($FolderPath) -or -not [System.IO.Directory]::Exists($FolderPath)) {
        return;
    }

    try {
        $limit = (Get-Date).AddDays(-$days);
        $oldLogs = @(Get-ChildItem -LiteralPath $FolderPath -Filter "*.log" -File -ErrorAction Stop | Where-Object { $_.LastWriteTime -lt $limit });
        foreach ($oldLog in $oldLogs) {
            Remove-Item -LiteralPath $oldLog.FullName -Force -ErrorAction SilentlyContinue -WhatIf:$false;
        }
        Write-Verbose "PowerDataOps: $($oldLogs.Count) log(s) older than $days days deleted from '$FolderPath'.";
    }
    catch {
        Write-Verbose "PowerDataOps: old logs not deleted from '$FolderPath': $($_.Exception.Message)";
    }
}
