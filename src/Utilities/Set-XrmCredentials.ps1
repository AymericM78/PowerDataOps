<#
    .SYNOPSIS
    Initialize PSCredential object.

    .DESCRIPTION
    Create PSCredential from given login and password.

    .PARAMETER Login
    Username.

    .PARAMETER Password
    Password value in plain text.

    .OUTPUTS
    System.Management.Automation.PSCredential. The credentials.

    .EXAMPLE
    $credentials = Set-XrmCredentials -Login "admin@contoso.onmicrosoft.com" -Password $password;

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Set-XrmCredentials.md
#>
function Set-XrmCredentials {
    [CmdletBinding()]
    [OutputType([System.Management.Automation.PSCredential])]
    param
    (
        [Parameter(Mandatory = $true)]
        [String]
        $Login,

        [Parameter(Mandatory = $true)]
        [String]
        $Password
    )
    begin {  
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew(); 
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters); 
    }    
    process {
        $securePassword = ConvertTo-SecureString -String $Password -AsPlainText -Force;
        $credentials = New-Object System.Management.Automation.PSCredential($Login, $securePassword);
        $credentials;
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }
}

Export-ModuleMember -Function Set-XrmCredentials -Alias *;