<#
    Integration Test: Remove-XrmPluginsFromAssembly
    Registers its own no-op plug-in assembly (compiled on the fly) with two plug-in types, one of them with a step, then removes the steps
    and the types with Remove-XrmPluginsFromAssembly: the assembly is kept. -WhatIf removes nothing; an unknown assembly does nothing.
    The assembly is deleted at the end with Remove-XrmPluginAssembly -Force. No Microsoft step or assembly is touched.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$suffix = Get-Random -Minimum 10000 -Maximum 99999;
$assemblyName = "PdoTest.PluginsFrom$suffix";
$source = @"
using System;
using Microsoft.Xrm.Sdk;
namespace PdoTest
{
    public class NoOpPlugin : IPlugin
    {
        public void Execute(IServiceProvider serviceProvider) { }
    }
    public class OtherPlugin : IPlugin
    {
        public void Execute(IServiceProvider serviceProvider) { }
    }
}
"@;

# ============================================================
# Setup: assembly, two plug-in types, one step
# ============================================================
Write-Section "Setup - register a test plug-in";

$assemblyPath = New-TestPluginAssembly -AssemblyName $assemblyName -Source $source;
if (-not $assemblyPath) {
    Write-Host "  [SKIP] .NET Framework compiler not available: Remove-XrmPluginsFromAssembly not tested" -ForegroundColor Yellow;
    Write-TestSummary;
    return;
}
$assemblyReference = $Global:XrmClient | Upsert-XrmAssembly -AssemblyPath $assemblyPath;
Assert-Test "Assembly registered" { $assemblyReference -is [Microsoft.Xrm.Sdk.EntityReference] };

$typeIds = @{};
foreach ($typeName in @("NoOpPlugin", "OtherPlugin")) {
    $typeIds[$typeName] = $Global:XrmClient | Add-XrmRecord -Record (New-XrmEntity -LogicalName "plugintype" -Attributes @{
            typename = "PdoTest.$typeName"; name = "PdoTest.$typeName"; friendlyname = $typeName; pluginassemblyid = $assemblyReference
        });
}
$message = $Global:XrmClient | Get-XrmRecord -LogicalName "sdkmessage" -AttributeName "name" -Value "Create" -Columns "name";
$filterQuery = New-XrmQueryExpression -LogicalName "sdkmessagefilter" -Columns "primaryobjecttypecode";
$filterQuery = $filterQuery | Add-XrmQueryCondition -Field "sdkmessageid" -Condition Equal -Values $message.Id;
$filterQuery = $filterQuery | Add-XrmQueryCondition -Field "primaryobjecttypecode" -Condition Equal -Values "letter";
$filter = @($Global:XrmClient | Get-XrmMultipleRecords -Query $filterQuery)[0];
$stepId = $Global:XrmClient | Add-XrmRecord -Record (New-XrmEntity -LogicalName "sdkmessageprocessingstep" -Attributes @{
        name                = "PdoTest NoOp $suffix : Create of letter";
        eventhandler        = (New-XrmEntityReference -LogicalName "plugintype" -Id $typeIds["NoOpPlugin"]);
        sdkmessageid        = $message.Reference;
        sdkmessagefilterid  = $filter.Reference;
        stage               = (New-XrmOptionSetValue -Value 40);
        mode                = (New-XrmOptionSetValue -Value 0);
        rank                = 1;
        supporteddeployment = (New-XrmOptionSetValue -Value 0);
    });
Assert-Test "Two plug-in types and one step registered" { $typeIds["NoOpPlugin"] -ne [Guid]::Empty -and $typeIds["OtherPlugin"] -ne [Guid]::Empty -and $stepId -ne [Guid]::Empty };

function Test-RowExists([string]$LogicalName, [Guid]$Id) {
    return ($null -ne ($Global:XrmClient | Get-XrmRecord -LogicalName $LogicalName -Id $Id -Columns "name" -IfExists));
}

try {
    # ============================================================
    Write-Section "Remove-XrmPluginsFromAssembly -WhatIf";
    # ============================================================
    $whatIfOutput = $Global:XrmClient | Remove-XrmPluginsFromAssembly -AssemblyName $assemblyName -WhatIf -ErrorVariable whatIfErrors 6>$null;
    Assert-Test "-WhatIf: nothing returned, no error, step and types kept" {
        $null -eq $whatIfOutput -and $whatIfErrors.Count -eq 0 -and (Test-RowExists "sdkmessageprocessingstep" $stepId) -and (Test-RowExists "plugintype" $typeIds["NoOpPlugin"]) -and (Test-RowExists "plugintype" $typeIds["OtherPlugin"]);
    };

    # ============================================================
    Write-Section "Remove-XrmPluginsFromAssembly";
    # ============================================================
    $removeOutput = $Global:XrmClient | Remove-XrmPluginsFromAssembly -AssemblyName $assemblyName -ErrorVariable removeErrors 6>$null;
    Assert-Test "Nothing returned, no error" { $null -eq $removeOutput -and $removeErrors.Count -eq 0 };
    Assert-Test "Step removed" { -not (Test-RowExists "sdkmessageprocessingstep" $stepId) };
    Assert-Test "Both plug-in types removed (the one that had the step, the one without)" { -not (Test-RowExists "plugintype" $typeIds["NoOpPlugin"]) -and -not (Test-RowExists "plugintype" $typeIds["OtherPlugin"]) };
    Assert-Test "Assembly kept" { Test-RowExists "pluginassembly" $assemblyReference.Id };

    $againOutput = $Global:XrmClient | Remove-XrmPluginsFromAssembly -AssemblyName $assemblyName -ErrorVariable againErrors 6>$null;
    Assert-Test "Second call on the empty assembly: nothing to remove, no error" { $null -eq $againOutput -and $againErrors.Count -eq 0 -and (Test-RowExists "pluginassembly" $assemblyReference.Id) };

    $unknownOutput = $Global:XrmClient | Remove-XrmPluginsFromAssembly -AssemblyName "PdoTest.NoSuchAssembly$suffix" -ErrorVariable unknownErrors 6>$null;
    Assert-Test "Unknown assembly: nothing done, no error" { $null -eq $unknownOutput -and $unknownErrors.Count -eq 0 };
}
finally {
    # ============================================================
    Write-Section "Cleanup";
    # ============================================================
    if (Test-RowExists "pluginassembly" $assemblyReference.Id) {
        try { Remove-XrmPluginAssembly -XrmClient $Global:XrmClient -Name $assemblyName -Force | Out-Null; } catch { Write-Host "  Cleanup failed: $($_.Exception.Message)" -ForegroundColor Red; }
    }
    Remove-Item -Path (Split-Path $assemblyPath -Parent) -Recurse -Force -ErrorAction SilentlyContinue;
}
Assert-Test "Assembly, types and step deleted" {
    -not (Test-RowExists "pluginassembly" $assemblyReference.Id) -and -not (Test-RowExists "plugintype" $typeIds["NoOpPlugin"]) -and -not (Test-RowExists "plugintype" $typeIds["OtherPlugin"]) -and -not (Test-RowExists "sdkmessageprocessingstep" $stepId);
};

Write-TestSummary;
