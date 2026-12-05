<#
    Integration Test: Set-XrmOrganizationFeature, Set-XrmOrganizationClientFeature, Set-XrmOrganizationDbSetting (B22)
    The XML was built without escaping, and a database setting given in another case failed on a null node.
    Offline: the organization reads and the update are replaced by stand-ins in the module scope, nothing is written to the instance.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$module = Get-Module PowerDataOps;

function Invoke-WithStandIns {
    param([hashtable] $Organization, [scriptblock] $ScriptBlock)
    return & $module {
        param($client, $organization, $scriptBlock)
        $names = @("Get-XrmOrganization", "Get-XrmOrganizationFeatures", "Get-XrmOrganizationClientFeatures", "Update-XrmRecord");
        $originals = @{};
        foreach ($name in $names) { $originals[$name] = (Get-Item -Path "function:script:$name").ScriptBlock; }
        $script:pdoOrganization = $organization;
        $script:pdoUpdates = [System.Collections.Generic.List[object]]::new();
        try {
            Set-Item -Path function:script:Get-XrmOrganization -Value {
                $entity = [Microsoft.Xrm.Sdk.Entity]::new("organization", [Guid]"11111111-1111-1111-1111-111111111111");
                $entity["orgdborgsettings"] = $script:pdoOrganization.orgdborgsettings;
                [PSCustomObject]@{ Id = $entity.Id; Record = $entity; orgdborgsettings = $script:pdoOrganization.orgdborgsettings };
            };
            Set-Item -Path function:script:Get-XrmOrganizationFeatures -Value { $script:pdoOrganization.Features };
            Set-Item -Path function:script:Get-XrmOrganizationClientFeatures -Value { $script:pdoOrganization.ClientFeatures };
            Set-Item -Path function:script:Update-XrmRecord -Value { param([Parameter(ValueFromPipeline)] $XrmClient, $Record) $script:pdoUpdates.Add($Record); };
            & $scriptBlock $client | Out-Null;
            return , $script:pdoUpdates.ToArray();
        }
        finally {
            foreach ($name in $names) { Set-Item -Path "function:script:$name" -Value $originals[$name]; }
        }
    } $Global:XrmClient $Organization $ScriptBlock;
}

Write-Section "Set-XrmOrganizationFeature: escaped XML";
$updates = Invoke-WithStandIns -Organization @{ Features = [ordered]@{ "FCB.Existing" = "a<b & c" } } -ScriptBlock {
    param($client) Set-XrmOrganizationFeature -XrmClient $client -Name "FCB.Pdo" -Value "x>y & z";
};
$featureXml = $updates[0]["featureset"];
$parsed = $null;
try { $parsed = [xml]$featureXml; } catch { }
Assert-Test "Feature set is valid XML" { $null -ne $parsed };
Assert-Test "Values kept with their characters" {
    $values = @{}; $parsed.features.feature | ForEach-Object { $values[$_.name] = $_.value; };
    $values["FCB.Existing"] -eq "a<b & c" -and $values["FCB.Pdo"] -eq "x>y & z";
};

Write-Section "Set-XrmOrganizationClientFeature: escaped XML";
$updates = Invoke-WithStandIns -Organization @{ ClientFeatures = [ordered]@{ "Existing" = "<on>" } } -ScriptBlock {
    param($client) Set-XrmOrganizationClientFeature -XrmClient $client -Name "Pdo&Feature" -Value "1";
};
$parsed = $null;
try { $parsed = [xml]$updates[0]["clientfeatureset"]; } catch { }
Assert-Test "Client feature set is valid XML, values kept" {
    $null -ne $parsed -and @($parsed.clientfeatures.clientfeature | Where-Object { $_.name -eq "Pdo&Feature" -and $_.value -eq "1" }).Count -eq 1 -and @($parsed.clientfeatures.clientfeature | Where-Object { $_.value -eq "<on>" }).Count -eq 1;
};

Write-Section "Set-XrmOrganizationDbSetting";
$settings = "<OrgSettings><MaxUploadFileSize>5</MaxUploadFileSize><Other>x</Other></OrgSettings>";
$updates = Invoke-WithStandIns -Organization @{ orgdborgsettings = $settings } -ScriptBlock {
    param($client) Set-XrmOrganizationDbSetting -XrmClient $client -Name "maxuploadfilesize" -Value "10";
};
[xml]$written = $updates[0]["orgdborgsettings"];
Assert-Test "Setting given in another case: the stored one updated (failed on a null node)" {
    $written.OrgSettings.MaxUploadFileSize -eq "10" -and @($written.OrgSettings.ChildNodes).Count -eq 2;
};
$updates = Invoke-WithStandIns -Organization @{ orgdborgsettings = $settings } -ScriptBlock {
    param($client) Set-XrmOrganizationDbSetting -XrmClient $client -Name "PdoSetting" -Value "a<b";
};
[xml]$written = $updates[0]["orgdborgsettings"];
Assert-Test "New setting added, value escaped" { $written.OrgSettings.PdoSetting -eq "a<b" -and $written.OrgSettings.Other -eq "x" };
$updates = Invoke-WithStandIns -Organization @{ orgdborgsettings = "" } -ScriptBlock {
    param($client) Set-XrmOrganizationDbSetting -XrmClient $client -Name "PdoSetting" -Value "1";
};
[xml]$written = $updates[0]["orgdborgsettings"];
Assert-Test "No settings yet: OrgSettings created" { $written.OrgSettings.PdoSetting -eq "1" };

Write-Section "Stand-ins removed";
Assert-Test "Get-XrmOrganization reads the instance again" { (Get-XrmOrganization -XrmClient $Global:XrmClient -Columns "name").Id -ne [Guid]"11111111-1111-1111-1111-111111111111" };

Write-TestSummary;
