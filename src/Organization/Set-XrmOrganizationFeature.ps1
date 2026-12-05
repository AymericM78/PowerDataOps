<#
    .SYNOPSIS
    Set Organization Feature.

    .DESCRIPTION
    Define specific feature for default organization (see : Get-XrmOrganization)
    The featureset column is written again with the current features and the given one, added or replaced. Nothing is updated when the feature already has this value.

    .PARAMETER XrmClient
    Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)

    .PARAMETER Name
    Feature name to set.

    .PARAMETER Value
    Feature value to set.

    .OUTPUTS
    System.Void. The organization is updated.

    .EXAMPLE
    Set-XrmOrganizationFeature -XrmClient $xrmClient -Name $featureName -Value "true";

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Set-XrmOrganizationFeature.md
#>
function Set-XrmOrganizationFeature {
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([System.Void])]
    param
    (
        [Parameter(Mandatory = $false, ValueFromPipeline)]
        [Microsoft.PowerPlatform.Dataverse.Client.ServiceClient]
        $XrmClient = $Global:XrmClient,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [String]
        $Name,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [String]
        $Value
    )
    begin {   
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew(); 
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters); 
    }    
    process {
        $features = $XrmClient | Get-XrmOrganizationFeatures;

        $featuresXml = "<features>";
        foreach ($featureKey in $features.Keys) {
            if ($featureKey -eq $Name) {
                if ($features[$featureKey] -eq $Value) {
                    return;
                }
                continue;
            }
            $featureValue = $features[$featureKey];

            $featuresXml += '<feature xmlns:i="http://www.w3.org/2001/XMLSchema-instance">';
            # Escaped: a value with < or & made the whole feature set invalid (B22)
            $featuresXml += "<name>$([System.Security.SecurityElement]::Escape([string]$featureKey))</name>";
            $featuresXml += "<value>$([System.Security.SecurityElement]::Escape([string]$featureValue))</value>";
            $featuresXml += '</feature>';
        }
        $featuresXml += '<feature xmlns:i="http://www.w3.org/2001/XMLSchema-instance">';
        $featuresXml += "<name>$([System.Security.SecurityElement]::Escape([string]$Name))</name>";
        $featuresXml += "<value>$([System.Security.SecurityElement]::Escape([string]$Value))</value>";
        $featuresXml += "</feature>";
        $featuresXml += "</features>";

        $currentOrganization = $XrmClient | Get-XrmOrganization -Columns "organizationid";
        $organizationUpdate = $currentOrganization.Record;
        $organizationUpdate | Set-XrmAttributeValue -Name "featureset" -Value $featuresXml | Out-Null;
        $XrmClient | Update-XrmRecord -Record $organizationUpdate;
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }    
}

Export-ModuleMember -Function Set-XrmOrganizationFeature -Alias *;