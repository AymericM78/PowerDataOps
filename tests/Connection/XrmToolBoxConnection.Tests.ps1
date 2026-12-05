<#
    Integration Test: Import-XrmConnection, Get-XrmConnection
    Offline: XrmToolBox connection files written in a temporary folder, always given with -FilePath / -XtbConnectionPath
    (the user's XrmToolBox folder is never read). Get-XrmConnection sets $Global:XrmContext.CurrentConnection and CurrentInstance:
    both are saved first and put back at the end.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$xtbFolder = [System.IO.Path]::Combine([System.IO.Path]::GetTempPath(), (Get-TestName -Prefix "PdoXtb"));
New-Item -ItemType Directory -Path $xtbFolder -Force | Out-Null;
$xtbFullPath = (Get-Item -LiteralPath $xtbFolder).FullName;

# Connection file as XrmToolBox writes it (only the elements the module reads, and a few others)
function New-XtbConnectionFile {
    param([string]$FileName, [string]$Name, [object[]]$Details)
    $settings = [System.Xml.XmlWriterSettings]::new();
    $settings.Indent = $true;
    $path = [System.IO.Path]::Combine($xtbFullPath, $FileName);
    $writer = [System.Xml.XmlWriter]::Create($path, $settings);
    try {
        $writer.WriteStartDocument();
        $writer.WriteStartElement("CrmConnections");
        $writer.WriteElementString("ByPassProxyOnLocal", "false");
        $writer.WriteStartElement("Connections");
        foreach ($detail in $Details) {
            $writer.WriteStartElement("ConnectionDetail");
            $writer.WriteElementString("ConnectionString", $detail.ConnectionString);
            $writer.WriteElementString("UseConnectionString", "true");
            $writer.WriteElementString("WebApplicationUrl", $detail.Url);
            $writer.WriteElementString("ConnectionId", [string][Guid]::NewGuid());
            $writer.WriteElementString("ConnectionName", $detail.Name);
            $writer.WriteElementString("OrganizationUrlName", $detail.UniqueName);
            $writer.WriteEndElement();
        }
        $writer.WriteEndElement();
        $writer.WriteElementString("IsReadOnly", "false");
        $writer.WriteElementString("Name", $Name);
        $writer.WriteEndElement();
        $writer.WriteEndDocument();
    }
    finally {
        $writer.Dispose();
    }
    return $path;
}

$contosoDetails = @(
    [PSCustomObject]@{ Name = "Contoso - Dev"; Url = "https://contoso-dev.crm4.dynamics.com"; UniqueName = "contoso-dev"; ConnectionString = "AuthType=OAuth;Url=https://contoso-dev.crm4.dynamics.com;LoginPrompt=Auto" },
    [PSCustomObject]@{ Name = "Contoso - Prod"; Url = "https://contoso.crm4.dynamics.com"; UniqueName = "contoso"; ConnectionString = "AuthType=OAuth;Url=https://contoso.crm4.dynamics.com;LoginPrompt=Auto" }
);
$contosoPath = New-XtbConnectionFile -FileName "Contoso.xml" -Name "Contoso" -Details $contosoDetails;
$fabrikamPath = New-XtbConnectionFile -FileName "Fabrikam.xml" -Name "Fabrikam & Co" -Details @(
    [PSCustomObject]@{ Name = "Fabrikam <Test>"; Url = "https://fabrikam.crm12.dynamics.com"; UniqueName = "fabrikam"; ConnectionString = "AuthType=OAuth;Url=https://fabrikam.crm12.dynamics.com" }
);
$emptyPath = New-XtbConnectionFile -FileName "Empty.xml" -Name "Empty" -Details @();

$listPath = [System.IO.Path]::Combine($xtbFullPath, "MscrmTools.ConnectionsList.xml");
$listXml = [System.Xml.XmlDocument]::new();
$listXml.LoadXml('<?xml version="1.0" encoding="utf-8"?><ConnectionsList><Files /></ConnectionsList>');
foreach ($item in @(@("Contoso", $contosoPath), @("Fabrikam & Co", $fabrikamPath))) {
    $fileNode = $listXml.CreateElement("ConnectionFile");
    foreach ($pair in @(@("Name", $item[0]), @("Path", $item[1]))) {
        $element = $listXml.CreateElement($pair[0]);
        $element.InnerText = $pair[1];
        $fileNode.AppendChild($element) | Out-Null;
    }
    $listXml.SelectSingleNode("/ConnectionsList/Files").AppendChild($fileNode) | Out-Null;
}
$listXml.Save($listPath);

# A failing call must not end the file: its error is kept and shown by the assertions
function Invoke-Captured([scriptblock]$Command) {
    try {
        return [PSCustomObject]@{ Output = @(& $Command); Error = $null };
    }
    catch {
        return [PSCustomObject]@{ Output = @(); Error = $_.Exception.Message };
    }
}

# ============================================================
# Import-XrmConnection
# ============================================================
Write-Section "Import-XrmConnection";

$import = Invoke-Captured { Import-XrmConnection -FilePath $contosoPath };
$contoso = $import.Output | Select-Object -First 1;
Assert-Test "Connection read without error $($import.Error)" { $null -eq $import.Error -and $null -ne $contoso };
Assert-Test "Connection: name and file path" { $contoso.Name -eq "Contoso" -and $contoso.FilePath -eq $contosoPath };
$instances = @($contoso.Instances | Where-Object { $null -ne $_ });
Assert-Test "Two instances, in the order of the file" { $instances.Count -eq 2 -and $instances[0].Name -eq "Contoso - Dev" -and $instances[1].Name -eq "Contoso - Prod" };
Assert-Test "Instance: Url, UniqueName (OrganizationUrlName), ConnectionString" {
    $instances.Count -eq 2 -and $instances[1].Url -eq "https://contoso.crm4.dynamics.com" -and $instances[1].UniqueName -eq "contoso" -and $instances[1].ConnectionString -eq $contosoDetails[1].ConnectionString;
};
Assert-Test "Instance: ParentConnection is the connection" { $null -ne $contoso -and [object]::ReferenceEquals($instances[0].ParentConnection, $contoso) };

$import = Invoke-Captured { Import-XrmConnection -FilePath $fabrikamPath };
$fabrikam = $import.Output | Select-Object -First 1;
Assert-Test "Escaped characters read back ('&', '<'), one instance kept as a collection $($import.Error)" {
    $fabrikam.Name -eq "Fabrikam & Co" -and @($fabrikam.Instances).Count -eq 1 -and @($fabrikam.Instances)[0].Name -eq "Fabrikam <Test>";
};

$import = Invoke-Captured { Import-XrmConnection -FilePath $emptyPath };
$empty = $import.Output | Select-Object -First 1;
Assert-Test "Connection without instance: no instance $($import.Error)" { $null -ne $empty -and $empty.Name -eq "Empty" -and @($empty.Instances).Count -eq 0 };

Push-Location -LiteralPath $xtbFolder;
try {
    $import = Invoke-Captured { Import-XrmConnection -FilePath ([System.IO.Path]::Combine(".", "Contoso.xml")) };
}
finally {
    Pop-Location;
}
$relative = $import.Output | Select-Object -First 1;
Assert-Test "Relative path read from the PowerShell location, full path kept (M25) $($import.Error)" { $relative.Name -eq "Contoso" -and $relative.FilePath -eq $contosoPath };

$missingFileError = $null;
try { Import-XrmConnection -FilePath ([System.IO.Path]::Combine($xtbFullPath, "Missing.xml")) -ErrorAction Stop | Out-Null; } catch { $missingFileError = $_.Exception.Message; }
Assert-Test "Missing file: refused by the parameter validation" { $missingFileError -like "*FilePath*" };

# ============================================================
# Get-XrmConnection
# ============================================================
Write-Section "Get-XrmConnection";

$savedContext = $Global:XrmContext;
$savedConnection = $(if ($savedContext) { $savedContext.CurrentConnection } else { $null });
$savedInstance = $(if ($savedContext) { $savedContext.CurrentInstance } else { $null });
try {
    $call = Invoke-Captured { Get-XrmConnection -ListAvailable -XtbConnectionPath $xtbFolder };
    $available = $call.Output;
    Assert-Test "-ListAvailable: one object per listed connection file, with its Name ($(@($available | ForEach-Object { $_.Name }) -join ' / ')) $($call.Error)" {
        $available.Count -eq 2 -and $available[0].Name -eq "Contoso" -and $available[1].Name -eq "Fabrikam & Co" -and (@($available[0].PSObject.Properties.Name) -join ",") -eq "Name";
    };

    $call = Invoke-Captured { Get-XrmConnection -Name "Contoso" -XtbConnectionPath $xtbFolder };
    $selected = $call.Output | Select-Object -First 1;
    Assert-Test "-Name: the connection, which becomes the current connection $($call.Error)" {
        $call.Output.Count -eq 1 -and $selected.Name -eq "Contoso" -and @($selected.Instances).Count -eq 2 -and [object]::ReferenceEquals($Global:XrmContext.CurrentConnection, $selected);
    };

    $call = Invoke-Captured { Get-XrmConnection -Name "Contoso" -InstanceName "Contoso - Prod" -XtbConnectionPath $xtbFolder };
    $instance = $call.Output | Select-Object -First 1;
    Assert-Test "-InstanceName: the instance, which becomes the current instance $($call.Error)" {
        $call.Output.Count -eq 1 -and $instance.Name -eq "Contoso - Prod" -and $instance.Url -eq "https://contoso.crm4.dynamics.com" -and [object]::ReferenceEquals($Global:XrmContext.CurrentInstance, $instance) -and $Global:XrmContext.CurrentConnection.Name -eq "Contoso";
    };

    $call = Invoke-Captured { Get-XrmConnection -Name "Contoso" -ListAvailable -XtbConnectionPath $xtbFolder };
    $withInstances = $call.Output;
    Assert-Test "-Name -ListAvailable: the instances, then the connection $($call.Error)" {
        $withInstances.Count -eq 3 -and $withInstances[0].Name -eq "Contoso - Dev" -and $withInstances[1].Name -eq "Contoso - Prod" -and $withInstances[2].Name -eq "Contoso" -and $null -ne $withInstances[2].Instances;
    };

    Push-Location -LiteralPath ([System.IO.Path]::GetDirectoryName($xtbFullPath));
    try {
        $call = Invoke-Captured { Get-XrmConnection -Name "Fabrikam" -XtbConnectionPath ([System.IO.Path]::GetFileName($xtbFullPath)) };
    }
    finally {
        Pop-Location;
    }
    $relativeConnection = $call.Output | Select-Object -First 1;
    Assert-Test "Relative -XtbConnectionPath read from the PowerShell location (M25) $($call.Error)" { $relativeConnection.Name -eq "Fabrikam & Co" -and $relativeConnection.FilePath -eq $fabrikamPath };

    $unknownError = $null;
    try { Get-XrmConnection -Name "Unknown" -XtbConnectionPath $xtbFolder -ErrorAction Stop | Out-Null; } catch { $unknownError = $_.Exception.Message; }
    Assert-Test "Unknown connection name: error ($unknownError)" { $unknownError -like "*FilePath*" };

    $noListError = $null;
    $noListFolder = [System.IO.Path]::Combine($xtbFullPath, "nolist");
    New-Item -ItemType Directory -Path $noListFolder -Force | Out-Null;
    try { Get-XrmConnection -ListAvailable -XtbConnectionPath $noListFolder -ErrorAction Stop | Out-Null; } catch { $noListError = $_.Exception.Message; }
    Assert-Test "-ListAvailable without connection list: error ($noListError)" { $noListError -like "*MscrmTools.ConnectionsList.xml*" };
}
finally {
    $Global:XrmContext = $savedContext;
    if ($savedContext) {
        $Global:XrmContext.CurrentConnection = $savedConnection;
        $Global:XrmContext.CurrentInstance = $savedInstance;
    }
}
Assert-Test "Current connection and instance put back" {
    [object]::ReferenceEquals($Global:XrmContext, $savedContext) -and ($null -eq $savedContext -or ([object]::ReferenceEquals($Global:XrmContext.CurrentConnection, $savedConnection) -and [object]::ReferenceEquals($Global:XrmContext.CurrentInstance, $savedInstance)));
};

# ============================================================
# Cleanup
# ============================================================
Write-Section "Cleanup";
Remove-Item -LiteralPath $xtbFolder -Recurse -Force -ErrorAction SilentlyContinue;
Assert-Test "Temporary folder removed" { -not (Test-Path -LiteralPath $xtbFolder) };

Write-TestSummary;
