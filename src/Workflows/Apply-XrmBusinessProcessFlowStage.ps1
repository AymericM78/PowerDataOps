<#
    .SYNOPSIS
    Apply a business process flow stage to a record.

    .DESCRIPTION
    Set or create a BPF instance for a target record at a specified stage. If a BPF record already exists, 
    updates the active stage and traversed path. Otherwise, creates a new BPF instance.
    The target stage is added to the traversed path; when it is already in it (going back), the path is cut after it.

    .PARAMETER XrmClient
    Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)

    .PARAMETER TargetRecordReference
    Entity reference of the target record bound to the BPF.

    .PARAMETER TargetStageName
    Name of the BPF stage to apply.

    .PARAMETER BpfEntityLogicalName
    Logical name of the BPF entity (e.g., "leadtoopportunitysalesprocess").

    .PARAMETER BpfLookupAttributeName
    Logical name of the BPF lookup attribute that references the target record.

    .PARAMETER ProcessId
    Business process flow unique identifier (workflow id).

    .OUTPUTS
    Microsoft.Xrm.Sdk.EntityReference. Reference of the business process flow instance updated or created.

    .EXAMPLE
    $xrmClient = New-XrmClient -ConnectionString $connectionString;
    $caseRef = New-XrmEntityReference -LogicalName "incident" -Id $caseId;
    Apply-XrmBusinessProcessFlowStage -XrmClient $xrmClient -TargetRecordReference $caseRef -TargetStageName "Qualify" -BpfEntityLogicalName "df_casebpf" -BpfLookupAttributeName "bpf_df_caseid" -ProcessId $processId;

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Apply-XrmBusinessProcessFlowStage.md
#>
function Apply-XrmBusinessProcessFlowStage {
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([Microsoft.Xrm.Sdk.EntityReference])]
    param
    (        
        [Parameter(Mandatory = $false, ValueFromPipeline)]
        [Microsoft.PowerPlatform.Dataverse.Client.ServiceClient]
        $XrmClient = $Global:XrmClient,

        [Parameter(Mandatory = $true)]
        [Microsoft.Xrm.Sdk.EntityReference]
        $TargetRecordReference,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]
        $TargetStageName,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]
        $BpfEntityLogicalName,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]
        $BpfLookupAttributeName,

        [Parameter(Mandatory = $true)]
        [Guid]
        $ProcessId
    )
    begin {   
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew(); 
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters);
    }    
    process {
        $targetStage = Get-XrmBusinessProcessFlowStage -XrmClient $XrmClient -StageName $TargetStageName -ProcessId $ProcessId;

        $processRecord = Get-XrmRecord -XrmClient $XrmClient -LogicalName $BpfEntityLogicalName -AttributeName $BpfLookupAttributeName -Value $TargetRecordReference.Id -Columns "activestageid", "traversedpath";
        if ($processRecord) {
            # Going back to a stage already traversed cuts the path after it; it was always appended (B25)
            $pathIds = [System.Collections.Generic.List[string]]::new();
            foreach ($pathId in ([string]$processRecord.traversedpath -split ',')) {
                if (-not [string]::IsNullOrWhiteSpace($pathId)) { $pathIds.Add($pathId.Trim()); }
            }
            $targetIndex = -1;
            for ($i = 0; $i -lt $pathIds.Count; $i++) {
                $parsedId = [Guid]::Empty;
                if ([Guid]::TryParse($pathIds[$i], [ref]$parsedId) -and $parsedId -eq $targetStage.Id) {
                    $targetIndex = $i;
                    break;
                }
            }
            if ($targetIndex -ge 0) {
                $pathIds.RemoveRange($targetIndex + 1, $pathIds.Count - $targetIndex - 1);
            }
            else {
                $pathIds.Add($targetStage.Id.ToString());
            }
            $traversedPath = $pathIds -join ',';

            $processRecordUpdate = New-XrmEntity -LogicalName $BpfEntityLogicalName -Id $processRecord.Id -Attributes @{
                "activestageid" = $targetStage.Reference
                "traversedpath" = $traversedPath
            };
            Update-XrmRecord -XrmClient $XrmClient -Record $processRecordUpdate;
            $processRecord.Reference;
        }
        else {
            $newProcessRecord = New-XrmEntity -LogicalName $BpfEntityLogicalName -Attributes @{
                $BpfLookupAttributeName = $TargetRecordReference
                "activestageid"         = $targetStage.Reference
                "traversedpath"         = "$($targetStage.Id)"
            };
            $createdId = Add-XrmRecord -XrmClient $XrmClient -Record $newProcessRecord;
            # Skipped by -WhatIf, or failed (the error is already written)
            if (-not $createdId) {
                return;
            }
            $newProcessRecord.Id = $createdId;
            $newProcessRecord.ToEntityReference();
        };
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }    
}

Export-ModuleMember -Function Apply-XrmBusinessProcessFlowStage -Alias *;
