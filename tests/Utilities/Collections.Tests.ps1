<#
    Integration Test: collection helpers (known issue K12)
    Split-XrmCollection and ForEach-ObjectWithProgress, with -Collection and through the pipeline (elements collected first). No Dataverse call.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

# ============================================================
# Split-XrmCollection
# ============================================================
Write-Section "Split-XrmCollection";

$chunks = @(Split-XrmCollection -Collection (1..5) -Count 2);
Assert-Test "-Collection: chunks of 2, 2 and 1" { $chunks.Count -eq 3 -and $chunks[0].Count -eq 2 -and $chunks[2].Count -eq 1 -and $chunks[2][0] -eq 5 };

$piped = @(1..5 | Split-XrmCollection -Count 2);
Assert-Test "Pipeline: same chunks as -Collection" { $piped.Count -eq 3 -and $piped[0].Count -eq 2 -and $piped[1][0] -eq 3 -and $piped[2].Count -eq 1 };

$small = @(Split-XrmCollection -Collection (1..3) -Count 10);
Assert-Test "Smaller than Count: one chunk with every element" { $small.Count -eq 1 -and $small[0].Count -eq 3 };

$streamed = [System.Collections.Generic.List[int]]::new();
1..5 | Split-XrmCollection -Count 2 | ForEach-Object { $streamed.Add($_.Count); };
Assert-Test "Each chunk reaches ForEach-Object as one array" { ($streamed -join ",") -eq "2,2,1" };

$pairs = @(@(1, 2), @(3, 4), @(5, 6));
$pipedArrays = @($pairs | Split-XrmCollection -Count 2);
Assert-Test "Piped arrays are kept whole: 2 chunks of pairs" { $pipedArrays.Count -eq 2 -and $pipedArrays[0].Count -eq 2 -and $pipedArrays[0][1][1] -eq 4 };

Assert-Test "Empty collection: no chunk" { @(Split-XrmCollection -Collection @() -Count 10).Count -eq 0 -and @(@() | Split-XrmCollection -Count 10).Count -eq 0 };

# ============================================================
# ForEach-ObjectWithProgress
# ============================================================
Write-Section "ForEach-ObjectWithProgress";

$results = ForEach-ObjectWithProgress -Collection @(1, 2, 3) -OperationName "Test" -ScriptBlock { param($item) $item * 10; };
Assert-Test "-Collection: script block output" { ($results -join ",") -eq "10,20,30" };

$pipedResults = 1, 2, 3 | ForEach-ObjectWithProgress -OperationName "Test" -ScriptBlock { param($item) $item * 10; };
Assert-Test "Pipeline: every element processed once" { ($pipedResults -join ",") -eq "10,20,30" };

$falsy = 0, $false, "" | ForEach-ObjectWithProgress -OperationName "Test" -ScriptBlock { param($item) "[$item]"; };
Assert-Test "Pipeline: 0, `$false and empty string are processed too" { ($falsy -join ",") -eq "[0],[False],[]" };

$arrayCounts = $pairs | ForEach-ObjectWithProgress -OperationName "Test" -ScriptBlock { param($item) $item.Count; };
Assert-Test "Pipeline: a piped array reaches the script block whole" { ($arrayCounts -join ",") -eq "2,2,2" };

# The progress shows the real total: Write-Progress is replaced, in the module scope only, by a function that records the status
$Global:PdoTestProgress = [System.Collections.Generic.List[string]]::new();
& (Get-Module PowerDataOps) {
    Set-Item -Path function:script:Write-Progress -Value { param($Id, $ParentId, $Activity, $Status, $PercentComplete, [switch]$Completed) if ($Status -and $null -ne $Global:PdoTestProgress) { $Global:PdoTestProgress.Add($Status); } };
};
try {
    1, 2, 3 | ForEach-ObjectWithProgress -OperationName "Test" -ScriptBlock { param($item) } | Out-Null;
}
finally {
    # Remove-Item function:script:Write-Progress leaves the function in place (checked in pwsh 7.6): the path without the scope removes it
    & (Get-Module PowerDataOps) { Remove-Item -Path function:Write-Progress -ErrorAction SilentlyContinue };
}
Assert-Test "Pipeline: progress counts 'of 3', not 'of 1'" { $Global:PdoTestProgress.Count -eq 3 -and $Global:PdoTestProgress[0] -like "*1 of 3*" -and $Global:PdoTestProgress[2] -like "*3 of 3*" };
Assert-Test "Write-Progress stand-in removed from the module scope" { (& (Get-Module PowerDataOps) { (Get-Command Write-Progress).CommandType }) -eq "Cmdlet" };
Remove-Variable -Name PdoTestProgress -Scope Global;

