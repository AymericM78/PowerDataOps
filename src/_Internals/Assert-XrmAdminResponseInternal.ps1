<#
    .SYNOPSIS
    Raise an error when a Power Apps admin request failed, and return the URL of its operation.

    .DESCRIPTION
    Read the response of a Microsoft.PowerApps.Administration.PowerShell command (CreateHttpResponse object: Code, Headers, Error, Errors, Internal,
    or a parsed content), and raise an error naming the operation when:
    - the status code is 400 or more (408 is the timeout of WaitUntilFinished);
    - the response carries an error;
    - the command waited for the operation (WaitUntilFinished) and the operation ended in a failed state.
    A 202 (Accepted) is a success: before 2.0.0.81, Restore-XrmInstance raised an empty error on it (H28).

    .PARAMETER Response
    Response of the admin command.

    .PARAMETER Operation
    Description of the operation, for the error message (e.g. "Copy of environment 'contoso-dev' to 'contoso-uat'").

    .OUTPUTS
    String. URL of the operation to watch (Operation-Location, else Location header), or $null when the response has none.
#>
function Assert-XrmAdminResponseInternal {
    [CmdletBinding()]
    [OutputType([String])]
    param
    (
        [Parameter(Mandatory = $false)]
        [object]
        $Response,

        [Parameter(Mandatory = $true)]
        [string]
        $Operation
    )
    process {
        if ($null -eq $Response) {
            throw "$Operation failed: no response.";
        }

        $code = $null;
        foreach ($name in @("Code", "StatusCode")) {
            $property = $Response.PSObject.Properties[$name];
            if ($property -and $null -ne $property.Value -and "$($property.Value)" -ne "") {
                # HttpStatusCode enum or int
                $code = [int]$property.Value;
                break;
            }
        }

        $messages = [System.Collections.Generic.List[string]]::new();
        $errorProperty = $Response.PSObject.Properties["Error"];
        if ($errorProperty -and $errorProperty.Value) {
            $errorValue = $errorProperty.Value;
            if ($errorValue -is [string]) {
                $messages.Add($errorValue);
            }
            elseif ($errorValue.PSObject.Properties["message"]) {
                $messages.Add((@($errorValue.code, $errorValue.message) | Where-Object { $_ }) -join ": ");
            }
            else {
                $messages.Add("$errorValue");
            }
        }
        $errorsProperty = $Response.PSObject.Properties["Errors"];
        if ($errorsProperty -and $errorsProperty.Value) {
            foreach ($errorItem in @($errorsProperty.Value)) {
                if ($errorItem.PSObject.Properties["message"]) { $messages.Add($errorItem.message); } else { $messages.Add("$errorItem"); }
            }
        }

        # After WaitUntilFinished, the response is the last status check: 200 with the operation state in its content
        $internalProperty = $Response.PSObject.Properties["Internal"];
        if ($messages.Count -eq 0 -and $internalProperty -and $internalProperty.Value -and $internalProperty.Value.PSObject.Properties["Content"]) {
            $content = [string]$internalProperty.Value.Content;
            if (-not [string]::IsNullOrWhiteSpace($content)) {
                $operationStatus = ConvertFrom-XrmAdminOperationInternal -Content $content;
                if ($operationStatus -and $operationStatus.IsCompleted -and -not $operationStatus.Succeeded) {
                    $messages.Add($operationStatus.Message);
                }
            }
        }

        if ($messages.Count -gt 0 -or ($null -ne $code -and $code -ge 400)) {
            $details = if ($messages.Count -gt 0) { $messages -join " " } else { "HTTP $code $($Response.PSObject.Properties['Description'].Value)".Trim(); };
            if ($null -ne $code -and $code -ge 400 -and $messages.Count -gt 0) {
                $details = "HTTP $($code): $details";
            }
            throw "$Operation failed: $details";
        }

        $headersProperty = $Response.PSObject.Properties["Headers"];
        if ($headersProperty -and $headersProperty.Value) {
            foreach ($headerName in @("Operation-Location", "Location")) {
                $headerValue = $headersProperty.Value[$headerName];
                if ($headerValue) {
                    return [string](@($headerValue)[0]);
                }
            }
        }
        return $null;
    }
}
