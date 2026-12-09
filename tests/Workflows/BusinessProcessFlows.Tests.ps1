<#
    Integration Test: business process flow of a record
    Set-XrmActiveProcess (SetProcess) and Apply-XrmBusinessProcessFlowStage on a test record, with the activated business
    process flows found at run time (none is created: a new BPF creates its own table). The table with the most activated
    BPFs that have their own table is used (knowledgearticle on the test instance: New, Translation and Expired Process), so
    that the switch between two processes is checked. The instances are read with RetrieveProcessInstances. The record and
    the BPF instances created for it are deleted at the end. Skipped explicitly when the instance has no such BPF.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

function Get-TestProcessInstances([string] $LogicalName, [Guid] $Id) {
    $request = New-XrmRequest -Name "RetrieveProcessInstances";
    $request | Add-XrmRequestParameter -Name "EntityLogicalName" -Value $LogicalName | Out-Null;
    $request | Add-XrmRequestParameter -Name "EntityId" -Value $Id | Out-Null;
    $response = $Global:XrmClient | Invoke-XrmRequest -Request $request;
    return , @($response.Results["Processes"].Entities);
}
function Get-TestInstanceNames($Rows) {
    return (@($Rows) | ForEach-Object { $process = $tableByProcess[(Get-TestInstanceProcessId $_)]; if ($process) { $process.Name } else { "?" } }) -join ', ';
}
function Get-TestInstanceProcessId($Instance) {
    $value = $Instance["processid"];
    if ($value -is [Microsoft.Xrm.Sdk.EntityReference]) { return $value.Id; }
    return $value;
}

Write-Section "Business process flows with their table";
$bpfQuery = New-XrmQueryExpression -LogicalName "workflow" -Columns "name", "uniquename", "primaryentity" |
    Add-XrmQueryCondition -Field "category" -Condition Equal -Values 4 |
    Add-XrmQueryCondition -Field "statecode" -Condition Equal -Values 1;
$candidates = [System.Collections.Generic.List[object]]::new();
$bpfRows = Get-XrmMultipleRecords -XrmClient $Global:XrmClient -Query $bpfQuery -AsArray;
foreach ($process in $bpfRows) {
    # primaryentity of a converted row is the display name of the table: read the logical name
    $primaryEntity = $process | Get-XrmRowValue -Name "primaryentity";
    $metadata = Get-XrmEntityMetadata -XrmClient $Global:XrmClient -LogicalName $process.uniquename -Filter Attributes -IfExists;
    if (-not $metadata) { continue; }
    $lookup = $metadata.Attributes | Where-Object { $_ -is [Microsoft.Xrm.Sdk.Metadata.LookupAttributeMetadata] -and $_.Targets -contains $primaryEntity } | Select-Object -First 1;
    if ($lookup) {
        $candidates.Add([pscustomobject]@{ Id = $process.Id; Name = $process.name; Entity = $primaryEntity; Table = $process.uniquename; Lookup = $lookup.LogicalName; PrimaryId = $metadata.PrimaryIdAttribute });
    }
}
if ($candidates.Count -eq 0) {
    Write-Host "  [SKIP] no activated business process flow with its own table: Set-XrmActiveProcess not checked" -ForegroundColor Yellow;
    Write-TestSummary;
    return;
}
$entityName = ($candidates | Group-Object Entity | Sort-Object Count -Descending | Select-Object -First 1).Name;
$processes = @($candidates | Where-Object { $_.Entity -eq $entityName } | Sort-Object Name);
$bpf = $processes[0];
$otherBpf = $processes | Select-Object -Skip 1 -First 1;
$processes | ForEach-Object { Write-Host "    BPF: $($_.Name) ($($_.Id)), table $($_.Table), lookup $($_.Lookup)" -ForegroundColor Gray; };
$tableByProcess = @{};
$processes | ForEach-Object { $tableByProcess[$_.Id] = $_; };
$stageQuery = New-XrmQueryExpression -LogicalName "processstage" -Columns "stagename" | Add-XrmQueryCondition -Field "processid" -Condition Equal -Values $bpf.Id;
$stages = @(Get-XrmMultipleRecords -XrmClient $Global:XrmClient -Query $stageQuery);

