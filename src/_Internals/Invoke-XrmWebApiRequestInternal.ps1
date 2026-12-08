<#
    Send one request to the Dataverse Web API (api/data/v9.2/<Path>) with the authentication of the client (ServiceClient.ExecuteWebRequest).
    Returns the body of the response as text, or as a JObject with AsJson (dates kept as text, so a definition read is sent back unchanged);
    $null when the body is empty, or when -WhatIf skips a write.
    Used where the organization service ignores a setting: the requirement level of an existing column (known issue K17).
    GET always runs; any other method writes and asks ShouldProcess, as Invoke-XrmRequest does for the SDK requests.
    StrongConsistency sends "Consistency: Strong": metadata read past the cache, which answers the previous definition for a while after a change.
    NotFoundRetryInSeconds repeats a GET that answers 404 during that time: a definition can be missing from the Web API for a moment when the organization service already holds it (known issue M38).
    Impersonation: the CallerId or CallerAADObjectId of the client, or a MSCRMCallerID (user Id) or CallerObjectId (Entra object Id) header for this request only.
    ExecuteWebRequest removes these headers and Consistency from the ones it is given, without error, and sends the matching properties of the client instead:
    the helper sets those properties for the request and puts them back (known issue M51; before 2.0.0.83 such a request ran as the connected user, without strong consistency).
    A failure raises an error naming the method, the path, the status and the message of the service.
