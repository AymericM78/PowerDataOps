<#
    .SYNOPSIS
    Raise an error when Out-GridView cannot be shown.

    .DESCRIPTION
    Out-GridView needs Windows and an interactive session: on Linux and macOS, in a pipeline agent or with -NonInteractive it fails or blocks (B23).

    .PARAMETER Feature
    Command that shows the grid, for the message.

    .PARAMETER Alternative
    What to use instead, for the message.
#>
function Assert-XrmGridViewInternal {
    param(
        [Parameter(Mandatory = $true)]
        [String]
        $Feature,

        [Parameter(Mandatory = $false)]
        [String]
        $Alternative
    )

    Assert-XrmWindowsInternal -Feature "$Feature (Out-GridView)" -Alternative $Alternative;
    $nonInteractiveReason = Get-XrmNonInteractiveReasonInternal;
    if ($nonInteractiveReason) {
        $message = "$Feature shows a grid (Out-GridView), which this session cannot show: $nonInteractiveReason.";
        if ($Alternative) {
            $message += " $Alternative";
        }
        throw $message;
    }
}
