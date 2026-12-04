<#
    .SYNOPSIS
    Retrieve instances collection.

    .DESCRIPTION
    Get Microsoft Dataverse instance object collection according to current user rights.
    Requires Connect-XrmAdmin: the environments are read through the Power Apps admin connection.

    .OUTPUTS
    PSCustomObject[]. Instance objects (see New-XrmInstance) sorted by display name, each with the connection string built from the current connection.

    .EXAMPLE
    Connect-XrmAdmin -TenantId $tenantId -ApplicationId $applicationId -ClientSecret $clientSecret;
    $instances = Get-XrmInstances;
    $sandboxes = $instances | Where-Object -Property "Sku" -EQ -Value "Sandbox";

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmInstances.md
#>
function Get-XrmInstances {
    [CmdletBinding()]
    [OutputType([PSCustomObject[]])]
    param
    (        
    )
    begin {   
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew(); 
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters);        
    }    
    process {
        
        $xrmInstances = @();

        Import-XrmPowerAppsAdminModuleInternal;
        if (-not $Global:XrmContext.IsAdminConnected) {
            throw "You are not connected! Please use Connect-XrmAdmin command before."
        }

        if ($Global:XrmContext.IsAdminConnected) {
            $environments = Get-AdminPowerAppEnvironment;
            $environments | ForEach-Object {          
                $internalProperties = $_.Internal.properties;
                $metadata = $_.Internal.properties.linkedEnvironmentMetadata;

                $xrmInstance = New-XrmInstance; 
                $xrmInstance.Id = $_.EnvironmentName;
                $xrmInstance.Name = $metadata.domainName;
                $xrmInstance.UniqueName = $metadata.uniqueName;
                $xrmInstance.DisplayName = $_.DisplayName;
                $url = $metadata.instanceUrl;
                if ($url) {
                    $xrmInstance.Url = $url.TrimEnd('/');
                }
                $xrmInstance.ApiUrl = $metadata.instanceApiUrl;
                $xrmInstance.Location = $_.Location;
                $xrmInstance.DataCenter = $internalProperties.azureRegionHint;
                $xrmInstance.Sku = $internalProperties.environmentSku;
                $xrmInstance.Type = $metadata.type;
                $xrmInstance.Version = $metadata.version;
                $xrmInstance.BaseLanguage = $metadata.baseLanguage;
                $xrmInstance.State = $metadata.instanceState;
                $xrmInstance.CreationTemplates = $metadata.creationTemplates;
                $xrmInstance.ParentConnection = $null;

                $xrmInstance.ConnectionString = $xrmInstance | Out-XrmConnectionString;
                $xrmInstances += $xrmInstance;
            }            
        }
        $xrmInstances | Sort-Object -Property DisplayName;
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }    
}

Export-ModuleMember -Function Get-XrmInstances -Alias *;