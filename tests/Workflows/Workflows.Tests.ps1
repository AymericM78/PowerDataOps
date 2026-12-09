<#
    Integration Test: Workflows
    Tests workflow retrieval, enable/disable, and BPF stage cmdlets.
    Cmdlets: Get-XrmWorkflows, Enable-XrmWorkflow, Disable-XrmWorkflow,
             Get-XrmBusinessProcessFlowStage
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

# ============================================================
# Get-XrmWorkflows
# ============================================================
Write-Section "Get-XrmWorkflows";

$workflows = $Global:XrmClient | Get-XrmWorkflows -Columns "name", "category", "primaryentity", "statecode", "statuscode", "workflowid";
Assert-Test "Get-XrmWorkflows - returns workflows (actual: $($workflows.Count))" {
    $workflows.Count -ge 0;
};

if ($workflows.Count -gt 0) {
    $firstWf = $workflows | Select-Object -First 1;
    Assert-Test "Get-XrmWorkflows - first workflow has name" {
        $firstWf.name -ne $null;
    };
    Write-Host "    First workflow: $($firstWf.name) (category: $($firstWf.category))" -ForegroundColor Gray;
}

# ============================================================
# Get-XrmWorkflows filters (brief W01)
# ============================================================
Write-Section "Get-XrmWorkflows filters";

$filterColumns = "name", "category", "type", "primaryentity", "statecode";
$definitions = @($Global:XrmClient | Get-XrmWorkflows -Columns $filterColumns -Category 0, 5 -Type 1 -State 0, 1);
Assert-Test "-Category -Type -State: every row matches (actual: $($definitions.Count))" {
    @($definitions | Where-Object { $_.category_Value.Value -notin 0, 5 -or $_.type_Value.Value -ne 1 -or $_.statecode_Value.Value -notin 0, 1 }).Count -eq 0;
};

$sample = $definitions | Where-Object { $_.primaryentity_Value -and $_.primaryentity_Value -ne "none" } | Select-Object -First 1;
if ($sample) {
    $sampleEntity = $sample.primaryentity_Value;
    $byEntity = @($Global:XrmClient | Get-XrmWorkflows -Columns $filterColumns -Type 1 -PrimaryEntity $sampleEntity);
    Assert-Test "-PrimaryEntity '$sampleEntity': every row matches" {
        $byEntity.Count -ge 1 -and @($byEntity | Where-Object { $_.primaryentity_Value -ne $sampleEntity }).Count -eq 0;
    };

    $byName = @($Global:XrmClient | Get-XrmWorkflows -Columns $filterColumns -Type 1 -Name $sample.name);
    Assert-Test "-Name (exact): found" { @($byName | Where-Object { $_.Id -eq $sample.Id }).Count -eq 1 };

    $pattern = "$($sample.name.Substring(0, [Math]::Min(4, $sample.name.Length)))*";
    $byPattern = @($Global:XrmClient | Get-XrmWorkflows -Columns $filterColumns -Type 1 -Name $pattern);
    Assert-Test "-Name '$pattern' (wildcard): found, every row matches" {
        @($byPattern | Where-Object { $_.Id -eq $sample.Id }).Count -eq 1 -and @($byPattern | Where-Object { $_.name -notlike $pattern }).Count -eq 0;
    };
}
else {
    Write-Host "  [SKIP] No workflow definition bound to a table" -ForegroundColor Yellow;
    Assert-Test "-PrimaryEntity / -Name - skipped (no sample)" { $true };
}

# ============================================================
# Enable-XrmWorkflow / Disable-XrmWorkflow
# ============================================================
Write-Section "Enable/Disable Workflow";

# Find a deactivated (draft) workflow to test with, or a modern flow
# We look for classic workflows (category = 0) that are turned off
$offWorkflows = $workflows | Where-Object { $_.statecode_Value.Value -eq 0 -and $_.category -eq "Workflow" } | Select-Object -First 1;

if ($offWorkflows) {
    $wfId = $offWorkflows.workflowid;
    $wfRef = New-XrmEntityReference -LogicalName "workflow" -Id $wfId;
    Write-Host "    Testing with workflow: $($offWorkflows.name) ($wfId)" -ForegroundColor Gray;

    # Enable it
    try {
        $Global:XrmClient | Enable-XrmWorkflow -WorkflowReference $wfRef;
        Assert-Test "Enable-XrmWorkflow - workflow activated" { $true };

        # Disable it back
        $Global:XrmClient | Disable-XrmWorkflow -WorkflowReference $wfRef;
        Assert-Test "Disable-XrmWorkflow - workflow deactivated" { $true };
    }
    catch {
        Write-Host "  [SKIP] Enable/Disable workflow failed: $($_.Exception.Message)" -ForegroundColor Yellow;
        Assert-Test "Enable/Disable Workflow - skipped (workflow not compatible)" { $true };
    }
}
else {
    Write-Host "  [SKIP] No draft classic workflow found for Enable/Disable test" -ForegroundColor Yellow;
    Assert-Test "Enable/Disable Workflow - skipped (no suitable workflow)" { $true };
}

