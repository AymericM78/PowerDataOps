
. ([System.IO.Path]::Combine($PSScriptRoot, "..", "_Internals", "CryptoManager.ps1"))

<#
    .SYNOPSIS
    Export instances collection to XML file with connection strings to XrmToolBox connection file.

    .DESCRIPTION
    Populate XrmToolbox connections with available instance for given user.
    The connection string of each instance is built from XrmConnection, with its password or client secret encrypted as XrmToolBox reads it.
    Beyond 10 instances and without InstanceNames, the instances are chosen in a grid on an interactive Windows session; elsewhere they are all exported.

    .PARAMETER XrmConnection
    Connection whose instances and credentials are exported. (Default: the current connection, $Global:XrmContext.CurrentConnection)

    .PARAMETER Name
    XTB connection name.
    
    .PARAMETER OverrideConnectionStringFormat
    Provide the ConnectionString template in order to access to instances with different credentials.

    .PARAMETER XtbConnectionPath
    XTB connections folder path. A relative path is read from the PowerShell location. (Default: MscrmTools\XrmToolBox\Connections in APPDATA)

    .PARAMETER InstanceNames
    Domain names of the instances to export (contoso-dev => contoso-dev.crm.dynamics.com). (Default: all the instances)

    .OUTPUTS
    System.Void. The connection file <Name>.xml is written in XtbConnectionPath and added to MscrmTools.ConnectionsList.xml when no connection file of this name is listed there yet.

    .EXAMPLE
    Connect-XrmAdmin -UserName "user@contoso.fake" -Password $password;
    Export-XrmConnectionToXrmToolBox -Name "Contoso"

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Export-XrmConnectionToXrmToolBox.md

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/samples/XrmToolBox%20Connection%20Provisionning.md
#>
function Export-XrmConnectionToXrmToolBox {
    [CmdletBinding()]
    [OutputType([System.Void])]
    param
    (
        [Parameter(Mandatory = $false, ValueFromPipeline = $True)]
        [Object]
        $XrmConnection = $Global:XrmContext.CurrentConnection,
        
        [Parameter(Mandatory = $true)]
        [String]
        $Name,

        [Parameter(Mandatory = $false)]
        [String]
        $OverrideConnectionStringFormat = "",

        [Parameter(Mandatory = $false)]
        [String]
        $XtbConnectionPath = [System.IO.Path]::Combine((Get-XrmAppDataPathInternal), "MscrmTools", "XrmToolBox", "Connections"),

        [Parameter(Mandatory = $false)]
        [String[]]
        $InstanceNames
    )
    begin {   
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew(); 
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters); 
    }    
    process {
        # Relative to the PowerShell location, not to the folder of the process (M25)
        if ($XtbConnectionPath) { $XtbConnectionPath = Resolve-XrmPathInternal -Path $XtbConnectionPath; }
        
        $filePath = [System.IO.Path]::Combine($XtbConnectionPath, "$($Name).xml");
        $xtbConnectionFilePath = [System.IO.Path]::Combine($XtbConnectionPath, "MscrmTools.ConnectionsList.xml");
        if (-not (Test-Path -LiteralPath $xtbConnectionFilePath)) {
            throw "XrmToolBox connection list '$xtbConnectionFilePath' not found: start XrmToolBox once, or give the folder of its connections in XtbConnectionPath.";
        }

        $instances = @(Get-XrmInstances | Where-Object { $_.Url });
        if ($InstanceNames) {
            $instances = @($instances | Where-Object { $InstanceNames -contains $_.Name });
        }
        elseif ($instances.Count -gt 10) {
            # The grid needs Windows and an interactive session: elsewhere every instance is exported (M44)
            $isWindowsPlatform = [System.Environment]::OSVersion.Platform -eq [System.PlatformID]::Win32NT;
            if ($isWindowsPlatform -and -not (Get-XrmNonInteractiveReasonInternal)) {
                $instances = @($instances | Out-GridView -OutputMode Multiple -Title "Instances to export to XrmToolBox");
            }
        }

        # Secrets given encrypted (Connect-XrmAdmin -IsEncrypted) are already encrypted by Out-XrmConnectionString
        $isEncrypted = ($Global:XrmContext -and $Global:XrmContext.IsEncrypted);

        # Written by an XmlWriter: values are escaped ('&' or '<' in a display name broke the file, M7)
        $settings = [System.Xml.XmlWriterSettings]::new();
        $settings.Indent = $true;
        $settings.Encoding = [System.Text.UTF8Encoding]::new($false);
        $writer = [System.Xml.XmlWriter]::Create($filePath, $settings);
        try {
            $writer.WriteStartDocument();
            $writer.WriteStartElement("CrmConnections");
            $writer.WriteElementString("ByPassProxyOnLocal", "false");
            $writer.WriteStartElement("Connections");
            foreach ($instance in $instances) {
                $url = $instance.Url.TrimEnd('/');
                # Credentials of XrmConnection: the type of authentication was read on the current connection, the secrets on XrmConnection (M44)
                if ($XrmConnection -and $XrmConnection.AuthType) {
                    $instance.ParentConnection = $XrmConnection;
                }
                $parameters = ConvertTo-XrmConnectionStringMapInternal -RawConnectionString ($instance | Out-XrmConnectionString);
                if (-not $isEncrypted) {
                    # Each secret is replaced in its own key: Replace() on the whole string also changed the URL when it contained the secret (M7)
                    foreach ($secretKey in @("password", "clientsecret", "secret")) {
                        if ($parameters.Contains($secretKey) -and -not [string]::IsNullOrEmpty($parameters[$secretKey].Value)) {
                            $parameters[$secretKey].Value = Protect-XrmToolBoxPassword -Password $parameters[$secretKey].Value;
                        }
                    }
                }
                $connectionString = ConvertFrom-XrmConnectionStringMapInternal -Parameters $parameters;

                $writer.WriteStartElement("ConnectionDetail");
                $writer.WriteElementString("ConnectionString", $connectionString);
                $writer.WriteElementString("UseConnectionString", "true");
                $writer.WriteElementString("WebApplicationUrl", $url);
                $writer.WriteElementString("AuthType", "OnlineFederation");
                $writer.WriteElementString("ConnectionId", [string](New-Guid));
                $writer.WriteElementString("ConnectionName", "$Name - $($instance.DisplayName)");
                $writer.WriteElementString("ServerName", $url.Replace("https://", ""));
                $writer.WriteElementString("ServerPort", "443");
                $writer.WriteElementString("OriginalUrl", $url);
                $writer.WriteElementString("Organization", [string]$instance.UniqueName);
                # Domain name of the instance: $organization was never defined, the element was always empty (M44)
                $writer.WriteElementString("OrganizationUrlName", [string]$instance.Name);
                $writer.WriteElementString("OrganizationServiceUrl", "$url/XRMServices/2011/Organization.svc");
                $writer.WriteElementString("OrganizationDataServiceUrl", "$url/XRMServices/2011/OrganizationData.svc");
                $writer.WriteStartElement("EnvironmentHighlightingInfo");
                $writer.WriteElementString("Color", [string]::Format("#{0:X6}", [Random]::new().Next(0x1000000)));
                $writer.WriteElementString("Text", [string]$instance.DisplayName);
                $writer.WriteElementString("TextColor", "#000000");
                $writer.WriteEndElement();
                $writer.WriteEndElement();
            }
            $writer.WriteEndElement();
            $writer.WriteElementString("IsReadOnly", "false");
            $writer.WriteElementString("Name", $Name);
            $writer.WriteElementString("UseCustomProxy", "false");
            $writer.WriteElementString("UseDefaultCredentials", "false");
            $writer.WriteElementString("UseInternetExplorerProxy", "false");
            $writer.WriteElementString("UseMruDisplay", "false");
            $writer.WriteEndElement();
            $writer.WriteEndDocument();
        }
        finally {
            $writer.Dispose();
        }

        # Add new connection file to XrmToolBox
        $xtbContent = [System.Xml.XmlDocument]::new();
        $xtbContent.Load($xtbConnectionFilePath);
        $filesNode = $xtbContent.SelectSingleNode("/ConnectionsList/Files");
        if (-not $filesNode) {
            throw "XrmToolBox connection list '$xtbConnectionFilePath' has no Files element.";
        }
        foreach ($connectionFile in $filesNode.SelectNodes("ConnectionFile")) {
            $existingName = $connectionFile.SelectSingleNode("Name");
            if ($existingName -and $existingName.InnerText -eq $Name) {
                return;
            }
        }
        $connectionFileNode = $xtbContent.CreateElement("ConnectionFile");
        foreach ($item in @(@("LastUsed", (Get-Date -Format "o")), @("Name", $Name), @("Path", $filePath))) {
            $element = $xtbContent.CreateElement($item[0]);
            $element.InnerText = $item[1];
            $connectionFileNode.AppendChild($element) | Out-Null;
        }
        $filesNode.AppendChild($connectionFileNode) | Out-Null;
        $xtbContent.Save($xtbConnectionFilePath);
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }    
}

Export-ModuleMember -Function Export-XrmConnectionToXrmToolBox -Alias *;