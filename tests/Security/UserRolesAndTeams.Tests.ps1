<#
    Integration Test: Add-XrmUserRoles, Remove-XrmUserRoles, Add-XrmUserToTeam, Remove-XrmUserFromTeam
    Works on the connected user with a role without privileges and an owner team, both created by the test and deleted at the end:
    the user's own roles and teams are not touched.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$userId = (Invoke-XrmRequest -XrmClient $Global:XrmClient -Request (New-XrmRequest -Name "WhoAmI")).Results["UserId"];
$userRef = New-XrmEntityReference -LogicalName "systemuser" -Id $userId;
$rootBusinessUnit = Get-XrmRootBusinessUnit -XrmClient $Global:XrmClient;

function Get-UserRoleIds {
    $query = New-XrmQueryExpression -LogicalName "systemuserroles" -Columns "roleid" | Add-XrmQueryCondition -Field "systemuserid" -Condition Equal -Values $userId;
    return , @(Get-XrmMultipleRecords -XrmClient $Global:XrmClient -Query $query -AsEntity | ForEach-Object { [Guid]$_["roleid"] });
}
function Test-TeamMember([Guid]$TeamId) {
    $query = New-XrmQueryExpression -LogicalName "teammembership" -Columns "teamid" | Add-XrmQueryCondition -Field "systemuserid" -Condition Equal -Values $userId | Add-XrmQueryCondition -Field "teamid" -Condition Equal -Values $TeamId;
    return (Get-XrmMultipleRecords -XrmClient $Global:XrmClient -Query $query -AsArray).Count -gt 0;
}

$roleRef = $null;
$teamRef = $null;
try {
    # ============================================================
    # Roles
    # ============================================================
    Write-Section "Add-XrmUserRoles / Remove-XrmUserRoles";
    $roleRef = Add-XrmSecurityRole -XrmClient $Global:XrmClient -Name (Get-TestName -Prefix "UserRole") -BusinessUnitReference $rootBusinessUnit.Reference -Description "Integration test role, no privilege";
    Assert-Test "Test role created" { $null -ne $roleRef -and $roleRef.Id -ne [Guid]::Empty };
    $rolesBefore = Get-UserRoleIds;

    $whatIfOutput = Add-XrmUserRoles -XrmClient $Global:XrmClient -UserReference $userRef -Roles @($roleRef.Id) -WhatIf -ErrorVariable whatIfErrors;
    Assert-Test "Add-XrmUserRoles -WhatIf: nothing returned, no error, role not assigned" { $null -eq $whatIfOutput -and $whatIfErrors.Count -eq 0 -and (Get-UserRoleIds) -notcontains $roleRef.Id };

    $addOutput = $Global:XrmClient | Add-XrmUserRoles -UserReference $userRef -Roles @($roleRef.Id);
    $rolesAfterAdd = Get-UserRoleIds;
    Assert-Test "Add-XrmUserRoles (client from the pipeline): role assigned, other roles kept, nothing returned" {
        $null -eq $addOutput -and $rolesAfterAdd -contains $roleRef.Id -and $rolesAfterAdd.Count -eq $rolesBefore.Count + 1 -and @($rolesBefore | Where-Object { $rolesAfterAdd -notcontains $_ }).Count -eq 0;
    };

    $removeOutput = Remove-XrmUserRoles -XrmClient $Global:XrmClient -UserReference $userRef -Roles @($roleRef.Id);
    $rolesAfterRemove = Get-UserRoleIds;
    Assert-Test "Remove-XrmUserRoles: role removed, other roles kept, nothing returned" {
        $null -eq $removeOutput -and $rolesAfterRemove -notcontains $roleRef.Id -and $rolesAfterRemove.Count -eq $rolesBefore.Count;
    };

    # ============================================================
    # Teams
    # ============================================================
    Write-Section "Add-XrmUserToTeam / Remove-XrmUserFromTeam";
    $team = New-XrmEntity -LogicalName "team" -Attributes @{ name = (Get-TestName -Prefix "UserTeam"); businessunitid = $rootBusinessUnit.Reference; teamtype = (New-XrmOptionSetValue -Value 0) };
    $teamId = Add-XrmRecord -XrmClient $Global:XrmClient -Record $team;
    if ($teamId) { $teamRef = New-XrmEntityReference -LogicalName "team" -Id $teamId; }
    Assert-Test "Test owner team created" { $null -ne $teamRef };

    $whatIfOutput = Add-XrmUserToTeam -XrmClient $Global:XrmClient -TeamReference $teamRef -UserReferences @($userRef) -WhatIf -ErrorVariable whatIfErrors;
    Assert-Test "Add-XrmUserToTeam -WhatIf: nothing returned, no error, not a member" { $null -eq $whatIfOutput -and $whatIfErrors.Count -eq 0 -and -not (Test-TeamMember -TeamId $teamRef.Id) };

    $addOutput = Add-XrmUserToTeam -XrmClient $Global:XrmClient -TeamReference $teamRef -UserReferences @($userRef);
    Assert-Test "Add-XrmUserToTeam: member, nothing returned" { $null -eq $addOutput -and (Test-TeamMember -TeamId $teamRef.Id) };

    $removeOutput = $Global:XrmClient | Remove-XrmUserFromTeam -TeamReference $teamRef -UserReferences @($userRef);
    Assert-Test "Remove-XrmUserFromTeam (client from the pipeline): no longer a member, nothing returned" { $null -eq $removeOutput -and -not (Test-TeamMember -TeamId $teamRef.Id) };
}
finally {
    Write-Section "Cleanup";
    if ($roleRef) {
        if ((Get-UserRoleIds) -contains $roleRef.Id) { Remove-XrmUserRoles -XrmClient $Global:XrmClient -UserReference $userRef -Roles @($roleRef.Id); }
        Remove-XrmRecord -XrmClient $Global:XrmClient -LogicalName "role" -Id $roleRef.Id -IfExists;
    }
    if ($teamRef) { Remove-XrmRecord -XrmClient $Global:XrmClient -LogicalName "team" -Id $teamRef.Id -IfExists; }
}
Assert-Test "Test role and team deleted" {
    ($null -eq $roleRef -or $null -eq (Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "role" -Id $roleRef.Id -Columns "name" -IfExists)) -and
    ($null -eq $teamRef -or $null -eq (Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "team" -Id $teamRef.Id -Columns "name" -IfExists));
};

Write-TestSummary;
