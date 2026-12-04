<#
    .SYNOPSIS
    Retrieve region names.

    .DESCRIPTION
    Get available datacenter regions.

    .OUTPUTS
    System.String. One region name per item (unitedstates, europe, france...), as completed for Add-XrmInstance -Location.

    .EXAMPLE
    $regions = Get-XrmRegions;

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmRegions.md
#>
function Get-XrmRegions {
    [CmdletBinding()]
    [OutputType([String])]
    param
    (
    )
    begin {  
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew(); 
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters); 
    }    
    process {
        $regions = @();
        $regions += "unitedstates";
        $regions += "europe";
        $regions += "asia";
        $regions += "australia";
        $regions += "india";
        $regions += "japan";
        $regions += "canada";
        $regions += "unitedkingdom";
        $regions += "unitedstatesfirstrelease";
        $regions += "southamerica";
        $regions += "france";
        $regions += "switzerland";
        $regions;
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }
}

Export-ModuleMember -Function Get-XrmRegions -Alias *;