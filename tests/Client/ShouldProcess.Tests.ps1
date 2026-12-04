<#
    Static Test: -WhatIf / -Confirm coverage
    - Invoke-XrmRequest declares SupportsShouldProcess: every write of the module goes through it.
    - A write cmdlet (Add, Set, Remove, Update, Upsert...) that calls a cmdlet declaring SupportsShouldProcess declares it too,
      so that callers can pass -WhatIf to it (preference variables do not flow from a script into a module).
      New and Export cmdlets too, unless every request they send through Invoke-XrmRequest is read-only (M10).
    - No direct SDK write call (Execute, Create, Update, Delete, Associate, Disassociate) outside Invoke-XrmRequest
      and Invoke-XrmParallelRequests (whose workers run where the module is not loaded).
    - No direct Web API call (ExecuteWebRequest) outside Invoke-XrmWebApiRequestInternal, which asks ShouldProcess for the writes.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$srcPath = Join-Path $PSScriptRoot "..\..\src" | Resolve-Path;
$writeVerbs = @("Add", "Set", "Remove", "Update", "Upsert", "Import", "Uninstall", "Publish", "Enable", "Disable", "Copy", "Clear", "Join", "Split", "Merge", "Sync", "Start", "Send", "Share", "Revoke", "Apply", "Backup", "Restore", "Invoke");
# New and Export are mostly local constructors and reads: checked too, but a call to Invoke-XrmRequest counts as a write
# only when one of the requests the function builds is not read-only (M10: New-XrmEmail, Export-XrmRecordToWord wrote without it)
$mostlyReadVerbs = @("New", "Export");
$module = Get-Module PowerDataOps;

function Test-OnlyReadRequests {
    param($FunctionAst)
    # Typed SDK requests are not inspected: count them as writes
    $typedRequests = $FunctionAst.FindAll({
            ($args[0] -is [System.Management.Automation.Language.TypeExpressionAst] -or $args[0] -is [System.Management.Automation.Language.TypeConstraintAst]) -and $args[0].TypeName.Name -like "*Request"
        }, $true);
    $newObjectRequests = $FunctionAst.FindAll({
            $args[0] -is [System.Management.Automation.Language.CommandAst] -and $args[0].GetCommandName() -eq "New-Object" -and $args[0].Extent.Text -like "*Request*"
        }, $true);
    if ($typedRequests.Count -gt 0 -or $newObjectRequests.Count -gt 0) {
        return $false;
    }
    $requestNames = @($FunctionAst.FindAll({ $args[0] -is [System.Management.Automation.Language.CommandAst] -and $args[0].GetCommandName() -eq "New-XrmRequest" }, $true) | ForEach-Object {
            $elements = $_.CommandElements;
            for ($i = 1; $i -lt $elements.Count - 1; $i++) {
                if ($elements[$i] -is [System.Management.Automation.Language.CommandParameterAst] -and $elements[$i].ParameterName -eq "Name") {
                    if ($elements[$i + 1] -is [System.Management.Automation.Language.StringConstantExpressionAst]) { $elements[$i + 1].Value; } else { "<dynamic>"; }
                }
            }
        });
    if ($requestNames.Count -eq 0 -or $requestNames -contains "<dynamic>") {
        return $false;
    }
    foreach ($requestName in $requestNames) {
        $isReadOnly = & $module { param($name) Test-XrmReadOnlyRequestInternal -Request ([Microsoft.Xrm.Sdk.OrganizationRequest]::new($name)) } $requestName;
        if (-not $isReadOnly) {
            return $false;
        }
    }
    return $true;
}

$functions = @{};
foreach ($file in Get-ChildItem -Path $srcPath -Recurse -Include "*.ps1") {
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$null, [ref]$null);
    $ast.FindAll({ $args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true) | ForEach-Object {
        $binding = $_.Body.ParamBlock.Attributes | Where-Object { $_.TypeName.Name -eq "CmdletBinding" };
        $supports = $null -ne ($binding.NamedArguments | Where-Object { $_.ArgumentName -eq "SupportsShouldProcess" });
        $functions[$_.Name] = [PSCustomObject]@{ Name = $_.Name; Ast = $_; Supports = $supports; File = $file.FullName.Substring($srcPath.Path.Length + 1) };
    };
}