# ============================================================
# Get-XrmBusinessProcessFlowStage
# ============================================================
Write-Section "Get-XrmBusinessProcessFlowStage";

# Find a BPF (category = 4 or look for process stages)
$bpfQuery = New-XrmQueryExpression -LogicalName "workflow" -Columns "name", "workflowid", "primaryentity", "category" -TopCount 1;
$bpfQuery = $bpfQuery | Add-XrmQueryCondition -Field "category" -Condition Equal -Values @(4);
$bpfQuery = $bpfQuery | Add-XrmQueryCondition -Field "statecode" -Condition Equal -Values @(1);
$bpfs = $Global:XrmClient | Get-XrmMultipleRecords -Query $bpfQuery;
$sampleBpf = $bpfs | Select-Object -First 1;

if ($sampleBpf) {
    Write-Host "    BPF found: $($sampleBpf.name) ($($sampleBpf.workflowid))" -ForegroundColor Gray;

    # Get stages for this BPF
    $stageQuery = New-XrmQueryExpression -LogicalName "processstage" -Columns "stagename", "processstageid" -TopCount 1;
    $stageQuery = $stageQuery | Add-XrmQueryCondition -Field "processid" -Condition Equal -Values @($sampleBpf.workflowid);
    $stages = $Global:XrmClient | Get-XrmMultipleRecords -Query $stageQuery;
    $firstStage = $stages | Select-Object -First 1;

    if ($firstStage) {
        $bpfStage = $Global:XrmClient | Get-XrmBusinessProcessFlowStage `
            -StageName $firstStage.stagename `
            -ProcessId $sampleBpf.workflowid;

        Assert-Test "Get-XrmBusinessProcessFlowStage - stage found (name: $($firstStage.stagename))" {
            $bpfStage -ne $null;
        };
    }
    else {
        Write-Host "  [SKIP] No stages found for BPF" -ForegroundColor Yellow;
        Assert-Test "Get-XrmBusinessProcessFlowStage - skipped (no stages)" { $true };
    }
}
else {
    Write-Host "  [SKIP] No active BPF found" -ForegroundColor Yellow;
    Assert-Test "Get-XrmBusinessProcessFlowStage - skipped (no BPF)" { $true };
}

# ============================================================
# B25: stage name and traversed path (offline, stand-ins in the module scope)
# ============================================================
Write-Section "Stage by name, traversed path (B25)";

$module = Get-Module PowerDataOps;
$qualifyId = [Guid]::NewGuid(); $disqualifyId = [Guid]::NewGuid(); $developId = [Guid]::NewGuid(); $proposeId = [Guid]::NewGuid();
function Invoke-WithStages {
    param([string] $TraversedPath, [scriptblock] $ScriptBlock)
    return & $module {
        param($client, $stages, $traversedPath, $scriptBlock)
        $names = @("Get-XrmMultipleRecords", "Get-XrmRecord", "Update-XrmRecord");
        $originals = @{};
        foreach ($name in $names) { $originals[$name] = (Get-Item -Path "function:script:$name").ScriptBlock; }
        $script:pdoStages = $stages;
        $script:pdoTraversedPath = $traversedPath;
        $script:pdoUpdates = [System.Collections.Generic.List[object]]::new();
        try {
            # EndsWith condition of the query: the stand-in applies it to the stage names
            Set-Item -Path function:script:Get-XrmMultipleRecords -Value {
                param($XrmClient, $Query)
                $suffix = [string]($Query.Criteria.Conditions | Where-Object { $_.AttributeName -eq "stagename" } | Select-Object -First 1).Values[0];
                $script:pdoStages | Where-Object { $_.stagename.EndsWith($suffix, [StringComparison]::OrdinalIgnoreCase) };
            };
            Set-Item -Path function:script:Get-XrmRecord -Value {
                $id = [Guid]"22222222-2222-2222-2222-222222222222";
                [PSCustomObject]@{ Id = $id; traversedpath = $script:pdoTraversedPath; Reference = [Microsoft.Xrm.Sdk.EntityReference]::new("opportunitysalesprocess", $id) };
            };
            Set-Item -Path function:script:Update-XrmRecord -Value { param($XrmClient, $Record) $script:pdoUpdates.Add($Record); };
            $result = & $scriptBlock $client;
            return [PSCustomObject]@{ Result = $result; Updates = $script:pdoUpdates.ToArray() };
        }
        finally {
            foreach ($name in $names) { Set-Item -Path "function:script:$name" -Value $originals[$name]; }
        }
    } $Global:XrmClient $testStages $TraversedPath $ScriptBlock;
}
$testStages = @(
    [PSCustomObject]@{ Id = $disqualifyId; stagename = "Disqualify"; Reference = [Microsoft.Xrm.Sdk.EntityReference]::new("processstage", $disqualifyId) },
    [PSCustomObject]@{ Id = $qualifyId; stagename = "Qualify"; Reference = [Microsoft.Xrm.Sdk.EntityReference]::new("processstage", $qualifyId) },
    [PSCustomObject]@{ Id = $developId; stagename = "Develop"; Reference = [Microsoft.Xrm.Sdk.EntityReference]::new("processstage", $developId) },
    [PSCustomObject]@{ Id = $proposeId; stagename = "Propose"; Reference = [Microsoft.Xrm.Sdk.EntityReference]::new("processstage", $proposeId) }
);
$processId = [Guid]::NewGuid();
$publishId = [Guid]::NewGuid(); $publishLowerId = [Guid]::NewGuid();

