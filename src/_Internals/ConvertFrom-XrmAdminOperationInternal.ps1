<#
    .SYNOPSIS
    Read the status of a Power Platform admin operation.

    .DESCRIPTION
    Read the JSON content returned by the operation status URL of an admin operation (copy, restore, runtime state...):
    { "type": { "id": ... }, "state": { "id": ... }, "stages": [ { "name": ..., "state": { "id": ... } } ], "error": { "code": ..., "message": ... } }.
    Succeeded and Completed end the operation with success; Failed, Canceled, Cancelled and Aborted end it with failure; any other state (NotStarted, Running...) is still in progress.

    .PARAMETER Content
    JSON content of the status response.

    .OUTPUTS
    PSCustomObject. Type, State, Stages (Name, State), IsCompleted, Succeeded, Message. $null when the content is not an operation status.
#>
function ConvertFrom-XrmAdminOperationInternal {
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string]
        $Content
    )
    process {
        if ([string]::IsNullOrWhiteSpace($Content)) {
            return $null;
        }
        try {
            $operation = $Content | ConvertFrom-Json;
        }
        catch {
            return $null;
        }
        if (-not $operation -or -not $operation.PSObject.Properties["state"] -or -not $operation.state) {
            return $null;
        }

        $state = [string]$operation.state.id;
        $type = if ($operation.PSObject.Properties["type"] -and $operation.type) { [string]$operation.type.id } else { $null };
        $stages = @();
        if ($operation.PSObject.Properties["stages"] -and $operation.stages) {
            $stages = @($operation.stages | ForEach-Object {
                    [PSCustomObject]@{
                        Name  = [string]$_.name;
                        State = if ($_.PSObject.Properties["state"] -and $_.state) { [string]$_.state.id } else { $null };
                    }
                });
        }

        $isCompleted = $state -in @("Succeeded", "Completed", "Failed", "Canceled", "Cancelled", "Aborted");
        $succeeded = $state -in @("Succeeded", "Completed");
        $message = $null;
        if ($isCompleted -and -not $succeeded) {
            $errorText = $null;
            if ($operation.PSObject.Properties["error"] -and $operation.error) {
                $errorText = if ($operation.error -is [string]) { $operation.error } else { (@($operation.error.code, $operation.error.message) | Where-Object { $_ }) -join ": " };
            }
            $failedStages = @($stages | Where-Object { $_.State -in @("Failed", "Canceled", "Cancelled", "Aborted") } | ForEach-Object { $_.Name });
            $message = "Operation $type ended in state $state.";
            if ($failedStages.Count -gt 0) {
                $message += " Failed stages: $($failedStages -join ', ').";
            }
            if ($errorText) {
                $message += " $errorText";
            }
        }

        [PSCustomObject]@{
            Type        = $type;
            State       = $state;
            Stages      = $stages;
            IsCompleted = $isCompleted;
            Succeeded   = $succeeded;
            Message     = $message;
        };
    }
}
