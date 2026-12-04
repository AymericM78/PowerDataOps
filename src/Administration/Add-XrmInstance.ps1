<#
    .SYNOPSIS
    Create new Dataverse instance.

    .DESCRIPTION
    Provision new dataverse instance with database.

    .PARAMETER InstanceDisplayName
    Instance friendly name

    .PARAMETER InstanceDomainName
    Instance domain name for instance url (myinstance => myinstance.crm.dynamics1.com)

    .PARAMETER Location
    DataCenter region (France, EMEA, UK, ...)

    .PARAMETER Sku
    Instance type (sandbox or production)

    .PARAMETER CurrencyCodeName
    Name of currency (EUR, ...)
    
    .PARAMETER LanguageName
    Language name LCID (English = 1033, French = 1036, ...)

    .OUTPUTS
    PSCustomObject. The new environment, as returned by Get-AdminPowerAppEnvironment (EnvironmentName, DisplayName, Location, Internal...). An error is raised when the provisioning fails.

    .EXAMPLE
    Connect-XrmAdmin -TenantId $tenantId -ApplicationId $applicationId -ClientSecret $clientSecret;
    $environment = Add-XrmInstance -InstanceDisplayName "Contoso Dev" -InstanceDomainName "contoso-dev" -Location "france" -Sku Sandbox -CurrencyCodeName "EUR" -LanguageName "1036";

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Add-XrmInstance.md
#>
function Add-XrmInstance {
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = "Low")]
    [OutputType([PSCustomObject])]
    param
    (
        [Parameter(Mandatory)]
        [String]
        $InstanceDisplayName,

        [Parameter(Mandatory)]
        [String]
        $InstanceDomainName,

        [Parameter(Mandatory = $true)]
        [ArgumentCompleter( { Get-XrmRegions })]
        [String]
        $Location,

        [Parameter(Mandatory = $true)]
        [ValidateSet("Sandbox", "Production")]
        [String]
        $Sku,

        [Parameter(Mandatory = $true)]
        [ArgumentCompleter( { Import-XrmPowerAppsAdminModuleInternal; Get-AdminPowerAppCdsDatabaseCurrencies })]
        [String]
        $CurrencyCodeName,

        [Parameter(Mandatory = $true)]
        [ArgumentCompleter( { Import-XrmPowerAppsAdminModuleInternal; Get-AdminPowerAppCdsDatabaseLanguages })]
        [String]
        $LanguageName
    )
    begin {   
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew(); 
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters); 
        Assert-XrmAdminConnected;
    }    
    process {    
        if (-not $PSCmdlet.ShouldProcess($InstanceDisplayName, "Create environment")) { return; }
        $response = New-AdminPowerAppEnvironment -DisplayName $InstanceDisplayName -DomainName $InstanceDomainName -Location $Location -EnvironmentSku $Sku -CurrencyName $CurrencyCodeName -LanguageName $LanguageName -ProvisionDatabase -WaitUntilFinished $true;
        if ($response.Code) {
            throw "$($response.Error.code) : $($response.Error.message)";
        }
        $response;
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }    
}

Export-ModuleMember -Function Add-XrmInstance -Alias *;