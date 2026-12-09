<#
    Integration Test: Get-XrmPluginTraces
    The command shows the traces in Out-GridView and returns the rows picked there. Out-GridView and the interactive session check
    (Assert-XrmGridViewInternal) are replaced by stand-ins in the module scope: the grid "picks" every row it receives, so the output is
    compared with a direct query of plugintracelog. Both stand-ins are removed at the end.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$module = Get-Module PowerDataOps;
$originalAssert = & $module { (Get-Command Assert-XrmGridViewInternal -CommandType Function).ScriptBlock };

function Get-TraceIds([bool]$ErrorsOnly, [int]$Take) {
    $query = New-XrmQueryExpression -LogicalName "plugintracelog" -Columns "plugintracelogid" -TopCount $Take | Add-XrmQueryOrder -Field "performanceexecutionstarttime" -OrderType Descending;
    if ($ErrorsOnly) { $query = $query | Add-XrmQueryCondition -Field "exceptiondetails" -Condition NotNull; }
    return , @(Get-XrmMultipleRecords -XrmClient $Global:XrmClient -Query $query -AsEntity | ForEach-Object { $_.Id });
}

Write-Section "Get-XrmPluginTraces with a stand-in grid";
try {
    & $module {
        $script:pdoGridView = @{ Received = 0 };
        Set-Item -Path function:script:Assert-XrmGridViewInternal -Value { param($Feature, $Alternative) };
        function script:Out-GridView {
            # pdo-plugin-traces-stand-in
            param([Parameter(ValueFromPipeline)] $InputObject, $OutputMode, $Title)
            process { $script:pdoGridView.Received++; $InputObject; }
        }
    };
    $standInActive = & $module { (Get-Command Out-GridView).CommandType -eq "Function" -and (Get-Command Out-GridView).ScriptBlock.ToString() -like "*pdo-plugin-traces-stand-in*" };
    Assert-Test "Stand-in grid active in the module scope" { $standInActive };

    $expectedAll = Get-TraceIds -ErrorsOnly $false -Take 5;
    $traces = @(Get-XrmPluginTraces -XrmClient $Global:XrmClient -Take 5);
    Write-Host "    $($expectedAll.Count) latest trace(s) on the instance" -ForegroundColor Gray;
    Assert-Test "-Take 5: the 5 latest traces, full rows ($($traces.Count))" {
        $traces.Count -eq $expectedAll.Count -and @($traces | Where-Object { $expectedAll -notcontains $_.plugintracelogid }).Count -eq 0 -and
        ($traces.Count -eq 0 -or ($traces[0].PSObject.Properties.Name -contains "messageblock" -or $traces[0].PSObject.Properties.Name -contains "typename"));
    };

    $expectedErrors = Get-TraceIds -ErrorsOnly $true -Take 3;
    $errorTraces = @($Global:XrmClient | Get-XrmPluginTraces -ErrorsOnly $true -Take 3);
    Assert-Test "-ErrorsOnly -Take 3 (client from the pipeline): latest traces with an exception ($($errorTraces.Count))" {
        $errorTraces.Count -eq $expectedErrors.Count -and @($errorTraces | Where-Object { $expectedErrors -notcontains $_.plugintracelogid -or [string]::IsNullOrEmpty($_.exceptiondetails) }).Count -eq 0;
    };
}
finally {
    & $module { param($scriptBlock) Set-Item -Path function:script:Assert-XrmGridViewInternal -Value $scriptBlock; Remove-Item -Path function:Out-GridView -ErrorAction SilentlyContinue; Remove-Variable -Name pdoGridView -Scope Script -ErrorAction SilentlyContinue; } $originalAssert;
}
Assert-Test "Stand-ins removed" {
    (& $module { (Get-Command Out-GridView).CommandType -ne "Function" -and (Get-Command Assert-XrmGridViewInternal).ScriptBlock.ToString() -eq $args[0] } $originalAssert.ToString());
};

Write-TestSummary;