$primaryName = (Get-XrmEntityMetadata -XrmClient $Global:XrmClient -LogicalName $entityName -Filter Entity).PrimaryNameAttribute;
$recordName = Get-TestName -Prefix "PDO bpf";
$recordId = $null;
$instances = [System.Collections.Generic.Dictionary[Guid, string]]::new();
function Add-TestInstances($Rows) {
    foreach ($row in $Rows) {
        $process = $tableByProcess[(Get-TestInstanceProcessId $row)];
        if ($process -and -not $instances.ContainsKey($row.Id)) { $instances.Add($row.Id, $process.Table); }
    }
}
try {
    $record = New-XrmEntity -LogicalName $entityName -Attributes @{ $primaryName = $recordName };
    $recordId = Add-XrmRecord -XrmClient $Global:XrmClient -Record $record;
    $recordRef = New-XrmEntityReference -LogicalName $entityName -Id $recordId;
    $before = Get-TestProcessInstances -LogicalName $entityName -Id $recordId;
    Add-TestInstances $before;
    Write-Host "    Test $entityName '$recordName': $($before.Count) instance(s) after the creation ($(Get-TestInstanceNames $before))" -ForegroundColor Gray;

    Write-Section "Set-XrmActiveProcess";
    # What the platform shows (checked on 2026-12-09, knowledge articles): RetrieveProcessInstances lists the instances by last
    # change, to the second, and the record's processid is not updated. Going back to a process that already has an instance
    # changes neither, so only the instances are asserted, not which one is active. Calls 2 s apart: two calls in the same
    # second once failed in the article plug-ins ("There is no active transaction")
    function Get-TestInstanceOf($Rows, [Guid] $ProcessId) { return , @($Rows | Where-Object { (Get-TestInstanceProcessId $_) -eq $ProcessId }); }
    $whatIfErrors = $null;
    $whatIfResponse = Set-XrmActiveProcess -XrmClient $Global:XrmClient -TargetRecordReference $recordRef -ProcessId $bpf.Id -WhatIf -ErrorVariable whatIfErrors;
    $afterWhatIf = Get-TestProcessInstances -LogicalName $entityName -Id $recordId;
    Assert-Test "Set-XrmActiveProcess -WhatIf - nothing returned, no instance added, no error" {
        $null -eq $whatIfResponse -and $whatIfErrors.Count -eq 0 -and $afterWhatIf.Count -eq $before.Count;
    };

    Start-Sleep -Seconds 2;
    $response = $Global:XrmClient | Set-XrmActiveProcess -TargetRecordReference $recordRef -ProcessId $bpf.Id;
    $afterSet = Get-TestProcessInstances -LogicalName $entityName -Id $recordId;
    Add-TestInstances $afterSet;
    $ofProcess = Get-TestInstanceOf $afterSet $bpf.Id;
    Assert-Test "Set-XrmActiveProcess - SetProcess response, an instance of '$($bpf.Name)' started, listed first (instances: $(Get-TestInstanceNames $afterSet))" {
        $response -is [Microsoft.Xrm.Sdk.OrganizationResponse] -and $response.ResponseName -eq "SetProcess" -and
        $ofProcess.Count -eq 1 -and $afterSet[0].Id -eq $ofProcess[0].Id;
    };
    $bpfInstance = $ofProcess[0];

    Start-Sleep -Seconds 2;
    $againResponse = $Global:XrmClient | Set-XrmActiveProcess -TargetRecordReference $recordRef -ProcessId $bpf.Id;
    $again = Get-TestProcessInstances -LogicalName $entityName -Id $recordId;
    Add-TestInstances $again;
    $ofProcessAgain = Get-TestInstanceOf $again $bpf.Id;
    Assert-Test "Set-XrmActiveProcess again, same process - no second instance (instances of the process: $($ofProcess.Count) then $($ofProcessAgain.Count))" {
        $againResponse -is [Microsoft.Xrm.Sdk.OrganizationResponse] -and $ofProcessAgain.Count -eq 1 -and $ofProcessAgain[0].Id -eq $bpfInstance.Id;
    };

    if ($otherBpf) {
        $instancesBefore = $again.Count;
        Start-Sleep -Seconds 2;
        $switchResponse = $Global:XrmClient | Set-XrmActiveProcess -TargetRecordReference $recordRef -ProcessId $otherBpf.Id;
        $switched = Get-TestProcessInstances -LogicalName $entityName -Id $recordId;
        Add-TestInstances $switched;
        Assert-Test "Set-XrmActiveProcess - switch to '$($otherBpf.Name)': accepted, one instance of it, the instance of '$($bpf.Name)' kept (instances: $(Get-TestInstanceNames $switched))" {
            $switchResponse -is [Microsoft.Xrm.Sdk.OrganizationResponse] -and (Get-TestInstanceOf $switched $otherBpf.Id).Count -eq 1 -and
            @($switched | Where-Object { $_.Id -eq $bpfInstance.Id }).Count -eq 1 -and $switched.Count -le $instancesBefore + 1;
        };
    }
    else {
        Write-Host "  [SKIP] one BPF only on $($entityName): switch between two processes not checked" -ForegroundColor Yellow;
    }

    $instanceRef = New-XrmEntityReference -LogicalName $bpf.Table -Id $bpfInstance.Id;
    $countBefore = (Get-TestProcessInstances -LogicalName $entityName -Id $recordId).Count;
    Start-Sleep -Seconds 2;
    $byInstance = Set-XrmActiveProcess -XrmClient $Global:XrmClient -TargetRecordReference $recordRef -ProcessId $bpf.Id -ProcessInstanceReference $instanceRef;
    $byRef = Get-TestProcessInstances -LogicalName $entityName -Id $recordId;
    Add-TestInstances $byRef;
    Assert-Test "Set-XrmActiveProcess -ProcessInstanceReference - accepted, no instance added" {
        $byInstance -is [Microsoft.Xrm.Sdk.OrganizationResponse] -and $byRef.Count -eq $countBefore -and (Get-TestInstanceOf $byRef $bpf.Id)[0].Id -eq $bpfInstance.Id;
    };

    $unknownMessage = $null;
    try {
        Set-XrmActiveProcess -XrmClient $Global:XrmClient -TargetRecordReference $recordRef -ProcessId ([Guid]::NewGuid()) -ErrorAction Stop | Out-Null;
    }
    catch {
        $unknownMessage = $_.Exception.Message;
    }
    Assert-Test "Set-XrmActiveProcess - unknown process raises an error ($unknownMessage)" {
        -not [string]::IsNullOrWhiteSpace($unknownMessage);
    };

    Write-Section "Apply-XrmBusinessProcessFlowStage";
    if ($stages.Count -lt 2) {
        Write-Host "  [SKIP] '$($bpf.Name)' has $($stages.Count) stage(s): Apply-XrmBusinessProcessFlowStage needs two" -ForegroundColor Yellow;
    }
    else {
        $currentStageId = (Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName $bpf.Table -Id $bpfInstance.Id -Columns "activestageid").activestageid_Value.Id;
        $target = $stages | Where-Object { $_.Id -ne $currentStageId } | Select-Object -First 1;
        $applied = Apply-XrmBusinessProcessFlowStage -XrmClient $Global:XrmClient -TargetRecordReference $recordRef -TargetStageName $target.stagename -BpfEntityLogicalName $bpf.Table -BpfLookupAttributeName $bpf.Lookup -ProcessId $bpf.Id;
        $instanceRow = Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName $bpf.Table -Id $bpfInstance.Id -Columns "activestageid", "traversedpath";
        Assert-Test "Apply-XrmBusinessProcessFlowStage - instance updated: active stage '$($target.stagename)', in the traversed path" {
            $applied.Id -eq $bpfInstance.Id -and $instanceRow.activestageid_Value.Id -eq $target.Id -and
            ([string]$instanceRow.traversedpath) -like "*$($target.Id)*";
        };
    }
}
finally {
    Write-Section "Cleanup";
    if ($recordId) {
        Remove-XrmRecord -XrmClient $Global:XrmClient -LogicalName $entityName -Id $recordId -IfExists | Out-Null;
    }
    $left = @($instances.Keys | Where-Object { $null -ne (Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName $instances[$_] -Id $_ -Columns "processid" -IfExists) });
    $left | ForEach-Object { Remove-XrmRecord -XrmClient $Global:XrmClient -LogicalName $instances[$_] -Id $_ -IfExists | Out-Null; };
    Assert-Test "Record deleted, its $($instances.Count) BPF instance(s) deleted (left by the record deletion: $($left.Count))" {
        $null -eq (Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName $entityName -Id $recordId -Columns $primaryName -IfExists) -and
        @($instances.Keys | Where-Object { $null -ne (Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName $instances[$_] -Id $_ -Columns "processid" -IfExists) }).Count -eq 0;
    };
}

Write-TestSummary;
