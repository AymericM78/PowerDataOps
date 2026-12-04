<#
    .SYNOPSIS
    Enable or disable admin mode on given instance

    .DESCRIPTION
    Administration mode will prevent users to access to instance.

    .PARAMETER InstanceDomainName
    Instance domain name (myinstance => myinstance.crm.dynamics1.com)

    .PARAMETER Mode
    Admin mode (Normal : users can access / AdminOnly : Only admins can access)

    .OUTPUTS
    System.Void.

    .EXAMPLE
    $xrmClient = New-XrmClient -ConnectionString $connectionString;
    Connect-XrmAdmin;
    Set-XrmInstanceMode -InstanceDomainName "contoso-uat" -Mode AdminOnly;
    $xrmClient | Import-XrmSolution -SolutionUniqueName "contoso_core" -SolutionFilePath "C:\drop\contoso_core_managed.zip";
    Set-XrmInstanceMode -InstanceDomainName "contoso-uat" -Mode Normal;

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Set-XrmInstanceMode.md
#>
function Set-XrmInstanceMode {
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = "Low")]
    [OutputType([System.Void])]
    param
    (
        [Parameter(Mandatory, ValueFromPipeline)]
        [String]
        $InstanceDomainName,

        [Parameter(Mandatory = $true)]
        [ValidateSet("Normal", "AdminOnly")]
        [string]
        $Mode
    )
    begin {   
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew(); 
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters); 
        Assert-XrmAdminConnected;
    }    
    process {    
        $instance = Get-XrmInstance -Name $InstanceDomainName;
        
        $runtimeState = "Enabled";
        switch ($Mode) {
            "Normal" { $runtimeState = "Enabled" }
            "AdminOnly" { $runtimeState = "AdminMode" }
        }

        if (-not $PSCmdlet.ShouldProcess($instance.Id, "Set environment mode")) { return; }
        $response = Set-AdminPowerAppEnvironmentRuntimeState -EnvironmentName $instance.Id -RuntimeState $runtimeState -WaitUntilFinished $true;
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }    
}

Export-ModuleMember -Function Set-XrmInstanceMode -Alias *;