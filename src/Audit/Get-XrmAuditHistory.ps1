<#
    .SYNOPSIS
    Retrieve audit for given record.

    .DESCRIPTION
    Get record audit history for given fields changes.
    Every page of the history is read (RetrieveRecordChangeHistory returns it page by page). Only the column changes are returned: the audit records without old or new values (associate, share...) are left out.
    Audit records are written asynchronously: a change made a few seconds ago may not be listed yet.

    .PARAMETER XrmClient
    Xrm connector initialized to target instance. Use latest one by default. (Dataverse ServiceClient)

    .PARAMETER RecordReference
    Lookup to target record. (EntityReference)

    .PARAMETER AttributeFilter
    Attributes logical names to filter, case ignored.

    .PARAMETER PageSize
    Number of audit records read per request. (Default: 5000)

    .OUTPUTS
    PSCustomObject[]. One object per changed column and audit record, latest first: Object, Id, ObjectId, Key, AttributeName, CreatedOn, CreatedOn_Value, User, Operation, Action, OldValue, NewValue (formatted value when there is one).

    .EXAMPLE
    $xrmClient = New-XrmClient -ConnectionString $connectionString;
    $accountReference = New-XrmEntityReference -LogicalName "account" -Id $accountId;
    $changes = Get-XrmAuditHistory -XrmClient $xrmClient -RecordReference $accountReference -AttributeFilter "name", "telephone1";

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Get-XrmAuditHistory.md

    .LINK
    https://learn.microsoft.com/en-us/power-apps/developer/data-platform/auditing/retrieve-audit-data
#>
function Get-XrmAuditHistory {
    [CmdletBinding()]
    [OutputType([PSCustomObject[]])]
    param
    (
        [Parameter(Mandatory = $false, ValueFromPipeline)]
        [Microsoft.PowerPlatform.Dataverse.Client.ServiceClient]
        $XrmClient = $Global:XrmClient,

        [Parameter(Mandatory = $true, ValueFromPipeline)]
        [Microsoft.Xrm.Sdk.EntityReference]
        $RecordReference,

        [Parameter(Mandatory = $false)]
        [String[]]
        $AttributeFilter,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 5000)]
        [int]
        $PageSize = 5000
    )
    begin {
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters);
    }
    process {

        $auditLogs = [System.Collections.Generic.List[object]]::new();

        # Every page: without PagingInfo the request only returns the first one
        $auditDetails = [System.Collections.Generic.List[object]]::new();
        $pageNumber = 1;
        $pagingCookie = $null;
        do {
            $pagingInfo = New-Object -TypeName Microsoft.Xrm.Sdk.Query.PagingInfo;
            $pagingInfo.Count = $PageSize;
            $pagingInfo.PageNumber = $pageNumber;
            $pagingInfo.PagingCookie = $pagingCookie;

            $retrieveRecordChangeHistoryRequest = New-XrmRequest -Name "RetrieveRecordChangeHistory";
            $retrieveRecordChangeHistoryRequest = $retrieveRecordChangeHistoryRequest | Add-XrmRequestParameter -Name "Target" -Value $RecordReference;
            $retrieveRecordChangeHistoryRequest = $retrieveRecordChangeHistoryRequest | Add-XrmRequestParameter -Name "PagingInfo" -Value $pagingInfo;
            $retrieveRecordChangeHistoryReponse = Invoke-XrmRequest -XrmClient $XrmClient -Request $retrieveRecordChangeHistoryRequest;
            if ($null -eq $retrieveRecordChangeHistoryReponse) {
                # Request failed: the error is already written
                return;
            }

            $auditDetailCollection = $retrieveRecordChangeHistoryReponse.Results["AuditDetailCollection"];
            foreach ($auditDetail in $auditDetailCollection.AuditDetails) {
                $auditDetails.Add($auditDetail);
            }
            $pageNumber++;
            $pagingCookie = $auditDetailCollection.PagingCookie;
        } while ($auditDetailCollection.MoreRecords);

        foreach ($auditDetail in $auditDetails) {
            # Only AttributeAuditDetail has old and new values
            $attributes = [System.Collections.Generic.List[string]]::new();
            foreach ($values in @($auditDetail.NewValue, $auditDetail.OldValue)) {
                if ($null -eq $values) {
                    continue;
                }
                foreach ($attributeName in $values.Attributes.Keys) {
                    if (-not $attributes.Contains($attributeName)) {
                        $attributes.Add($attributeName);
                    }
                }
            }

            foreach ($attributeName in $attributes) {

                if ($AttributeFilter -and ($AttributeFilter -notcontains $attributeName)) {
                    continue;
                }

                $auditRecord = $auditDetail.AuditRecord;

                $hash = @{};
                $hash["Object"] = $auditRecord.FormattedValues["objecttypecode"];
                $hash["Id"] = $auditRecord.Id;
                $hash["ObjectId"] = ($auditRecord | Get-XrmAttributeValue -Name "objectid").Id;
                $hash["Key"] = $RecordReference.Id;
                $hash["AttributeName"] = $attributeName;
                $hash["CreatedOn_Value"] = $auditRecord | Get-XrmAttributeValue -Name "createdon";
                $hash["CreatedOn"] = $auditRecord.FormattedValues["createdon"];
                $hash["User"] = ($auditRecord | Get-XrmAttributeValue -Name "userid").Name;
                $hash["Operation"] = $auditRecord.FormattedValues["operation"];
                $hash["Action"] = $auditRecord.FormattedValues["action"];
                $hash["OldValue"] = $null;
                if ($auditDetail.OldValue) {
                    $hash["OldValue"] = $auditDetail.OldValue | Get-XrmAttributeValue -Name $attributeName -FormattedValue;
                }
                $hash["NewValue"] = $null;
                if ($auditDetail.NewValue) {
                    $hash["NewValue"] = $auditDetail.NewValue | Get-XrmAttributeValue -Name $attributeName -FormattedValue;
                }

                $auditLog = New-Object PsObject -Property $hash;
                $auditLogs.Add($auditLog);
            }
        }
        $auditLogs | Sort-Object -Property CreatedOn_Value -Descending;
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }
}

Export-ModuleMember -Function Get-XrmAuditHistory -Alias *;
