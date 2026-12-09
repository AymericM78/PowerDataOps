<#
    Integration Test: connection roles
    Add-XrmConnectionRole (-Category, -Description), Get-XrmConnectionRoles (-Name, -Category), Remove-XrmConnectionRole.
    The role is created, read back, filtered, then removed.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$name = Get-TestName -Prefix "PDO ConnRole";
$description = "Created by ConnectionRole.Tests.ps1";
# Category: 1 = Business, 2 = Family
$roleRef = $null;

try {
    # ============================================================
    # Add-XrmConnectionRole
    # ============================================================
    Write-Section "Add-XrmConnectionRole";

    $roleRef = Add-XrmConnectionRole -XrmClient $Global:XrmClient -Name $name -Category 1 -Description $description;
    Assert-Test "EntityReference of the new role returned" {
        $roleRef -is [Microsoft.Xrm.Sdk.EntityReference] -and $roleRef.LogicalName -eq "connectionrole" -and $roleRef.Id -ne [Guid]::Empty;
    };

    $stored = Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "connectionrole" -Id $roleRef.Id -Columns "name", "category", "description";
    $storedCategory = $stored | Get-XrmAttributeValue -Name "category" -Raw;
    Assert-Test "Name, category and description persisted (category $storedCategory)" {
        $stored.name -eq $name -and $storedCategory -eq 1 -and $stored.description -eq $description;
    };

    # ============================================================
    # Get-XrmConnectionRoles
    # ============================================================
    Write-Section "Get-XrmConnectionRoles";

    $byName = @(Get-XrmConnectionRoles -XrmClient $Global:XrmClient -Name $name -Columns "name", "category");
    Assert-Test "-Name: the new role only ($($byName.Count) row)" { $byName.Count -eq 1 -and $byName[0].Id -eq $roleRef.Id };

    $byCategory = @(Get-XrmConnectionRoles -XrmClient $Global:XrmClient -Name $name -Category 1 -Columns "name");
    Assert-Test "-Name -Category 1: found" { $byCategory.Count -eq 1 -and $byCategory[0].Id -eq $roleRef.Id };

    $otherCategory = @(Get-XrmConnectionRoles -XrmClient $Global:XrmClient -Name $name -Category 2 -Columns "name");
    Assert-Test "-Name -Category 2: no row" { $otherCategory.Count -eq 0 };

    $allRoles = @(Get-XrmConnectionRoles -XrmClient $Global:XrmClient -Columns "name");
    Assert-Test "No filter: the new role is among the $($allRoles.Count) roles" { @($allRoles | Where-Object { $_.Id -eq $roleRef.Id }).Count -eq 1 };

    # ============================================================
    # Remove-XrmConnectionRole
    # ============================================================
    Write-Section "Remove-XrmConnectionRole";

    $removeError = $null;
    $removeOutput = @();
    try { $removeOutput = @(Remove-XrmConnectionRole -XrmClient $Global:XrmClient -ConnectionRoleReference $roleRef -ErrorAction Stop); } catch { $removeError = $_.Exception.Message; }
    $gone = @(Get-XrmConnectionRoles -XrmClient $Global:XrmClient -Name $name -Columns "name");
    Assert-Test "Role removed, nothing returned $removeError" { $null -eq $removeError -and $removeOutput.Count -eq 0 -and $gone.Count -eq 0 };
    if ($gone.Count -eq 0) { $roleRef = $null; }

    $missingError = $null;
    try { Remove-XrmConnectionRole -XrmClient $Global:XrmClient -ConnectionRoleReference (New-XrmEntityReference -LogicalName "connectionrole" -Id ([Guid]::NewGuid())) -ErrorAction Stop | Out-Null; } catch { $missingError = $_.Exception.Message; }
    Assert-Test "Unknown role: error ($missingError)" { $null -ne $missingError };
}
finally {
    # ============================================================
    # Cleanup (after a failure above)
    # ============================================================
    if ($roleRef) {
        Write-Section "Cleanup";
        $Global:XrmClient | Remove-XrmRecord -LogicalName "connectionrole" -Id $roleRef.Id -IfExists;
        Assert-Test "Test role removed" { @(Get-XrmConnectionRoles -XrmClient $Global:XrmClient -Name $name -Columns "name").Count -eq 0 };
    }
}

Write-TestSummary;
