# A failed post to Slack (network, wrong URL) stopped the script that only wanted to log a warning (B26)
function Send-XrmSlackMessageInternal {
    param(
        [string]
        $Message
    );
    try {
        Write-XrmMessageToSlack -Message $Message -ErrorAction Stop;
    }
    catch {
        Write-Verbose "Slack message not sent: $($_.Exception.Message)";
    }
}
