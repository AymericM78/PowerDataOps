<#
    .SYNOPSIS
    Connect to TDS endpoint.
    
    .DESCRIPTION
    Specify connection parameters to run SQL commands thru TDS Endpoint.
    The statement runs on the TDS endpoint of the instance with the access token of the connection. The TDS endpoint is read-only (SELECT) and must be enabled (see Enable-XrmTdsEndpoint).

    .PARAMETER XrmClient
    Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)

    .PARAMETER Command
    SQL Statement

    .PARAMETER IgnoreDbNull
    Leave out the columns whose value is NULL instead of returning them with a DBNull value. (Default: False)

    .PARAMETER AccessToken
    Access token for the environment, when the client has none to give (connected with AccessToken or AccessTokenProvider: CurrentAccessToken is empty). (Default: CurrentAccessToken of the client)

    .OUTPUTS
    PSCustomObject. One object per row, with one property per column, in the order of the statement.

    .EXAMPLE
    $accounts = Invoke-XrmSqlCommand -XrmClient $xrmClient -Command "SELECT TOP 10 name, revenue FROM account ORDER BY revenue DESC" -IgnoreDbNull;

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Invoke-XrmSqlCommand.md
#>
function Invoke-XrmSqlCommand {
    [CmdletBinding()]
    [OutputType([PSCustomObject[]])]
    param
    (
        [Parameter(Mandatory = $false, ValueFromPipeline)]
        [Microsoft.PowerPlatform.Dataverse.Client.ServiceClient]
        $XrmClient = $Global:XrmClient,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [String]
        $Command,

        [Parameter(Mandatory = $false)]
        [Switch]
        $IgnoreDbNull = $false,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [String]
        $AccessToken
    )
    begin {
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters);
    }
    process {
        # Checked here, on the client bound from the pipeline: the begin block checked $Global:XrmClient (M8, M45)
        if (-not $XrmClient) {
            throw "Not connected to Dataverse instance (New-XrmClient)";
        }
        $token = $(if ($AccessToken) { $AccessToken } else { $XrmClient.CurrentAccessToken });
        if ([string]::IsNullOrEmpty($token)) {
            throw "The client has no access token to give to the TDS endpoint (connected with an access token or a token provider): pass -AccessToken.";
        }
        Assert-XrmTdsEndpointEnabled -XrmClient $XrmClient;

        $sqlConnectionString = "server=$($XrmClient.ConnectedOrgUriActual.Host)";
        $connection = $null;
        $sqlCommand = $null;
        $reader = $null;
        $results = [System.Collections.Generic.List[PSCustomObject]]::new();
        try {
            $connection = New-Object System.Data.SqlClient.SqlConnection($sqlConnectionString);
            $connection.AccessToken = $token;
            $sqlCommand = New-Object System.Data.SqlClient.SqlCommand($Command, $connection);
            $connection.Open();
            $reader = $sqlCommand.ExecuteReader();
            while ($reader.Read()) {
                # Ordered: the columns keep the order of the statement
                $row = [ordered]@{};
                for ($i = 0; $i -lt $reader.FieldCount; $i++) {
                    $value = $reader.GetValue($i);
                    if ($IgnoreDbNull -and $value -eq [DBNull]::Value) {
                        continue;
                    }
                    $row[$reader.GetName($i)] = $value;
                }
                $results.Add([PSCustomObject]$row);
            }
        }
        finally {
            # The connection stayed open after an error (M8, M45)
            if ($reader) { $reader.Dispose(); }
            if ($sqlCommand) { $sqlCommand.Dispose(); }
            if ($connection) { $connection.Dispose(); }
        }

        $results;
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }
}

Export-ModuleMember -Function Invoke-XrmSqlCommand -Alias *;
