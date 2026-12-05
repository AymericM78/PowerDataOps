<#
    .SYNOPSIS
    Import XrmToolBox connection from file.

    .DESCRIPTION
    Populate XrmToolbox connection object from XML file.

    .PARAMETER FilePath
    XTB connections file path (.xml). A relative path is read from the PowerShell location.

    .OUTPUTS
    PSCustomObject. The connection (see New-XrmConnection) with its Name, FilePath and Instances (Name, Url, UniqueName, ConnectionString, ParentConnection).

    .EXAMPLE
    $connection = Import-XrmConnection -FilePath "C:\Temp\XrmToolBox\Connections\Contoso.xml";
    $connection.Instances | Select-Object -Property Name, Url;

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Import-XrmConnection.md
#>
function Import-XrmConnection {
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $true)]
        [String]
        [ValidateScript( { Test-Path $_ })]
        $FilePath
    )
    begin {   
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew(); 
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters); 
    }    
    process {
        # Relative to the PowerShell location, not to the folder of the process (M25)
        if ($FilePath) { $FilePath = Resolve-XrmPathInternal -Path $FilePath; }
        $connectionXml = [xml] [IO.File]::ReadAllText($FilePath);

        $connection = New-XrmConnection;
        $connection.Name = $connectionXml.CrmConnections.Name;
        # Not a property of New-XrmConnection since 1.0.0.108: "$connection.FilePath = " raised an error, fatal inside a try
        $connection | Add-Member -MemberType NoteProperty -Name "FilePath" -Value $FilePath -Force;
        $connection.Instances = @();
        foreach ($connectionDetail in $connectionXml.CrmConnections.Connections.ConnectionDetail) {
            $instance = New-XrmInstance;
            $instance.ParentConnection = $connection;
            $instance.Url = $connectionDetail.WebApplicationUrl;
            $instance.Name = $connectionDetail.ConnectionName;
            $instance.UniqueName = $connectionDetail.OrganizationUrlName;
            $instance.ConnectionString = $connectionDetail.ConnectionString;
            $connection.Instances += $instance;
        }
        $connection;
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }    
}

Export-ModuleMember -Function Import-XrmConnection -Alias *;