<#
    Static Test: comment-based help of the public cmdlets (S1, 2.0.0.77)
    The pages of documentation/commands are generated from it. For every exported *-Xrm* function:
    - the help block is parsed (a line starting with a dot drops it silently);
    - every parameter has a .PARAMETER entry and every .PARAMETER entry a parameter;
    - .OUTPUTS, .EXAMPLE and a .LINK to the command page are present, [OutputType] is declared;
    - the examples call existing commands with existing parameters.
    And no page of documentation/commands is left without a command.
    No Dataverse call.
#>
. "$PSScriptRoot\..\_TestConfig.ps1";

$commonParameters = [System.Management.Automation.PSCmdlet]::CommonParameters + [System.Management.Automation.PSCmdlet]::OptionalCommonParameters;
$commands = @(Get-Command -Module PowerDataOps -CommandType Function | Where-Object { $_.Name -like "*-Xrm*" } | Sort-Object Name);
$problems = @{
    NotParsed = [System.Collections.Generic.List[string]]::new(); Parameters = [System.Collections.Generic.List[string]]::new();
    Sections = [System.Collections.Generic.List[string]]::new(); OutputType = [System.Collections.Generic.List[string]]::new();
    Examples = [System.Collections.Generic.List[string]]::new();
};

foreach ($command in $commands) {
    $name = $command.Name;
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($command.ScriptBlock.File, [ref]$null, [ref]$null);
    $function = $ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq $name }, $true) | Select-Object -First 1;
    $help = $function.GetHelpContent();
    $synopsis = "$((Get-Help -Name $name).Synopsis)".Trim();
    if ($command.OutputType.Count -eq 0) {
        $problems.OutputType.Add($name);
    }
    if (-not $help -or $synopsis -eq $name -or $synopsis -like "$name *") {
        $problems.NotParsed.Add($name);
        continue;
    }

    # Parameters ("get_" methods: a parameter named Keys or Values would hide the dictionary properties)
    $parameterNames = @($command.Parameters.get_Keys() | Where-Object { $commonParameters -notcontains $_ });
    foreach ($parameterName in $parameterNames) {
        if (-not $help.Parameters.ContainsKey($parameterName.ToUpperInvariant()) -or -not "$($help.Parameters[$parameterName.ToUpperInvariant()])".Trim()) {
            $problems.Parameters.Add("$name -$parameterName not documented");
        }
    }
    foreach ($helpParameter in $help.Parameters.Keys) {
        if (-not ($parameterNames | Where-Object { $_.ToUpperInvariant() -eq $helpParameter })) {
            $problems.Parameters.Add("$name .PARAMETER $helpParameter has no parameter");
        }
    }

    # Sections
    $page = "https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/$name.md";
    $missingSections = @();
    if (-not "$($help.Description)".Trim()) { $missingSections += ".DESCRIPTION"; }
    if (-not (@($help.Outputs) | Where-Object { "$_".Trim() })) { $missingSections += ".OUTPUTS"; }
    if (@($help.Examples).Count -eq 0) { $missingSections += ".EXAMPLE"; }
    if (-not (@($help.Links) | Where-Object { "$_".Trim() -eq $page })) { $missingSections += ".LINK (command page)"; }
    if ($missingSections.Count -gt 0) {
        $problems.Sections.Add("$name : $($missingSections -join ', ')");
    }

    # Examples
    foreach ($example in @($help.Examples)) {
        $exampleAst = [System.Management.Automation.Language.Parser]::ParseInput("$example", [ref]$null, [ref]$null);
        foreach ($call in $exampleAst.FindAll({ param($node) $node -is [System.Management.Automation.Language.CommandAst] }, $true)) {
            $callName = $call.GetCommandName();
            if (-not $callName -or $callName -notlike "*-Xrm*") {
                continue;
            }
            $target = Get-Command -Name $callName -ErrorAction SilentlyContinue | Select-Object -First 1;
            if (-not $target) {
                $problems.Examples.Add("$name : unknown command $callName");
                continue;
            }
            if ($target.CommandType -eq "Alias") {
                $target = $target.ResolvedCommand;
            }
            foreach ($parameter in $call.CommandElements | Where-Object { $_ -is [System.Management.Automation.Language.CommandParameterAst] }) {
                $known = $target.Parameters.get_Values() | Where-Object { $_.Name -eq $parameter.ParameterName -or $_.Aliases -contains $parameter.ParameterName };
                if (-not $known -and $commonParameters -notcontains $parameter.ParameterName) {
                    $problems.Examples.Add("$name : $callName has no parameter -$($parameter.ParameterName)");
                }
            }
        }
    }
}

Write-Section "Help of the $($commands.Count) public cmdlets";
Assert-Test "Help block parsed (no line starting with a dot)" { $problems.NotParsed.Count -eq 0 };
$problems.NotParsed | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkGray };
Assert-Test "One .PARAMETER per parameter, none without parameter" { $problems.Parameters.Count -eq 0 };
$problems.Parameters | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkGray };
Assert-Test ".DESCRIPTION, .OUTPUTS, .EXAMPLE and .LINK to the command page" { $problems.Sections.Count -eq 0 };
$problems.Sections | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkGray };
Assert-Test "[OutputType] declared" { $problems.OutputType.Count -eq 0 };
$problems.OutputType | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkGray };
Assert-Test "Examples call existing commands and parameters" { $problems.Examples.Count -eq 0 };
$problems.Examples | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkGray };

Write-Section "Generated pages";
$commandsPath = [System.IO.Path]::Combine($PSScriptRoot, "..", "..", "documentation", "commands");
$orphanPages = @(Get-ChildItem -LiteralPath $commandsPath -Filter "*.md" | Where-Object { $commands.Name -notcontains $_.BaseName } | ForEach-Object { $_.Name });
Assert-Test "No page without a command (aliases have none)" { $orphanPages.Count -eq 0 };
$orphanPages | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkGray };

Write-TestSummary;
