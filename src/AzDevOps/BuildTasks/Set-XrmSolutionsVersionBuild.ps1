<#
    .SYNOPSIS
    Run build action to upgrade solutions versions

    .DESCRIPTION
    This cmdlet is designed to be fully intergrated in Az DevOps pipeline.
    This cmdlet update solution version number.
    The version is checked before any change (four numbers at most, "X" needs a build Id), and so are the solutions: when one is missing, nothing is updated. A solution whose update fails does not stop the others; the task then raises an error naming them.

    .PARAMETER ConnectionString
    Target instance connection string, use variable 'ConnectionString' from associated variable group.

    .PARAMETER BuildId
    Unique ID for current build. (Default : Azure DevOps BuildId variable)

    .PARAMETER Version
    Version number format. Use variable 'Version' from associated variable group.
    And replace 'X' by BuildId or DateTime format (like 'yyyy.MM.dd.hh' by '2021.02.28.17').

    .PARAMETER Solutions
    Solution uniquenames to update, use variable 'Solutions' from associated variable group.

    .PARAMETER XrmClient
    Xrm connector initialized to target instance, used instead of ConnectionString. (Default: a connection opened with ConnectionString)

    .OUTPUTS
    System.String. The version set on the solutions (returned since 2.0.0.82); progress is written to the host and to the log.

    .EXAMPLE
    $version = Set-XrmSolutionsVersionBuild -ConnectionString $connectionString -Solutions "contoso_core,contoso_sales" -Version "2.0.yyMMdd.X" -BuildId "42";

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Set-XrmSolutionsVersionBuild.md
#>
function Set-XrmSolutionsVersionBuild {
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([System.String])]
    param
    (
        [Parameter(Mandatory = $false)]
        [String]
        $ConnectionString = $env:CONNECTIONSTRING,

        [Parameter(Mandatory = $false)]
        [String]
        $BuildId = $env:BUILD_BUILDID,

        [Parameter(Mandatory = $false)]
        [String]
        $Version = $env:VERSION,

        [Parameter(Mandatory = $false)]
        [String]
        $Solutions = $env:SOLUTIONS,

        [Parameter(Mandatory = $false)]
        [Microsoft.PowerPlatform.Dataverse.Client.ServiceClient]
        $XrmClient
    )
    begin {
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters);
    }
    process {
        Write-HostAndLog -Message " - Param : Build ID = $BuildId" -Level INFO;
        Write-HostAndLog -Message " - Param : Solutions = $Solutions" -Level INFO;
        Write-HostAndLog -Message " - Param : Expected version = $Version" -Level INFO;

        # Checked before any connection or change: an empty variable gave the current date as version
        if (-not $Version) {
            throw "No version: set -Version or the VERSION variable (for example 1.0.yyMMdd.X).";
        }
        if ($Version.Contains("X") -and -not $BuildId) {
            throw "Version '$Version' contains 'X' but there is no build Id: set -BuildId or the BUILD_BUILDID variable.";
        }
        $solutionList = @("$Solutions".Split(",") | ForEach-Object { $_.Trim() } | Where-Object { $_ });
        if ($solutionList.Count -eq 0) {
            throw "No solution to update: set -Solutions or the SOLUTIONS variable (unique names separated by commas).";
        }

        $expectedVersion = $Version;
        $Version = $Version.Replace("X", $BuildId);
        $Version = Get-Date -Format $Version;
        $parsedVersion = $null;
        if (-not [System.Version]::TryParse($Version, [ref] $parsedVersion)) {
            throw "Version '$Version' computed from '$expectedVersion' is not a version number (two to four numbers separated by dots).";
        }
        Write-HostAndLog -Message "Calculated version => $Version" -Level SUCCESS;

        if (-not $XrmClient) {
            $XrmClient = New-XrmClient -ConnectionString $ConnectionString;
        }

        # Every solution must exist before one is changed
        $query = New-XrmQueryExpression -LogicalName "solution" -Columns "uniquename";
        $query = $query | Add-XrmQueryCondition -Field "uniquename" -Condition In -Values $solutionList;
        $existingNames = @($XrmClient | Get-XrmMultipleRecords -Query $query -AsArray | ForEach-Object { $_.uniquename });
        $missingNames = @($solutionList | Where-Object { $existingNames -notcontains $_ });
        if ($missingNames.Count -gt 0) {
            throw "Solution(s) not found: $($missingNames -join ', '). No version was changed.";
        }

        $failures = [System.Collections.Generic.List[string]]::new();
        foreach ($solutionUniqueName in $solutionList) {
            try {
                $XrmClient | Set-XrmSolutionVersion -SolutionUniqueName $solutionUniqueName -Version $Version -ErrorAction Stop;
            }
            catch {
                Write-HostAndLog -Message "Unable to set version $Version on solution $($solutionUniqueName): $($_.Exception.Message)" -Level FAIL;
                $failures.Add("$($solutionUniqueName) ($($_.Exception.Message))");
            }
        }
        if ($failures.Count -gt 0) {
            throw "Version $Version not set on: $($failures -join ', ')";
        }
        $Version;
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }
}

Export-ModuleMember -Function Set-XrmSolutionsVersionBuild -Alias *;
