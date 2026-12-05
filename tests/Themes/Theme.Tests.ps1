<#
    Integration Test: Get-XrmTheme
    A theme of the test (unique name) is created, read by name (all columns, then only the asked ones), then deleted.
    An unknown name raises an error.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

Write-Section "Setup";
$themeName = Get-TestName -Prefix "Theme";
$themeId = $Global:XrmClient | Add-XrmRecord -Record (New-XrmEntity -LogicalName "theme" -Attributes @{ name = $themeName; navbarbackgroundcolor = "#123456" });
Assert-Test "Test theme created ($themeId)" { $null -ne $themeId -and $themeId -ne [Guid]::Empty };

if ($themeId) {
    Write-Section "Get-XrmTheme";

    $theme = Get-XrmTheme -XrmClient $Global:XrmClient -Name $themeName;
    Assert-Test "Theme read by name" { $null -ne $theme -and $theme.Id -eq $themeId -and $theme.name -eq $themeName };
    Assert-Test "All columns by default (navbarbackgroundcolor, isdefaulttheme)" {
        $theme.navbarbackgroundcolor -eq "#123456" -and $null -ne $theme.PSObject.Properties["isdefaulttheme"];
    };
    Assert-Test "Reference of the theme row" { $theme.Reference -is [Microsoft.Xrm.Sdk.EntityReference] -and $theme.Reference.LogicalName -eq "theme" -and $theme.Reference.Id -eq $themeId };

    $themeColumns = $Global:XrmClient | Get-XrmTheme -Name $themeName -Columns "name";
    Assert-Test "-Columns name, client from the pipeline: only the asked column read" {
        $themeColumns.Id -eq $themeId -and $themeColumns.name -eq $themeName -and $null -eq $themeColumns.PSObject.Properties["navbarbackgroundcolor"];
    };

    $defaultTheme = @(Get-XrmThemes -XrmClient $Global:XrmClient -Columns "name", "isdefaulttheme" | Where-Object { ($_ | Get-XrmRowValue -Name "isdefaulttheme") -eq $true }) | Select-Object -First 1;
    if ($defaultTheme) {
        $byName = Get-XrmTheme -XrmClient $Global:XrmClient -Name $defaultTheme.name -Columns "name";
        Assert-Test "Default theme of the instance read by name ($($defaultTheme.name))" { $byName.Id -eq $defaultTheme.Id };
    }

    $unknownName = Get-TestName -Prefix "NoTheme";
    $unknownError = $null;
    try { Get-XrmTheme -XrmClient $Global:XrmClient -Name $unknownName -ErrorAction Stop | Out-Null; } catch { $unknownError = $_.Exception.Message; }
    Assert-Test "Unknown name: error naming the theme ($unknownError)" { $unknownError -eq "Theme '$unknownName' not found!" };

    Write-Section "Cleanup";
    $Global:XrmClient | Remove-XrmRecord -LogicalName "theme" -Id $themeId;
    Assert-Test "Test theme deleted" { $null -eq (Get-XrmRecord -XrmClient $Global:XrmClient -LogicalName "theme" -Id $themeId -Columns "name" -IfExists) };
}

Write-TestSummary;
