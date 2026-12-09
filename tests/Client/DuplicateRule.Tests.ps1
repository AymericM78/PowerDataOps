<#
    Integration Test: duplicate detection rules
    Get-XrmDuplicateRules (-EntityLogicalName, -Columns), Publish-XrmDuplicateRule.
    The test creates its own rule on account (exact match on the fax number) with its condition, publishes it, waits for the
    publishing job, checks the rule state and that RetrieveDuplicates finds a test account through it, then unpublishes and
    deletes the rule and the account.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$suffix = Get-Random -Minimum 10000 -Maximum 99999;
$ruleName = Get-TestName -Prefix "PDO DuplicateRule";
$fax = "PDO-DUP-$suffix";
$accountId = $null;
$ruleRef = $null;

try {
    # ============================================================
    # Setup: account, rule and condition
    # ============================================================
    Write-Section "Setup";

    $accountId = $Global:XrmClient | Add-XrmRecord -Record (New-XrmEntity -LogicalName "account" -Attributes @{ name = "PDO duplicate $suffix A"; fax = $fax });
    Assert-Test "Test account created" { $null -ne $accountId };

    $rule = New-XrmEntity -LogicalName "duplicaterule" -Attributes @{
        name                   = $ruleName;
        baseentityname         = "account";
        matchingentityname     = "account";
        iscasesensitive        = $false;
        excludeinactiverecords = $false;
        description            = "Created by DuplicateRule.Tests.ps1";
    };
    $rule.Id = $Global:XrmClient | Add-XrmRecord -Record $rule;
    $ruleRef = $rule.ToEntityReference();
    $conditionId = $Global:XrmClient | Add-XrmRecord -Record (New-XrmEntity -LogicalName "duplicaterulecondition" -Attributes @{
            baseattributename     = "fax";
            matchingattributename = "fax";
            operatorcode          = (New-XrmOptionSetValue -Value 0);
            ignoreblankvalues     = $true;
            regardingobjectid     = $ruleRef;
        });
    Assert-Test "Rule and condition created" { $rule.Id -ne [Guid]::Empty -and $null -ne $conditionId };

    # ============================================================
    # Get-XrmDuplicateRules
    # ============================================================
    Write-Section "Get-XrmDuplicateRules";

    $accountRules = @(Get-XrmDuplicateRules -XrmClient $Global:XrmClient -EntityLogicalName "account");
    $found = $accountRules | Where-Object { $_.Id -eq $rule.Id } | Select-Object -First 1;
    $foundState = if ($found) { $found | Get-XrmAttributeValue -Name "statecode" -Raw } else { $null };
    Assert-Test "-EntityLogicalName account: the new rule, unpublished (state $foundState), every row on account ($($accountRules.Count) rules)" {
        $null -ne $found -and $found.name -eq $ruleName -and $foundState -eq 0 -and @($accountRules | Where-Object { $_.baseentityname -ne "account" }).Count -eq 0;
    };

    $contactRules = @(Get-XrmDuplicateRules -XrmClient $Global:XrmClient -EntityLogicalName "contact" -Columns "name");
    Assert-Test "-EntityLogicalName contact: not listed" { @($contactRules | Where-Object { $_.Id -eq $rule.Id }).Count -eq 0 };

    $allRules = @(Get-XrmDuplicateRules -XrmClient $Global:XrmClient -Columns "name");
    $fromAll = $allRules | Where-Object { $_.Id -eq $rule.Id } | Select-Object -First 1;
    Assert-Test "No filter, -Columns name: listed among $($allRules.Count) rules" { $null -ne $fromAll -and $fromAll.name -eq $ruleName };

    # ============================================================
    # Publish-XrmDuplicateRule
    # ============================================================
    Write-Section "Publish-XrmDuplicateRule";

    # The platform publishes at most 5 rules per table
    $publishedCount = @($accountRules | Where-Object { ($_ | Get-XrmAttributeValue -Name "statecode" -Raw) -eq 1 }).Count;
    if ($publishedCount -ge 5) {
        Write-Host "  [SKIP] $publishedCount rules already published on account (maximum 5): publishing not tested" -ForegroundColor Yellow;
        Assert-Test "Publish-XrmDuplicateRule - skipped (5 rules already published on account)" { $true };
    }
    else {
        $publishResponse = Publish-XrmDuplicateRule -XrmClient $Global:XrmClient -DuplicateRuleReference $ruleRef;
        $jobId = $publishResponse.Results["JobId"];
        Assert-Test "PublishDuplicateRule response with its job ($jobId)" { $publishResponse.ResponseName -eq "PublishDuplicateRule" -and $jobId -is [Guid] -and $jobId -ne [Guid]::Empty };

        $job = Watch-XrmAsynchOperation -XrmClient $Global:XrmClient -AsyncOperationId $jobId -TimeoutInMinutes 10;
        Assert-Test "Publishing job succeeded ($($job.Status) $($job.Message))" { $job.StatusCode -eq 30 };

        $published = Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "duplicaterule" -Id $rule.Id -Columns "statecode", "statuscode";
        $publishedState = $published | Get-XrmAttributeValue -Name "statecode" -Raw;
        $publishedStatus = $published | Get-XrmAttributeValue -Name "statuscode" -Raw;
        Assert-Test "Rule read back as published (state $publishedState, status $publishedStatus)" { $publishedState -eq 1 -and $publishedStatus -eq 2 };

        $candidate = New-XrmEntity -LogicalName "account" -Attributes @{ name = "PDO duplicate $suffix B"; fax = $fax };
        $duplicatesRequest = [Microsoft.Crm.Sdk.Messages.RetrieveDuplicatesRequest]::new();
        $duplicatesRequest.BusinessEntity = $candidate;
        $duplicatesRequest.MatchingEntityName = "account";
        $duplicatesRequest.PagingInfo = [Microsoft.Xrm.Sdk.Query.PagingInfo]::new();
        $duplicatesRequest.PagingInfo.PageNumber = 1;
        $duplicatesRequest.PagingInfo.Count = 50;
        $duplicates = ($Global:XrmClient | Invoke-XrmRequest -Request $duplicatesRequest).DuplicateCollection;
        Assert-Test "RetrieveDuplicates finds the test account through the rule ($($duplicates.Entities.Count) duplicates)" { @($duplicates.Entities | Where-Object { $_.Id -eq $accountId }).Count -eq 1 };

        $whatIfResponse = Publish-XrmDuplicateRule -XrmClient $Global:XrmClient -DuplicateRuleReference $ruleRef -WhatIf -ErrorVariable whatIfErrors;
        Assert-Test "-WhatIf: nothing returned, no error" { $null -eq $whatIfResponse -and $whatIfErrors.Count -eq 0 };
    }

    $missingError = $null;
    try { Publish-XrmDuplicateRule -XrmClient $Global:XrmClient -DuplicateRuleReference (New-XrmEntityReference -LogicalName "duplicaterule" -Id ([Guid]::NewGuid())) -ErrorAction Stop | Out-Null; } catch { $missingError = $_.Exception.Message; }
    Assert-Test "Unknown rule: error ($missingError)" { $null -ne $missingError };
}
finally {
    # ============================================================
    # Cleanup
    # ============================================================
    Write-Section "Cleanup";
    if ($ruleRef) {
        try {
            $current = Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "duplicaterule" -Id $ruleRef.Id -Columns "statecode" -IfExists;
            if ($current -and ($current | Get-XrmAttributeValue -Name "statecode" -Raw) -eq 1) {
                $unpublishRequest = New-XrmRequest -Name "UnpublishDuplicateRule";
                $unpublishRequest | Add-XrmRequestParameter -Name "DuplicateRuleId" -Value $ruleRef.Id | Out-Null;
                $Global:XrmClient | Invoke-XrmRequest -Request $unpublishRequest | Out-Null;
            }
            # The conditions are deleted with their rule
            $Global:XrmClient | Remove-XrmRecord -LogicalName "duplicaterule" -Id $ruleRef.Id -IfExists;
        }
        catch { Write-Host "  Cleanup of the rule failed: $($_.Exception.Message)" -ForegroundColor Red; }
    }
    if ($accountId) {
        try { $Global:XrmClient | Remove-XrmRecord -LogicalName "account" -Id $accountId -IfExists; } catch { Write-Host "  Cleanup of the account failed: $($_.Exception.Message)" -ForegroundColor Red; }
    }
    $ruleLeft = if ($ruleRef) { Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "duplicaterule" -Id $ruleRef.Id -Columns "name" -IfExists } else { $null };
    $accountLeft = if ($accountId) { Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "account" -Id $accountId -Columns "name" -IfExists } else { $null };
    Assert-Test "Test rule and account removed" { $null -eq $ruleLeft -and $null -eq $accountLeft };
}

Write-TestSummary;
