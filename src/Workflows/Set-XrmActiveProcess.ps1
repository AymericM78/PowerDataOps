<#
    .SYNOPSIS
    Switch the active business process flow of a record.

    .DESCRIPTION
    Set the business process flow that a record shows (SetProcess message). Without -ProcessInstanceReference the platform starts a new instance of the process for the record, at its first stage, or takes back the existing instance of this process for the record. With -ProcessInstanceReference, that instance (a row of the BPF table) becomes the active one.
    The process must be an activated business process flow (workflow of category 4) on the table of the record. Move between stages with Apply-XrmBusinessProcessFlowStage.

    .PARAMETER XrmClient
    Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)

    .PARAMETER TargetRecordReference
    Entity reference of the record whose active process changes.

    .PARAMETER ProcessId
    Business process flow unique identifier (workflow id) to make active.

    .PARAMETER ProcessInstanceReference
    Entity reference of an existing instance of the process for this record (row of the BPF table, e.g. "leadtoopportunitysalesprocess"). Optional.

    .OUTPUTS
    Microsoft.Xrm.Sdk.OrganizationResponse. Response of the SetProcess request; nothing when it fails or is skipped by -WhatIf.

    .EXAMPLE
    $xrmClient = New-XrmClient -ConnectionString $connectionString;
    $leadRef = New-XrmEntityReference -LogicalName "lead" -Id $leadId;
    Set-XrmActiveProcess -XrmClient $xrmClient -TargetRecordReference $leadRef -ProcessId $processId;

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Set-XrmActiveProcess.md

    .LINK
    https://learn.microsoft.com/en-us/dotnet/api/microsoft.crm.sdk.messages.setprocessrequest
#>
function Set-XrmActiveProcess {
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([Microsoft.Xrm.Sdk.OrganizationResponse])]
    param
    (
        [Parameter(Mandatory = $false, ValueFromPipeline)]
        [Microsoft.PowerPlatform.Dataverse.Client.ServiceClient]
        $XrmClient = $Global:XrmClient,

        [Parameter(Mandatory = $true)]
        [ValidateNotNull()]
        [Microsoft.Xrm.Sdk.EntityReference]
        $TargetRecordReference,

        [Parameter(Mandatory = $true)]
        [Guid]
        $ProcessId,

        [Parameter(Mandatory = $false)]
        [ValidateNotNull()]
        [Microsoft.Xrm.Sdk.EntityReference]
        $ProcessInstanceReference
    )
    begin {
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters);
    }
    process {
        $request = [Microsoft.Crm.Sdk.Messages.SetProcessRequest]::new();
        $request.Target = $TargetRecordReference;
        $request.NewProcess = New-XrmEntityReference -LogicalName "workflow" -Id $ProcessId;
        if ($PSBoundParameters.ContainsKey('ProcessInstanceReference')) {
            $request.NewProcessInstance = $ProcessInstanceReference;
        }

        $response = $XrmClient | Invoke-XrmRequest -Request $request;
        $response;
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }
}

Export-ModuleMember -Function Set-XrmActiveProcess -Alias *;