Write-Section "Invoke-XrmRequest";
Assert-Test "Invoke-XrmRequest declares SupportsShouldProcess" { $functions["Invoke-XrmRequest"].Supports };
Assert-Test "Invoke-XrmWebApiRequestInternal declares SupportsShouldProcess" { $functions["Invoke-XrmWebApiRequestInternal"].Supports };

Write-Section "Write cmdlets pass -WhatIf on";
$missing = [System.Collections.Generic.List[string]]::new();
foreach ($function in $functions.Values) {
    $verb = $function.Name.Split("-")[0];
    if (($writeVerbs -notcontains $verb -and $mostlyReadVerbs -notcontains $verb) -or $function.Supports -or $function.File -like "_Internals*") {
        continue;
    }
    $calledWriters = @($function.Ast.FindAll({ $args[0] -is [System.Management.Automation.Language.CommandAst] }, $true) | ForEach-Object { $_.GetCommandName() } | Where-Object { $_ -and $functions.ContainsKey($_) -and $functions[$_].Supports } | Select-Object -Unique);
    if ($mostlyReadVerbs -contains $verb -and $calledWriters -contains "Invoke-XrmRequest" -and (Test-OnlyReadRequests -FunctionAst $function.Ast)) {
        $calledWriters = @($calledWriters | Where-Object { $_ -ne "Invoke-XrmRequest" });
    }
    if ($calledWriters.Count -gt 0) {
        $missing.Add("$($function.Name) (calls $($calledWriters -join ', '))");
    }
}
$missing | ForEach-Object { Write-Host "    missing SupportsShouldProcess: $_" -ForegroundColor Yellow; };
Assert-Test "Every write cmdlet calling a ShouldProcess cmdlet declares SupportsShouldProcess ($($missing.Count) missing)" { $missing.Count -eq 0 };

Write-Section "No direct SDK write";
$directCalls = [System.Collections.Generic.List[string]]::new();
foreach ($function in $functions.Values) {
    if ($function.Name -in @("Invoke-XrmRequest", "Invoke-XrmParallelRequests")) {
        continue;
    }
    $function.Ast.FindAll({
            $args[0] -is [System.Management.Automation.Language.InvokeMemberExpressionAst] -and
            -not $args[0].Static -and
            $args[0].Member.Value -in @("Execute", "Create", "Update", "Delete", "Associate", "Disassociate")
        }, $true) | ForEach-Object {
        $directCalls.Add("$($function.File):$($_.Extent.StartLineNumber) $($_.Extent.Text)");
    };
}
$directCalls | ForEach-Object { Write-Host "    direct SDK call: $_" -ForegroundColor Yellow; };
Assert-Test "No direct SDK write outside Invoke-XrmRequest ($($directCalls.Count) found)" { $directCalls.Count -eq 0 };

$webApiCalls = [System.Collections.Generic.List[string]]::new();
foreach ($function in $functions.Values) {
    if ($function.Name -eq "Invoke-XrmWebApiRequestInternal") {
        continue;
    }
    $function.Ast.FindAll({
            $args[0] -is [System.Management.Automation.Language.InvokeMemberExpressionAst] -and
            -not $args[0].Static -and
            $args[0].Member.Value -in @("ExecuteWebRequest", "ExecuteWebRequestAsync")
        }, $true) | ForEach-Object {
        $webApiCalls.Add("$($function.File):$($_.Extent.StartLineNumber) $($_.Extent.Text)");
    };
}
$webApiCalls | ForEach-Object { Write-Host "    direct Web API call: $_" -ForegroundColor Yellow; };
Assert-Test "No direct Web API call outside Invoke-XrmWebApiRequestInternal ($($webApiCalls.Count) found)" { $webApiCalls.Count -eq 0 };

Write-TestSummary;
