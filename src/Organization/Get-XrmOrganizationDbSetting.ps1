<#
    .SYNOPSIS
    Get Organization setting.

    .DESCRIPTION
    Retrieve organization setting (orgdbsetting) from target instance.    

    .PARAMETER XrmClient
    Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)
    
    .PARAMETER Name
    Setting name to retrieve (e.g. EnableTDSEndpoint). (Default: all settings)

    .OUTPUTS
    System.String. With Name: the setting value as stored (e.g. "true"), $null when the setting is not defined. Without Name: System.Xml.XmlElement, the OrgSettings node, with one property per defined setting.

    .EXAMPLE
    $isTdsEndpointEnabled = (Get-XrmOrganizationDbSetting -XrmClient $xrmClient -Name "EnableTDSEndpoint") -eq "true";

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmOrganizationDbSetting.md
#>
function Get-XrmOrganizationDbSetting {
    [CmdletBinding()]
    [OutputType([String], [System.Xml.XmlElement])]
    param
    (
        [Parameter(Mandatory = $false, ValueFromPipeline)]
        [Microsoft.PowerPlatform.Dataverse.Client.ServiceClient]
        $XrmClient = $Global:XrmClient,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [String]
        $Name
    )
    begin {   
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew(); 
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters); 
    }    
    process {
        $organization = $XrmClient | Get-XrmOrganization -Columns "orgdborgsettings";
        $settingsXml = [xml] $organization.orgdborgsettings;
        if ($Name) {
            return $settingsXml.OrgSettings.$Name; 
        }
        $settingsXml.OrgSettings;
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }    
}

Export-ModuleMember -Function Get-XrmOrganizationDbSetting -Alias *;