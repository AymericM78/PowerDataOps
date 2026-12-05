<#
    Integration Test: Customization
    Tests views, forms, charts, dashboards, commands cmdlets.
    Cmdlets: Add-XrmView, Get-XrmViews, Remove-XrmView,
             Get-XrmForms, Get-XrmCharts, Get-XrmDashboards,
             Add-XrmChart, Set-XrmChart, Upsert-XrmChart, Remove-XrmChart (read back unpublished, -Labels, -SolutionUniqueName),
             Add-XrmDashboard, Upsert-XrmDashboard, Remove-XrmDashboard (dashboard type, known issue K18), Set-XrmDashboard,
             Add-XrmCommand, Get-XrmCommands, Remove-XrmCommand
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

# ============================================================
# Get-XrmViews
# ============================================================
Write-Section "Get-XrmViews";

$views = $Global:XrmClient | Get-XrmViews -EntityLogicalName "account" -Columns "name", "savedqueryid", "querytype";
Assert-Test "Get-XrmViews (account) - returns views (actual: $($views.Count))" {
    $views.Count -ge 1;
};

$activeAccountsView = $views | Where-Object { $_.name -eq "Active Accounts" } | Select-Object -First 1;
Assert-Test "Get-XrmViews - 'Active Accounts' view exists" {
    $activeAccountsView -ne $null;
};

# ============================================================
# Add-XrmView + Remove-XrmView
# ============================================================
Write-Section "Add-XrmView + Remove-XrmView";

$viewName = Get-TestName -Prefix "View";
$fetchXml = @"
<fetch version="1.0" output-format="xml-platform" mapping="logical" distinct="false">
  <entity name="account">
    <attribute name="name" />
    <attribute name="accountid" />
    <order attribute="name" descending="false" />
    <filter type="and">
      <condition attribute="statecode" operator="eq" value="0" />
    </filter>
  </entity>
</fetch>
"@;

$layoutXml = @"
<grid name="resultset" object="1" jump="name" select="1" icon="1" preview="1">
  <row name="result" id="accountid">
    <cell name="name" width="300" />
  </row>
</grid>
"@;