# B29: a List[T] element was spread over the parameters of the script block; -ProgressStep 0 divided by zero
$list = [System.Collections.Generic.List[int]]::new(); $list.AddRange([int[]](4, 5, 6));
$listResults = ForEach-ObjectWithProgress -Collection @(, $list) -OperationName "Test" -ScriptBlock { param($item, $second) "$($item.Count)|$second"; };
Assert-Test "List[T] element: one argument, whole (B29) ($listResults)" { $listResults -eq "3|" };
$stepError = $null;
try { ForEach-ObjectWithProgress -Collection @(1, 2) -ProgressStep 0 -ScriptBlock { param($item) } -ErrorAction Stop | Out-Null; } catch { $stepError = $_.Exception.Message; }
Assert-Test "-ProgressStep 0: refused by validation, no division by zero" { $stepError -like "*ProgressStep*" };

# ============================================================
# Trace-XrmFunction (B27, B37)
# ============================================================
Write-Section "Trace-XrmFunction";

Assert-Test "Not an advanced function (binding cost, B27)" { -not (Get-Command Trace-XrmFunction).CmdletBinding };
# -Verbose of a module cmdlet: the parameter values are the caller's (Name => New-XrmRequest before, B37)
$verboseLines = New-XrmRequest -Name "WhoAmI" -Verbose 4>&1 | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] } | ForEach-Object { $_.Message };
Assert-Test "New-XrmRequest -Name WhoAmI -Verbose: traces Name => WhoAmI ($(@($verboseLines | Where-Object { $_ -like '*Param : Name*' }) -join ' / '))" {
    @($verboseLines | Where-Object { $_ -like "*Param : Name => WhoAmI*" }).Count -eq 1 -and @($verboseLines | Where-Object { $_ -like "*Param : Name => New-XrmRequest*" }).Count -eq 0;
};
$directLines = Trace-XrmFunction -Name "Import-Contoso" -Stage Start -Verbose 4>&1 | ForEach-Object { $_.Message };
Assert-Test "Trace-XrmFunction -Verbose still accepted" { @($directLines | Where-Object { $_ -like "*Import-Contoso*Function started*" }).Count -eq 1 };
$quietLines = @(Trace-XrmFunction -Name "Import-Contoso" -Stage Start 4>&1);
Assert-Test "Without -Verbose: nothing" { $quietLines.Count -eq 0 };
# The helpers called in loops skip the call without -Verbose, and still trace with it
$traceEntity = [Microsoft.Xrm.Sdk.Entity]::new("account", [Guid]::NewGuid()); $traceEntity["name"] = "Contoso";
$helperLines = @(Get-XrmAttributeValue -Record $traceEntity -Name "name" -Verbose 4>&1 | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] } | ForEach-Object { $_.Message });
Assert-Test "Get-XrmAttributeValue -Verbose: start, parameters and stop traced" {
    @($helperLines | Where-Object { $_ -like "*Get-XrmAttributeValue*Function started*" }).Count -eq 1 -and @($helperLines | Where-Object { $_ -like "*Param : Name => name*" }).Count -eq 1 -and @($helperLines | Where-Object { $_ -like "*Function stopped*" }).Count -eq 1;
};
Assert-Test "Get-XrmAttributeValue without -Verbose: value, no trace" { (Get-XrmAttributeValue -Record $traceEntity -Name "name" 4>&1) -eq "Contoso" };
$elapsed = Measure-Command { for ($i = 0; $i -lt 2000; $i++) { Trace-XrmFunction -Name "x" -Stage Start -Parameters $null; } };
Write-Host "  Trace-XrmFunction without -Verbose: $([Math]::Round($elapsed.TotalMilliseconds * 1000 / 2000, 1)) µs per call" -ForegroundColor DarkGray;

Write-TestSummary;