#>
function Invoke-XrmWebApiRequestInternal {
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = "Low")]
    param(
        [Parameter(Mandatory = $true)]
        [Microsoft.PowerPlatform.Dataverse.Client.ServiceClient]
        $XrmClient,

        [Parameter(Mandatory = $true)]
        [ValidateSet("GET", "POST", "PATCH", "PUT", "DELETE")]
        [string]
        $Method,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]
        $Path,

        [Parameter(Mandatory = $false)]
        [string]
        $Body,

        [Parameter(Mandatory = $false)]
        [Hashtable]
        $Headers = @{},

        [Parameter(Mandatory = $false)]
        [switch]
        $StrongConsistency,

        [Parameter(Mandatory = $false)]
        [switch]
        $AsJson,

        [Parameter(Mandatory = $false)]
        [int]
        $NotFoundRetryInSeconds = 0
    )

    # ExecuteWebRequest drops these three headers (names compared case-sensitively) and reads the client instead (M51)
    $requestHeaders = @{};
    $callerId = [Guid]::Empty;
    $callerObjectId = [Guid]::Empty;
    $strong = [bool]$StrongConsistency;
    foreach ($name in $Headers.Keys) {
        $value = [string]$Headers[$name];
        if ($name -eq "MSCRMCallerID" -or $name -eq "CallerObjectId") {
            $parsed = [Guid]::Empty;
            if (-not [Guid]::TryParse($value, [ref]$parsed) -or $parsed -eq [Guid]::Empty) {
                throw "Web API $Method ${Path}: header $name must be the Id of a user ('$value' given).";
            }
            if ($name -eq "MSCRMCallerID") { $callerId = $parsed; } else { $callerObjectId = $parsed; }
        }
        elseif ($name -eq "Consistency") {
            if ($value -ne "Strong") {
                throw "Web API $Method ${Path}: header Consistency only takes 'Strong' ('$value' given).";
            }
            $strong = $true;
        }
        else {
            $requestHeaders[$name] = $value;
        }
    }
    if ($callerId -ne [Guid]::Empty -and $callerObjectId -ne [Guid]::Empty) {
        throw "Web API $Method ${Path}: give MSCRMCallerID or CallerObjectId, not both.";
    }

    if ($Method -ne "GET" -and -not $PSCmdlet.ShouldProcess($Path, "Web API $Method")) {
        return $null;
    }

    $customHeaders = [System.Collections.Generic.Dictionary[string, System.Collections.Generic.List[string]]]::new();
    foreach ($name in $requestHeaders.Keys) {
        $values = [System.Collections.Generic.List[string]]::new();
        $values.Add([string]$requestHeaders[$name]);
        $customHeaders[$name] = $values;
    }
    $content = $(if ($PSBoundParameters.ContainsKey('Body')) { $Body } else { $null });

    # Set on the client for this request only, then put back: the client is shared by the caller's other requests
    $previousCallerId = $XrmClient.CallerId;
    $previousCallerObjectId = $XrmClient.CallerAADObjectId;
    $previousStrong = $XrmClient.ForceServerMetadataCacheConsistency;
    $impersonating = $callerId -ne [Guid]::Empty -or $callerObjectId -ne [Guid]::Empty;
    try {
        if ($callerId -ne [Guid]::Empty) {
            $XrmClient.CallerId = $callerId;
            if ($XrmClient.CallerId -ne $callerId) {
                throw "Web API $Method ${Path}: the client did not take CallerId $callerId; the request would run as the connected user.";
            }
        }
        elseif ($callerObjectId -ne [Guid]::Empty) {
            # The client sends CallerId when both are set
            $XrmClient.CallerId = [Guid]::Empty;
            $XrmClient.CallerAADObjectId = $callerObjectId;
            if ($XrmClient.CallerAADObjectId -ne $callerObjectId) {
                throw "Web API $Method ${Path}: the client did not take CallerAADObjectId $callerObjectId (Dataverse 8.1 or later); the request would run as the connected user.";
            }
        }
        if ($strong -and -not $previousStrong) {
            $XrmClient.ForceServerMetadataCacheConsistency = $true;
            if (-not $XrmClient.ForceServerMetadataCacheConsistency) {
                throw "Web API $Method ${Path}: the client did not take ForceServerMetadataCacheConsistency (Dataverse 9.1 or later).";
            }
        }

        $retryUntil = [DateTime]::UtcNow.AddSeconds($NotFoundRetryInSeconds);
        while ($true) {
            try {
                # The client adds its Cookie header to the dictionary it is given, and fails when it is already there: one copy per request
                $sentHeaders = [System.Collections.Generic.Dictionary[string, System.Collections.Generic.List[string]]]::new($customHeaders);
                # Token asked first in the same expression, as in Invoke-XrmRequest (M39)
                $tokenProvider = Get-XrmAccessTokenProviderInternal -XrmClient $XrmClient;
                $tokenUrl = [string]$XrmClient.ConnectedOrgUriActual;
                $response = Protect-XrmCommand -ScriptBlock {
                    if ($tokenProvider) {
                        ($tokenProvider.GetToken($tokenUrl), $XrmClient.ExecuteWebRequest([System.Net.Http.HttpMethod]::new($Method), $Path, $content, $sentHeaders, "application/json", [System.Threading.CancellationToken]::None))[1];
                    }
                    else {
                        $XrmClient.ExecuteWebRequest([System.Net.Http.HttpMethod]::new($Method), $Path, $content, $sentHeaders, "application/json", [System.Threading.CancellationToken]::None);
                    }
                };
                break;
            }
            catch {
                # HttpOperationException: the message of the service is in the body of the response
                $failure = $_.Exception;
                while ($null -ne $failure -and -not ($failure.PSObject.Properties["Response"] -and $null -ne $failure.Response -and $failure.Response.PSObject.Properties["StatusCode"])) {
                    $failure = $failure.InnerException;
                }
                if ($null -eq $failure) {
                    throw;
                }
                if ($Method -eq "GET" -and [int]$failure.Response.StatusCode -eq 404 -and [DateTime]::UtcNow -lt $retryUntil) {
                    Start-Sleep -Milliseconds 500;
                    continue;
                }
                $serviceMessage = [string]$failure.Response.Content;
                try {
                    $serviceMessage = ($serviceMessage | ConvertFrom-Json).error.message;
                }
                catch {
                    # Not a Web API error body: keep it as is
                }
                throw [System.InvalidOperationException]::new("Web API $Method $Path failed ($([int]$failure.Response.StatusCode) $($failure.Response.StatusCode)): $serviceMessage", $failure);
            }
        }
    }
    finally {
        if ($impersonating) {
            $XrmClient.CallerId = $previousCallerId;
            $XrmClient.CallerAADObjectId = $previousCallerObjectId;
        }
        if ($strong -and -not $previousStrong) {
            $XrmClient.ForceServerMetadataCacheConsistency = $false;
        }
    }
    if ($null -eq $response) {
        throw "Web API $Method $Path failed: no response ($($XrmClient.LastError)).";
    }

    $text = $response.Content.ReadAsStringAsync().GetAwaiter().GetResult();
    if (-not $response.IsSuccessStatusCode) {
        throw "Web API $Method $Path failed ($([int]$response.StatusCode) $($response.StatusCode)): $text";
    }
    if ([string]::IsNullOrEmpty($text)) {
        return $null;
    }
    if (-not $AsJson) {
        return $text;
    }

    $reader = [Newtonsoft.Json.JsonTextReader]::new([System.IO.StringReader]::new($text));
    $reader.DateParseHandling = [Newtonsoft.Json.DateParseHandling]::None;
    # A JObject is enumerable: the comma keeps PowerShell from writing its properties one by one
    return , [Newtonsoft.Json.Linq.JObject]::Load($reader);
}