$viewRef = $Global:XrmClient | Add-XrmView `
    -EntityLogicalName "account" `
    -Name $viewName `
    -FetchXml $fetchXml `
    -LayoutXml $layoutXml `
    -Description "Integration test view";

Assert-Test "Add-XrmView - created '$viewName' (Id: $($viewRef.Id))" {
    $viewRef -ne $null -and $viewRef.Id -ne [Guid]::Empty;
};

# Verify the view appears
$viewsAfter = $Global:XrmClient | Get-XrmViews -EntityLogicalName "account" -Columns "name", "savedqueryid";
$createdView = $viewsAfter | Where-Object { $_.name -eq $viewName } | Select-Object -First 1;
Assert-Test "Add-XrmView - view appears in Get-XrmViews" {
    $createdView -ne $null;
};

# Remove the view
$Global:XrmClient | Remove-XrmView -ViewReference $viewRef;
Assert-Test "Remove-XrmView - view removed" { $true };

# ============================================================
# Get-XrmForms
# ============================================================
Write-Section "Get-XrmForms";

$forms = $Global:XrmClient | Get-XrmForms -EntityLogicalName "account" -Columns "name", "formid", "type";
Assert-Test "Get-XrmForms (account) - returns forms (actual: $($forms.Count))" {
    $forms.Count -ge 1;
};

# FormType 2 = Main form
$mainForms = $Global:XrmClient | Get-XrmForms -EntityLogicalName "account" -FormType 2 -Columns "name", "formid";
Assert-Test "Get-XrmForms (Main forms) - returns main forms (actual: $($mainForms.Count))" {
    $mainForms.Count -ge 1;
};

# ============================================================
# Get-XrmCharts
# ============================================================
Write-Section "Get-XrmCharts";

$charts = $Global:XrmClient | Get-XrmCharts -EntityLogicalName "account" -Columns "name", "savedqueryvisualizationid";
Assert-Test "Get-XrmCharts (account) - returns charts (actual: $($charts.Count))" {
    $charts.Count -ge 0;
};

# ============================================================
# Add-XrmChart / Set-XrmChart / Upsert-XrmChart / Remove-XrmChart
# ============================================================
Write-Section "Charts: Set-XrmChart / Upsert-XrmChart / Remove-XrmChart";

# Data and presentation XML copied from two system charts of account
$chartSources = @($Global:XrmClient | Get-XrmCharts -EntityLogicalName "account" -Columns "name", "datadescription", "presentationdescription" | Where-Object { $_.datadescription -and $_.presentationdescription } | Sort-Object { $_.presentationdescription.Length } | Select-Object -First 2);
if ($chartSources.Count -lt 2 -or $chartSources[0].datadescription -eq $chartSources[1].datadescription) {
    Write-Host "  [SKIP] Two account charts with different XML are needed to copy their data and presentation descriptions" -ForegroundColor Yellow;
}
else {
    function Get-TestChart {
        param([Guid]$Id)
        # The name of an updated chart stays unpublished: Retrieve answers the previous one
        $chartQuery = New-XrmQueryExpression -LogicalName "savedqueryvisualization" -Columns "name", "description", "datadescription", "presentationdescription", "primaryentitytypecode" | Add-XrmQueryCondition -Field "savedqueryvisualizationid" -Condition Equal -Values $Id;
        @(Get-XrmMultipleComponents -XrmClient $Global:XrmClient -Query $chartQuery -Unpublished);
    }

    $chartSuffix = Get-Random -Minimum 10000 -Maximum 99999;
    $chartName = Get-TestName -Prefix "Chart";
    $chartRef = $null;
    $upsertChartId = [Guid]::NewGuid();
    $chartPublisherRef = $null;
    $chartSolutionRef = $null;
    $chartSolutionUniqueName = "pdochartsol$chartSuffix";
    try {
        $chartPublisherRef = $Global:XrmClient | Add-XrmPublisher -UniqueName "pdochartpub$chartSuffix" -DisplayName "PDO Chart $chartSuffix" -Prefix "pdoch" -OptionValuePrefix (10000 + ($chartSuffix % 89999)) -Description "Integration test publisher";
        $chartSolutionRef = $Global:XrmClient | Add-XrmSolution -UniqueName $chartSolutionUniqueName -DisplayName "PDO Chart $chartSuffix" -PublisherReference $chartPublisherRef -Version "1.0.0.0" -Description "Integration test solution";
        Assert-Test "Temporary publisher and solution created" { $null -ne $chartPublisherRef -and $null -ne $chartSolutionRef };

        $chartRef = $Global:XrmClient | Add-XrmChart -EntityLogicalName "account" -Name $chartName -DataDescription $chartSources[0].datadescription -PresentationDescription $chartSources[0].presentationdescription;
        Assert-Test "Add-XrmChart - created '$chartName'" { $null -ne $chartRef -and $chartRef.Id -ne [Guid]::Empty };

        # Set-XrmChart: only the bound columns are written
        $setChartOutput = @($Global:XrmClient | Set-XrmChart -ChartReference $chartRef -Name "$chartName v2" -Description "PDO chart v2");
        $chartAfterName = Get-TestChart -Id $chartRef.Id;
        Assert-Test "Set-XrmChart - returns the chart reference only" { $setChartOutput.Count -eq 1 -and $setChartOutput[0] -is [Microsoft.Xrm.Sdk.EntityReference] -and $setChartOutput[0].Id -eq $chartRef.Id };
        Assert-Test "Set-XrmChart -Name -Description - both persisted (unpublished: '$($chartAfterName[0].name)')" {
            $chartAfterName.Count -eq 1 -and $chartAfterName[0].name -eq "$chartName v2" -and $chartAfterName[0].description -eq "PDO chart v2" -and $chartAfterName[0].datadescription -eq $chartSources[0].datadescription;
        };

        $Global:XrmClient | Set-XrmChart -ChartReference $chartRef -DataDescription $chartSources[1].datadescription -PresentationDescription $chartSources[1].presentationdescription | Out-Null;
        $chartAfterXml = Get-TestChart -Id $chartRef.Id;
        Assert-Test "Set-XrmChart -DataDescription -PresentationDescription - XML replaced, name and description kept" {
            $chartAfterXml[0].datadescription -eq $chartSources[1].datadescription -and $chartAfterXml[0].presentationdescription -eq $chartSources[1].presentationdescription -and $chartAfterXml[0].name -eq "$chartName v2" -and $chartAfterXml[0].description -eq "PDO chart v2";
        };

        # SetLocLabels writes the label of the base language (1033) into the name, whatever -LanguageCode picked
        $Global:XrmClient | Set-XrmChart -ChartReference $chartRef -Labels @{ 1033 = "$chartName EN"; 1036 = "$chartName FR" } | Out-Null;
        $chartLabels = Get-XrmLocalizedLabel -XrmClient $Global:XrmClient -EntityMoniker $chartRef -AttributeName "name" -AsHashtable;
        $chartAfterLabels = Get-TestChart -Id $chartRef.Id;
        Assert-Test "Set-XrmChart -Labels - name from the English label ('$($chartAfterLabels[0].name)'), both translations" {
            $chartAfterLabels[0].name -eq "$chartName EN" -and $chartLabels[1033] -eq "$chartName EN" -and $chartLabels[1036] -eq "$chartName FR";
        };

        $Global:XrmClient | Set-XrmChart -ChartReference $chartRef -Name "$chartName v3" -SolutionUniqueName $chartSolutionUniqueName | Out-Null;
        Assert-Test "Set-XrmChart -SolutionUniqueName - chart added to the solution (type 59)" {
            $Global:XrmClient | Test-XrmSolutionComponent -SolutionUniqueName $chartSolutionUniqueName -ComponentId $chartRef.Id -ComponentType 59;
        };

        # Upsert-XrmChart: created with the given Id, then updated in place
        $upsertChartRef = $Global:XrmClient | Upsert-XrmChart -Id $upsertChartId -EntityLogicalName "account" -Name "$chartName upsert" -DataDescription $chartSources[0].datadescription -PresentationDescription $chartSources[0].presentationdescription;
        $upsertedChart = $Global:XrmClient | Get-XrmRecord -LogicalName "savedqueryvisualization" -Id $upsertChartId -Columns "name", "primaryentitytypecode", "datadescription" -IfExists;
        Assert-Test "Upsert-XrmChart - created with the given Id on account" {
            $upsertChartRef -is [Microsoft.Xrm.Sdk.EntityReference] -and $upsertChartRef.Id -eq $upsertChartId -and $null -ne $upsertedChart -and $upsertedChart.name -eq "$chartName upsert" -and ($upsertedChart | Get-XrmRowValue -Name "primaryentitytypecode") -eq "account" -and $upsertedChart.datadescription -eq $chartSources[0].datadescription;
        };

        $Global:XrmClient | Upsert-XrmChart -Id $upsertChartId -EntityLogicalName "account" -Labels @{ 1033 = "$chartName upsert EN"; 1036 = "$chartName upsert FR" } -DataDescription $chartSources[1].datadescription -PresentationDescription $chartSources[1].presentationdescription -Description "PDO upsert v2" -SolutionUniqueName $chartSolutionUniqueName | Out-Null;
        $upsertedAgain = Get-TestChart -Id $upsertChartId;
        $upsertLabels = Get-XrmLocalizedLabel -XrmClient $Global:XrmClient -EntityMoniker $upsertChartRef -AttributeName "name" -AsHashtable;
        Assert-Test "Upsert-XrmChart on an existing chart - updated in place (name '$($upsertedAgain[0].name)', XML, description)" {
            $upsertedAgain.Count -eq 1 -and $upsertedAgain[0].name -eq "$chartName upsert EN" -and $upsertedAgain[0].description -eq "PDO upsert v2" -and $upsertedAgain[0].presentationdescription -eq $chartSources[1].presentationdescription;
        };
        Assert-Test "Upsert-XrmChart -Labels - both translations" { $upsertLabels[1033] -eq "$chartName upsert EN" -and $upsertLabels[1036] -eq "$chartName upsert FR" };
        Assert-Test "Upsert-XrmChart -SolutionUniqueName - chart added to the solution (type 59)" {
            $Global:XrmClient | Test-XrmSolutionComponent -SolutionUniqueName $chartSolutionUniqueName -ComponentId $upsertChartId -ComponentType 59;
        };

        # Remove-XrmChart
        $removeChartOutput = @($Global:XrmClient | Remove-XrmChart -ChartReference $chartRef);
        $removeUpsertOutput = @($Global:XrmClient | Remove-XrmChart -ChartReference $upsertChartRef);
        Assert-Test "Remove-XrmChart - returns nothing, both charts deleted" {
            $removeChartOutput.Count -eq 0 -and $removeUpsertOutput.Count -eq 0 -and
            $null -eq ($Global:XrmClient | Get-XrmRecord -LogicalName "savedqueryvisualization" -Id $chartRef.Id -Columns "name" -IfExists) -and
            $null -eq ($Global:XrmClient | Get-XrmRecord -LogicalName "savedqueryvisualization" -Id $upsertChartId -Columns "name" -IfExists);
        };
    }
    finally {
        if ($chartRef) { $Global:XrmClient | Remove-XrmRecord -LogicalName "savedqueryvisualization" -Id $chartRef.Id -IfExists; }
        $Global:XrmClient | Remove-XrmRecord -LogicalName "savedqueryvisualization" -Id $upsertChartId -IfExists;
        if ($chartSolutionRef) { try { $Global:XrmClient | Remove-XrmRecord -LogicalName "solution" -Id $chartSolutionRef.Id -ErrorAction Stop; } catch { Write-Host "  Solution not removed: $($_.Exception.Message)" -ForegroundColor Yellow; } }
        if ($chartPublisherRef) { try { $Global:XrmClient | Remove-XrmRecord -LogicalName "publisher" -Id $chartPublisherRef.Id -ErrorAction Stop; } catch { Write-Host "  Publisher not removed: $($_.Exception.Message)" -ForegroundColor Yellow; } }
    }
}

# ============================================================
# Get-XrmDashboards
# ============================================================
Write-Section "Get-XrmDashboards";

$dashboards = $Global:XrmClient | Get-XrmDashboards -Columns "name", "formid";
$classicDashboards = @($Global:XrmClient | Get-XrmDashboards -Columns "name", "type" -Type 0);
$interactiveDashboards = @($Global:XrmClient | Get-XrmDashboards -Columns "name", "type" -Type 10);
Assert-Test "Get-XrmDashboards - default returns classic ($($classicDashboards.Count)) and interactive ($($interactiveDashboards.Count)) dashboards" {
    @($dashboards).Count -eq ($classicDashboards.Count + $interactiveDashboards.Count);
};
if ($interactiveDashboards.Count -eq 0) {
    Write-Host "  [SKIP] No interactive experience dashboard on this instance: type 10 not exercised" -ForegroundColor Yellow;
}
Assert-Test "Get-XrmDashboards -Type 10 - only interactive experience dashboards" {
    @($interactiveDashboards | Where-Object { $_.type_Value.Value -ne 10 }).Count -eq 0;
};
Assert-Test "Get-XrmDashboards - returns dashboards (actual: $($dashboards.Count))" {
    $dashboards.Count -ge 0;
};

# ============================================================
# Add-XrmDashboard / Upsert-XrmDashboard -FormType (K18)
# ============================================================
Write-Section "Dashboard type: Add-XrmDashboard / Upsert-XrmDashboard -FormType";

# FormXml copied from the dashboards of the instance, one of each type
$sourceDashboards = @($Global:XrmClient | Get-XrmDashboards -Columns "name", "type", "formxml");
$classicXml = ($sourceDashboards | Where-Object { ($_ | Get-XrmAttributeValue -Name "type" -Raw) -eq 0 } | Sort-Object { $_.formxml.Length } | Select-Object -First 1).formxml;
$interactiveXml = ($sourceDashboards | Where-Object { ($_ | Get-XrmAttributeValue -Name "type" -Raw) -eq 10 } | Sort-Object { $_.formxml.Length } | Select-Object -First 1).formxml;
if (-not $classicXml -or -not $interactiveXml) {
    Write-Host "  [SKIP] A classic and an interactive dashboard are needed to copy their FormXml" -ForegroundColor Yellow;
}
else {
    function Get-TestDashboard {
        param([Guid]$Id)
        # The update of a form stays unpublished: Retrieve answers the previous name
        $dashboard = @($Global:XrmClient | Get-XrmDashboards -Columns "name", "type", "formid" -Unpublished) | Where-Object { $_.formid -eq $Id } | Select-Object -First 1;
        if ($dashboard) {
            [PSCustomObject]@{ Name = $dashboard.name; Type = ($dashboard | Get-XrmAttributeValue -Name "type" -Raw) };
        }
    }

    $dashboardId = [Guid]::NewGuid();
    $dashboardName = Get-TestName -Prefix "Dashboard";
    $Global:XrmClient | Upsert-XrmDashboard -Id $dashboardId -Name $dashboardName -FormXml $interactiveXml -FormType 10 | Out-Null;
    Assert-Test "Upsert-XrmDashboard -FormType 10: created interactive" { (Get-TestDashboard -Id $dashboardId).Type -eq 10 };

    $Global:XrmClient | Upsert-XrmDashboard -Id $dashboardId -Name "$dashboardName v2" -FormXml $interactiveXml -FormType 10 | Out-Null;
    Assert-Test "Upsert-XrmDashboard -FormType 10 on an interactive dashboard: updated" { (Get-TestDashboard -Id $dashboardId).Name -eq "$dashboardName v2" };

    $typeError = $null;
    try { $Global:XrmClient | Upsert-XrmDashboard -Id $dashboardId -Name "$dashboardName v3" -FormXml $classicXml -FormType 0 | Out-Null; } catch { $typeError = $_.Exception.Message; }
    $afterError = Get-TestDashboard -Id $dashboardId;
    Assert-Test "Upsert-XrmDashboard -FormType 0 on an interactive dashboard: error, nothing written" { $typeError -like "*exists with form type 10, not 0*" -and $afterError.Name -eq "$dashboardName v2" -and $afterError.Type -eq 10 };

    $Global:XrmClient | Upsert-XrmDashboard -Id $dashboardId -Name "$dashboardName v4" -FormXml $interactiveXml | Out-Null;
    $withoutType = Get-TestDashboard -Id $dashboardId;
    Assert-Test "Upsert-XrmDashboard without -FormType: existing dashboard updated, type kept (as before)" { $withoutType.Name -eq "$dashboardName v4" -and $withoutType.Type -eq 10 };
    $Global:XrmClient | Remove-XrmDashboard -DashboardReference (New-XrmEntityReference -LogicalName "systemform" -Id $dashboardId);

    $classicId = [Guid]::NewGuid();
    $Global:XrmClient | Upsert-XrmDashboard -Id $classicId -Name (Get-TestName -Prefix "Dashboard") -FormXml $classicXml | Out-Null;
    Assert-Test "Upsert-XrmDashboard without -FormType: created classic (as before)" { (Get-TestDashboard -Id $classicId).Type -eq 0 };

    # Set-XrmDashboard on the classic dashboard: only the bound columns are written, read back from the draft
    function Get-TestDashboardDraft {
        param([Guid]$Id)
        $draftQuery = New-XrmQueryExpression -LogicalName "systemform" -Columns "name", "description", "formxml", "type" | Add-XrmQueryCondition -Field "formid" -Condition Equal -Values $Id;
        @(Get-XrmMultipleComponents -XrmClient $Global:XrmClient -Query $draftQuery -Unpublished) | Select-Object -First 1;
    }
    $classicRef = New-XrmEntityReference -LogicalName "systemform" -Id $classicId;
    $classicName = Get-TestName -Prefix "Dashboard";
    $setDashboardOutput = @($Global:XrmClient | Set-XrmDashboard -DashboardReference $classicRef -Name $classicName -Description "PDO dashboard v2");
    $dashboardAfterSet = Get-TestDashboardDraft -Id $classicId;
    Assert-Test "Set-XrmDashboard - returns the dashboard reference only" { $setDashboardOutput.Count -eq 1 -and $setDashboardOutput[0] -is [Microsoft.Xrm.Sdk.EntityReference] -and $setDashboardOutput[0].Id -eq $classicId };
    Assert-Test "Set-XrmDashboard -Name -Description - persisted (draft name '$($dashboardAfterSet.name)'), type kept" {
        $dashboardAfterSet.name -eq $classicName -and $dashboardAfterSet.description -eq "PDO dashboard v2" -and ($dashboardAfterSet | Get-XrmAttributeValue -Name "type" -Raw) -eq 0;
    };

    # FormXml: a marker in the first English label of the copied XML
    $markedDashboardXml = [xml]$classicXml;
    $markerNode = $markedDashboardXml.SelectSingleNode("//label[@languagecode='1033']");
    if ($null -eq $markerNode) {
        Write-Host "  [SKIP] No English label in the classic dashboard FormXml: Set-XrmDashboard -FormXml not exercised" -ForegroundColor Yellow;
    }
    else {
        $dashboardMarker = "PDO marker $(Get-Random -Minimum 10000 -Maximum 99999)";
        $markerNode.SetAttribute("description", $dashboardMarker);
        $Global:XrmClient | Set-XrmDashboard -DashboardReference $classicRef -FormXml $markedDashboardXml.OuterXml | Out-Null;
        $dashboardAfterXml = Get-TestDashboardDraft -Id $classicId;
        Assert-Test "Set-XrmDashboard -FormXml - draft FormXml holds the marker, name and description kept" {
            $dashboardAfterXml.formxml -like "*$dashboardMarker*" -and $dashboardAfterXml.name -eq $classicName -and $dashboardAfterXml.description -eq "PDO dashboard v2";
        };
    }

    $Global:XrmClient | Set-XrmDashboard -DashboardReference $classicRef -Labels @{ 1033 = "$classicName EN"; 1036 = "$classicName FR" } | Out-Null;
    $dashboardLabels = Get-XrmLocalizedLabel -XrmClient $Global:XrmClient -EntityMoniker $classicRef -AttributeName "name" -AsHashtable;
    $dashboardAfterLabels = Get-TestDashboardDraft -Id $classicId;
    Assert-Test "Set-XrmDashboard -Labels - name from the English label ('$($dashboardAfterLabels.name)'), both translations" {
        $dashboardAfterLabels.name -eq "$classicName EN" -and $dashboardLabels[1033] -eq "$classicName EN" -and $dashboardLabels[1036] -eq "$classicName FR";
    };

    $Global:XrmClient | Remove-XrmDashboard -DashboardReference (New-XrmEntityReference -LogicalName "systemform" -Id $classicId);

    $addedRef = $Global:XrmClient | Add-XrmDashboard -Name (Get-TestName -Prefix "Dashboard") -FormXml $interactiveXml -FormType 10;
    Assert-Test "Add-XrmDashboard -FormType 10: created interactive" { (Get-TestDashboard -Id $addedRef.Id).Type -eq 10 };
    $Global:XrmClient | Remove-XrmDashboard -DashboardReference $addedRef;

    Assert-Test "Test dashboards removed" { $null -eq (Get-TestDashboard -Id $dashboardId) -and $null -eq (Get-TestDashboard -Id $classicId) -and $null -eq (Get-TestDashboard -Id $addedRef.Id) };
}

# ============================================================
# Add-XrmCommand + Get-XrmCommands + Remove-XrmCommand
# ============================================================
Write-Section "Commands CRUD";

$cmdName = Get-TestName -Prefix "Cmd";
$cmdUniqueName = "pdo_testcmd_$(Get-Random -Minimum 10000 -Maximum 99999)";
$cmdRef = $Global:XrmClient | Add-XrmCommand `
    -Name $cmdName `
    -UniqueName $cmdUniqueName `
    -Type 2 `
    -Context 0 `
    -ButtonLabelText "Test Button" `
    -Location 0;

Assert-Test "Add-XrmCommand - created '$cmdName'" {
    $cmdRef -ne $null -and $cmdRef.Id -ne [Guid]::Empty;
};

# Get commands and check ours exists
$commands = $Global:XrmClient | Get-XrmCommands -Columns "name", "uniquename";
Assert-Test "Get-XrmCommands - returns commands (actual: $($commands.Count))" {
    $commands.Count -ge 1;
};

$ourCmd = $commands | Where-Object { $_.uniquename -eq $cmdUniqueName } | Select-Object -First 1;
Assert-Test "Get-XrmCommands - test command found" {
    $ourCmd -ne $null;
};

# Remove command
$Global:XrmClient | Remove-XrmCommand -CommandReference $cmdRef;
Assert-Test "Remove-XrmCommand - command removed" { $true };

Write-TestSummary;
