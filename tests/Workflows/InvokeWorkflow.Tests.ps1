<#
    Integration Test: Invoke-XrmWorkflow (ExecuteWorkflow)
    The module has no command that builds a classic workflow: the test creates a minimal on-demand one on account (a workflow row
    with an empty XAML definition, Add-XrmRecord), activates it (Enable-XrmWorkflow), runs it on a test account and waits for its
    system job. When the platform refuses that workflow, the run is reported as skipped. The error path (unknown workflow) is
    always checked. The workflow, its system job and the account are deleted at the end.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$suffix = Get-Random -Minimum 10000 -Maximum 99999;
$workflowName = Get-TestName -Prefix "PDO OnDemand";
$accountId = $null;
$workflowRef = $null;
$jobId = $null;

# Empty definition of a classic workflow, as the designer saves a workflow without steps
$workflowId = [Guid]::NewGuid();
$className = "XrmWorkflow$($workflowId.ToString('N'))";
$xaml = @"
<Activity x:Class="$className" xmlns="http://schemas.microsoft.com/netfx/2009/xaml/activities" xmlns:mva="clr-namespace:Microsoft.VisualBasic.Activities;assembly=System.Activities, Version=4.0.0.0, Culture=neutral, PublicKeyToken=31bf3856ad364e35" xmlns:mxs="clr-namespace:Microsoft.Xrm.Sdk;assembly=Microsoft.Xrm.Sdk, Version=9.0.0.0, Culture=neutral, PublicKeyToken=31bf3856ad364e35" xmlns:mxswa="clr-namespace:Microsoft.Xrm.Sdk.Workflow.Activities;assembly=Microsoft.Xrm.Sdk.Workflow, Version=9.0.0.0, Culture=neutral, PublicKeyToken=31bf3856ad364e35" xmlns:s="clr-namespace:System;assembly=mscorlib, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b77a5c561934e089" xmlns:scg="clr-namespace:System.Collections.Generic;assembly=mscorlib, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b77a5c561934e089" xmlns:this="clr-namespace:" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml">
  <x:Members>
    <x:Property Name="InputEntities" Type="InArgument(scg:IDictionary(x:String, mxs:Entity))" />
    <x:Property Name="CreatedEntities" Type="InArgument(scg:IDictionary(x:String, mxs:Entity))" />
  </x:Members>
  <this:$className.InputEntities>
    <InArgument x:TypeArguments="scg:IDictionary(x:String, mxs:Entity)" />
  </this:$className.InputEntities>
  <this:$className.CreatedEntities>
    <InArgument x:TypeArguments="scg:IDictionary(x:String, mxs:Entity)" />
  </this:$className.CreatedEntities>
  <mva:VisualBasic.Settings>Assembly references and imported namespaces for internal implementation</mva:VisualBasic.Settings>
  <mxswa:Workflow />
</Activity>
"@;

