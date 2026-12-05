<#
    .SYNOPSIS
    Set Organization Client Feature.

    .DESCRIPTION
    Define specific client feature for default organization (see : Get-XrmOrganization)
    The clientfeatureset column is written again with the current client features and the given one, added or replaced.

    .PARAMETER XrmClient
    Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)

    .PARAMETER Name
    Client feature name to set.

    .PARAMETER Value
    Client feature value to set.

    .OUTPUTS
    System.Void. The organization is updated.

    .EXAMPLE
    Set-XrmOrganizationClientFeature -XrmClient $xrmClient -Name $clientFeatureName -Value "true";
    $value = (Get-XrmOrganizationClientFeatures -XrmClient $xrmClient -Name $clientFeatureName)[$clientFeatureName];

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Set-XrmOrganizationClientFeature.md
#>
function Set-XrmOrganizationClientFeature {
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
        $features = $XrmClient | Get-XrmOrganizationClientFeatures;

        $featuresXml = "<clientfeatures>";
        foreach ($featureKey in $features.Keys) {
            if ($featureKey -eq $Name) {
                continue;
            }
            $featureValue = $features[$featureKey];

            $featuresXml += '<clientfeature xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-Instance">';
            # Escaped: a value with < or & made the whole feature set invalid (B22)
            $featuresXml += "<name>$([System.Security.SecurityElement]::Escape([string]$featureKey))</name>";
            $featuresXml += "<value>$([System.Security.SecurityElement]::Escape([string]$featureValue))</value>";
            $featuresXml += '</clientfeature>';
        }
        $featuresXml += '<clientfeature xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-Instance">';
        $featuresXml += "<name>$([System.Security.SecurityElement]::Escape([string]$Name))</name>";
        $featuresXml += "<value>$([System.Security.SecurityElement]::Escape([string]$Value))</value>";
        $featuresXml += '</clientfeature>';
        $featuresXml += "</clientfeatures>";

        $currentOrganization = $XrmClient | Get-XrmOrganization -Columns "organizationid";
        $organizationUpdate = $currentOrganization.Record;
        $organizationUpdate | Set-XrmAttributeValue -Name "clientfeatureset" -Value $featuresXml | Out-Null;
        $XrmClient | Update-XrmRecord -Record $organizationUpdate;
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }    
}

Export-ModuleMember -Function Set-XrmOrganizationClientFeature -Alias *;