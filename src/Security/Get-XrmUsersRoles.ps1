<#
    .SYNOPSIS
    Retrieve assigned security roles for all users.

    .DESCRIPTION
    Get all users with associated roles. This could help to determine unused roles or bad configurations.

    .PARAMETER XrmClient
    Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)

    .PARAMETER Columns
    Specify expected columns to retrieve. (Default : fullname, internalemailaddress)

    .PARAMETER Query
    Query used to select user records. Columns is then ignored. (Default: all users)

    .OUTPUTS
    PSCustomObject[]. One object per user and assigned role: UserName, RoleName, UserObject (user row) and RoleObject (role row).

    .EXAMPLE
    $xrmClient = New-XrmClient -ConnectionString $connectionString;
    $query = New-XrmQueryExpression -LogicalName "systemuser" -Columns "fullname" | Add-XrmQueryCondition -Field "isdisabled" -Condition Equal -Values $false;
    $usersRoles = $xrmClient | Get-XrmUsersRoles -Query $query;
    $usersRoles | Group-Object -Property RoleName | Sort-Object -Property Count;

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmUsersRoles.md
#>
function Get-XrmUsersRoles {
    [CmdletBinding()]
    [OutputType([PSCustomObject[]])]
    param
    (       
        [Parameter(Mandatory = $false, ValueFromPipeline)]
        [Microsoft.PowerPlatform.Dataverse.Client.ServiceClient]
        $XrmClient = $Global:XrmClient,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [String[]]
        $Columns = @("fullname", "internalemailaddress"),

                [Parameter(Mandatory = $false)]
        [Microsoft.Xrm.Sdk.Query.QueryBase]
        $Query
    )
    begin {
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters);       
    }    
    process {

        $queryUsers = New-XrmQueryExpression -LogicalName "systemuser" -Columns $Columns;
        if ($PSBoundParameters.Query) {
            $queryUsers = $Query;
        }
        $users = Get-XrmMultipleRecords -XrmClient $XrmClient -Query $queryUsers;

        # A list, not $Global:UsersRoles: the result stayed in the session and grew from one call to the next (B20)
        $usersRoles = [System.Collections.Generic.List[PSCustomObject]]::new();
        ForEach-ObjectWithProgress -Collection $users -OperationName "Retrieve user roles" -ScriptBlock {
            param($user)

            $userRoles = Get-XrmUserRoles -XrmClient $XrmClient -UserId $user.Id;
            $userRoles | ForEach-Object {
                $usersRoles.Add([pscustomobject]@{
                    UserName   = $user.fullname;
                    RoleName   = $_.name;
                    UserObject = $user
                    RoleObject = $_
                });
            }
        }
        $usersRoles;
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }    
}
Export-ModuleMember -Function Get-XrmUsersRoles -Alias *;