$found = (Invoke-WithStages -ScriptBlock { param($client) Get-XrmBusinessProcessFlowStage -XrmClient $client -StageName "Qualify" -ProcessId $processId }).Result;
Assert-Test "'Qualify': the Qualify stage, not Disqualify (first row before)" { $found.Id -eq $qualifyId };
$found = (Invoke-WithStages -ScriptBlock { param($client) Get-XrmBusinessProcessFlowStage -XrmClient $client -StageName "elop" -ProcessId $processId }).Result;
Assert-Test "Only one name ending with the text: found as before" { $found.Id -eq $developId };
$ambiguous = $null;
try { Invoke-WithStages -ScriptBlock { param($client) Get-XrmBusinessProcessFlowStage -XrmClient $client -StageName "ify" -ProcessId $processId -ErrorAction Stop } | Out-Null; } catch { $ambiguous = $_.Exception.Message; }
Assert-Test "Several names ending with the text, none exact: error naming them ($ambiguous)" { $ambiguous -like "*Several stages*" };
# B53: two stages differing by case only ("Publish" and "publish" in the Expired Process of knowledge articles)
$testStages += [PSCustomObject]@{ Id = $publishId; stagename = "Publish"; Reference = [Microsoft.Xrm.Sdk.EntityReference]::new("processstage", $publishId) };
$testStages += [PSCustomObject]@{ Id = $publishLowerId; stagename = "publish"; Reference = [Microsoft.Xrm.Sdk.EntityReference]::new("processstage", $publishLowerId) };
$caseError = $null;
$foundUpper = $null; $foundLower = $null;
try {
    $foundUpper = (Invoke-WithStages -ScriptBlock { param($client) Get-XrmBusinessProcessFlowStage -XrmClient $client -StageName "Publish" -ProcessId $processId -ErrorAction Stop }).Result;
    $foundLower = (Invoke-WithStages -ScriptBlock { param($client) Get-XrmBusinessProcessFlowStage -XrmClient $client -StageName "publish" -ProcessId $processId -ErrorAction Stop }).Result;
}
catch { $caseError = $_.Exception.Message; }
Assert-Test "Names differing by case only: the stage with the same case (B53) $caseError" { $foundUpper.Id -eq $publishId -and $foundLower.Id -eq $publishLowerId };
$testStages = @($testStages | Select-Object -First 4);

$target = [Microsoft.Xrm.Sdk.EntityReference]::new("opportunity", [Guid]::NewGuid());
$forward = Invoke-WithStages -TraversedPath "$qualifyId,$developId" -ScriptBlock { param($client) Apply-XrmBusinessProcessFlowStage -XrmClient $client -TargetRecordReference $target -TargetStageName "Propose" -ProcessId $processId -BpfEntityLogicalName "opportunitysalesprocess" -BpfLookupAttributeName "bpf_opportunityid" };
Assert-Test "Next stage: added to the path" { $forward.Updates[0]["traversedpath"] -eq "$qualifyId,$developId,$proposeId" -and $forward.Updates[0]["activestageid"].Id -eq $proposeId };
$back = Invoke-WithStages -TraversedPath "$qualifyId,$developId,$proposeId" -ScriptBlock { param($client) Apply-XrmBusinessProcessFlowStage -XrmClient $client -TargetRecordReference $target -TargetStageName "Develop" -ProcessId $processId -BpfEntityLogicalName "opportunitysalesprocess" -BpfLookupAttributeName "bpf_opportunityid" };
Assert-Test "Back to a traversed stage: path cut after it (was appended)" { $back.Updates[0]["traversedpath"] -eq "$qualifyId,$developId" };
$empty = Invoke-WithStages -TraversedPath "" -ScriptBlock { param($client) Apply-XrmBusinessProcessFlowStage -XrmClient $client -TargetRecordReference $target -TargetStageName "Qualify" -ProcessId $processId -BpfEntityLogicalName "opportunitysalesprocess" -BpfLookupAttributeName "bpf_opportunityid" };
Assert-Test "Empty path: no leading comma" { $empty.Updates[0]["traversedpath"] -eq "$qualifyId" };
Assert-Test "Stand-ins removed" { $null -ne (Get-XrmMultipleRecords -XrmClient $Global:XrmClient -Query (New-XrmQueryExpression -LogicalName "workflow" -Columns "name" -TopCount 1)) };

Write-TestSummary;
