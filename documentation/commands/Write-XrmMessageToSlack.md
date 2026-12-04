# Command : `Write-XrmMessageToSlack` 

## Description

**Push message to slack** : Use Slack webhook to send current message in target channel.
Write-HostAndLog sends its warnings and errors this way when the SLACKURL environment variable is set.

## Inputs

Name|Type|Position|Required|Default|Description
----|----|--------|--------|-------|-----------
SlackUrl|String|1|false|$env:SLACKURL|Url to Slack webhook. (Default: SLACKURL environment variable)
BotName|String|2|false|DevOps|User name for message sender. (Default: DevOps, replaced by "Release <definition name>" or "Build <definition name>" in an Azure DevOps pipeline)
Message|String|3|true||Message to send.
Emoji|String|4|false||Emoji to use as the icon for this message.

## Outputs
System.Void.

## Usage

```Powershell 
Write-XrmMessageToSlack [[-SlackUrl] <String>] [[-BotName] <String>] [-Message] <String> [[-Emoji] <String>] [<CommonParameters>]
``` 

## Examples

```Powershell 
Write-XrmMessageToSlack -SlackUrl $slackWebhookUrl -BotName "Contoso deployment" -Message "Solution contoso_core imported." -Emoji ":rocket:";
``` 

## More informations

https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/Write-XrmMessageToSlack.md
https://api.slack.com/methods/chat.postMessage


