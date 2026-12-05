<#
    .SYNOPSIS
    Display message and output to file.

    .DESCRIPTION 
    Log given message to console with predefined color or level and output it to execution log.
    Execution log is created at module load and is kept in module temp folder.
    The logs of that folder older than 30 days are deleted when the module loads: set the environment variable PDO_LOG_RETENTION_DAYS before importing the module to keep them longer (number of days), or to 0 to keep them all. Logs written elsewhere with -LogFilePath are never deleted.
    In an Azure DevOps pipeline, a SUCCESS message is written as a section line (##[section]), WARN and FAIL as warnings and errors of the task (##vso[task.logissue]). Until 2.0.0.81 SUCCESS also sent ##vso[task.complete], which ends the task as succeeded.

    .PARAMETER Message
    Message to display and log.

    .PARAMETER ForegroundColor
    Specify color to display in console.
    
    .PARAMETER NoNewline
    Indicates if carriage return is added to current line. If no, following message will be display on same line. (default : false = add new line)
    
    .PARAMETER NoTimeStamp
    Indicates if time stamp should not be displayed in output. (Default : false = add time stamp)

    .PARAMETER Level
    Indicates  log verbosity level. (Default : INFO)
    Values : VERB, INFO, WARN, FAIL, SUCCESS

    .PARAMETER LogFilePath
    File to append the message to. (Default: the execution log of the session, $Global:LogFilePath)

    .OUTPUTS
    System.Void.

    .EXAMPLE
    Write-HostAndLog -Message "Import started" -Level INFO;

    .EXAMPLE
    Write-HostAndLog -Message "12 rows rejected" -Level WARN -LogFilePath ".\logs\import.log";

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Write-HostAndLog.md
#>
function Write-HostAndLog {
    [CmdletBinding()]
    [OutputType([System.Void])]
    param
    (        
        [Parameter(Mandatory = $true)]
        [String] 
        $Message,

        [Parameter(Mandatory = $False)]
        [ConsoleColor] $ForegroundColor,

        [Parameter(Mandatory = $False)]
        [switch] $NoNewline,

        [Parameter(Mandatory = $False)]
        [switch] $NoTimeStamp,		

        [Parameter(Mandatory = $False)]
        [ValidateSet("VERB", "INFO", "WARN", "FAIL", "SUCCESS")]
        [String] $Level = "INFO",

        [Parameter(Mandatory = $False)]
        [ValidateNotNullOrEmpty()]
        [String] $LogFilePath
    )
    begin {       
    }    
    process {
	
        if ($NoTimeStamp -eq $false) {
            $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss";
            $Message = "[$timestamp]`t$Message";
        }  
    
        if ($null -eq $ForegroundColor) {
            $ForegroundColor = [ConsoleColor]::White;
        }
        else {
            if ($ForegroundColor -eq [ConsoleColor]::Red) {
                $level = "FAIL";
            }
            elseif ($ForegroundColor -eq [ConsoleColor]::Green) {
                $level = "SUCCESS";
            }
            elseif ($ForegroundColor -eq [ConsoleColor]::Yellow) {
                $level = "WARN";
            }
        }
        $logMessage = "[$level] - $Message";    
        
        if ($NoNewline -eq $false) {
            $logMessage += [Environment]::NewLine;
        }
    
        $targetLogFilePath = $(if ($PSBoundParameters.ContainsKey('LogFilePath')) { $LogFilePath } else { $Global:LogFilePath });
        # -WhatIf:$false: the log of a dry run is written too ($WhatIfPreference may be set globally by "pwsh script.ps1 -WhatIf")
        # -NoNewline: the line end is in the message already; Out-File added a second one, an empty line after each entry (B26)
        $logMessage | Out-File -FilePath $targetLogFilePath -Encoding utf8 -Append -Force -NoNewline -WhatIf:$false;
        
        if ($level -eq "VERB") {
            Write-Verbose $Message;
        }
        elseif ($level -eq "INFO") {
            Write-Host $Message -ForegroundColor $ForegroundColor -NoNewline:$NoNewline;
        }
        elseif ($level -eq "SUCCESS") {
            if ($env:SYSTEM_TEAMPROJECT -and -not $NoNewline) {
                # Azure DevOps shows it in green; ##vso[task.complete] ended the task as succeeded at the first success message
                Write-Host "##[section]$Message";
            }
            else {
                Write-Host $Message -ForegroundColor $ForegroundColor -NoNewline:$NoNewline;
            }
        }
        elseif ($level -eq "WARN") {
            Write-Host $Message -ForegroundColor Yellow -NoNewline:$NoNewline;
            if ($env:SLACKURL) {
                Send-XrmSlackMessageInternal -Message "[$level] $Message";
            }
            if ($env:SYSTEM_TEAMPROJECT) {                
                Write-Host "##vso[task.LogIssue type=warning;] $Message";
            }
        }
        elseif ($level -eq "FAIL") {
            Write-Host $Message -ForegroundColor Red -NoNewline:$NoNewline;
            if ($env:SLACKURL) {
                Send-XrmSlackMessageInternal -Message "<!channel> [$level] $Message";
            }
            if ($env:SYSTEM_TEAMPROJECT) {                
                Write-Host "##vso[task.LogIssue type=error;] $Message";
            }
        }
    }
    end {
    }    
}

Export-ModuleMember -Function Write-HostAndLog -Alias *;