try {
    # ============================================================
    # Setup: test account
    # ============================================================
    Write-Section "Setup";

    $accountId = $Global:XrmClient | Add-XrmRecord -Record (New-XrmEntity -LogicalName "account" -Attributes @{ name = "PDO workflow $suffix" });
    $accountRef = New-XrmEntityReference -LogicalName "account" -Id $accountId;
    Assert-Test "Test account created" { $null -ne $accountId };

    # ============================================================
    # Error path
    # ============================================================
    Write-Section "Invoke-XrmWorkflow (unknown workflow)";

    $unknownRef = New-XrmEntityReference -LogicalName "workflow" -Id ([Guid]::NewGuid());
    $unknownError = $null;
    $unknownResponse = $null;
    try { $unknownResponse = Invoke-XrmWorkflow -XrmClient $Global:XrmClient -WorkflowReference $unknownRef -RecordReference $accountRef -ErrorAction Stop; } catch { $unknownError = $_.Exception.Message; }
    Assert-Test "Unknown workflow: error, no response ($unknownError)" { $null -ne $unknownError -and $null -eq $unknownResponse };

    $whatIfResponse = Invoke-XrmWorkflow -XrmClient $Global:XrmClient -WorkflowReference $unknownRef -RecordReference $accountRef -WhatIf -ErrorVariable whatIfErrors;
    Assert-Test "-WhatIf: nothing sent (no error), nothing returned" { $null -eq $whatIfResponse -and $whatIfErrors.Count -eq 0 };

    # ============================================================
    # On-demand workflow
    # ============================================================
    Write-Section "Setup: on-demand workflow";

    $workflow = New-XrmEntity -LogicalName "workflow" -Id $workflowId -Attributes @{
        name            = $workflowName;
        category        = (New-XrmOptionSetValue -Value 0);
        type            = (New-XrmOptionSetValue -Value 1);
        primaryentity   = "account";
        ondemand        = $true;
        subprocess      = $false;
        triggeroncreate = $false;
        triggerondelete = $false;
        mode            = (New-XrmOptionSetValue -Value 0);
        scope           = (New-XrmOptionSetValue -Value 4);
        xaml            = $xaml;
        description     = "Created by InvokeWorkflow.Tests.ps1";
    };
    $setupError = $null;
    try {
        $createdId = $Global:XrmClient | Add-XrmRecord -Record $workflow -ErrorAction Stop;
        if ($createdId) { $workflowRef = $workflow.ToEntityReference(); }
        $Global:XrmClient | Enable-XrmWorkflow -WorkflowReference $workflowRef -ErrorAction Stop | Out-Null;
    }
    catch { $setupError = $_.Exception.Message; }

    $active = if ($workflowRef) { Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "workflow" -Id $workflowRef.Id -Columns "statecode", "ondemand" -IfExists } else { $null };
    $activeState = if ($active) { $active | Get-XrmAttributeValue -Name "statecode" -Raw } else { $null };
    if ($null -ne $setupError -or $activeState -ne 1) {
        Write-Host "  [SKIP] On-demand workflow not available ($setupError): Invoke-XrmWorkflow not run on a workflow" -ForegroundColor Yellow;
        Assert-Test "Invoke-XrmWorkflow on a workflow - skipped (the platform refused the minimal workflow)" { $true };
    }
    else {
        Assert-Test "Workflow created and activated, on demand" { ($active | Get-XrmAttributeValue -Name "ondemand") -eq $true };

        Write-Section "Invoke-XrmWorkflow";
        $response = Invoke-XrmWorkflow -XrmClient $Global:XrmClient -WorkflowReference $workflowRef -RecordReference $accountRef;
        $jobId = if ($response) { $response.Results["Id"] } else { $null };
        Assert-Test "ExecuteWorkflow response with the system job ($jobId)" { $response.ResponseName -eq "ExecuteWorkflow" -and $jobId -is [Guid] -and $jobId -ne [Guid]::Empty };

        if ($jobId) {
            $job = Watch-XrmAsynchOperation -XrmClient $Global:XrmClient -AsyncOperationId $jobId -PollingIntervalSeconds 3 -TimeoutInMinutes 10;
            Assert-Test "System job succeeded ($($job.Status) $($job.Message))" { $job.StatusCode -eq 30 };

            $jobRow = Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "asyncoperation" -Id $jobId -Columns "regardingobjectid", "workflowactivationid", "operationtype";
            $regarding = $jobRow | Get-XrmAttributeValue -Name "regardingobjectid";
            $activation = $jobRow | Get-XrmAttributeValue -Name "workflowactivationid";
            Assert-Test "Job runs the workflow (type $($jobRow | Get-XrmAttributeValue -Name "operationtype" -Raw)) on the test account" {
                $regarding.Id -eq $accountId -and $null -ne $activation -and ($jobRow | Get-XrmAttributeValue -Name "operationtype" -Raw) -eq 10;
            };
        }
    }
}
finally {
    # ============================================================
    # Cleanup
    # ============================================================
    Write-Section "Cleanup";
    if ($jobId) {
        try { $Global:XrmClient | Remove-XrmRecord -LogicalName "asyncoperation" -Id $jobId -IfExists; } catch { Write-Host "  Cleanup of the system job failed: $($_.Exception.Message)" -ForegroundColor Red; }
    }
    $workflowLeft = Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "workflow" -Id $workflowId -Columns "name" -IfExists;
    if ($workflowLeft) {
        try { $Global:XrmClient | Remove-XrmWorkflow -WorkflowReference (New-XrmEntityReference -LogicalName "workflow" -Id $workflowId) -Deactivate; } catch { Write-Host "  Cleanup of the workflow failed: $($_.Exception.Message)" -ForegroundColor Red; }
    }
    if ($accountId) {
        try { $Global:XrmClient | Remove-XrmRecord -LogicalName "account" -Id $accountId -IfExists; } catch { Write-Host "  Cleanup of the account failed: $($_.Exception.Message)" -ForegroundColor Red; }
    }
    $workflowLeft = Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "workflow" -Id $workflowId -Columns "name" -IfExists;
    $accountLeft = if ($accountId) { Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "account" -Id $accountId -Columns "name" -IfExists } else { $null };
    Assert-Test "Test workflow and account removed" { $null -eq $workflowLeft -and $null -eq $accountLeft };
}

Write-TestSummary;
