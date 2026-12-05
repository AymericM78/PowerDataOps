<#
    Fixed table of the classic solution component types: type code => name, as the platform reads it in RemoveActiveCustomizations and
    msdyn_componentlayer.msdyn_solutioncomponentname: the schema name of the table (OptionSet, SdkMessageProcessingStep, Template...),
    case-sensitive. Before 2.0.0.81 several names had spaces ("Option Set", "Plugin Assembly", "Canvas App"): the platform answered
    "Invalid Platform Name" or found no layer (M21). Checked on the test instance on 2026-12-05 for every type that had a component there;
    the others are the schema names of their tables. Types that are not tables (4 to 8, 11 to 13, 21) keep their former names.
    Get-XrmSolutionComponentName returns these names with -PlatformName only: by default it keeps its former output (legacy table below).
    Types added by solution-aware tables (connection references, custom APIs...) are not here: their code depends on the
    organization and is read from solutioncomponentdefinition (see Get-XrmSolutionComponentType).
#>
function Get-XrmSolutionComponentTypeTableInternal {
    $componentTypeDefinitions = @{};
    $componentTypeDefinitions[1] = "Entity";
    $componentTypeDefinitions[2] = "Attribute";
    $componentTypeDefinitions[3] = "Relationship";
    $componentTypeDefinitions[4] = "Attribute Picklist Value";
    $componentTypeDefinitions[5] = "Attribute Lookup Value";
    $componentTypeDefinitions[6] = "View Attribute";
    $componentTypeDefinitions[7] = "Localized Label";
    $componentTypeDefinitions[8] = "Relationship Extra Condition";
    $componentTypeDefinitions[9] = "OptionSet";
    $componentTypeDefinitions[10] = "EntityRelationship";
    $componentTypeDefinitions[11] = "Entity Relationship Role";
    $componentTypeDefinitions[12] = "Entity Relationship Relationships";
    $componentTypeDefinitions[13] = "Managed Property";
    $componentTypeDefinitions[14] = "EntityKey";
    $componentTypeDefinitions[16] = "Privilege";
    $componentTypeDefinitions[17] = "PrivilegeObjectTypeCode";
    $componentTypeDefinitions[18] = "Index";
    $componentTypeDefinitions[20] = "Role";
    $componentTypeDefinitions[21] = "Role Privilege";
    $componentTypeDefinitions[22] = "DisplayString";
    $componentTypeDefinitions[23] = "DisplayStringMap";
    $componentTypeDefinitions[24] = "Form";
    $componentTypeDefinitions[25] = "Organization";
    $componentTypeDefinitions[26] = "SavedQuery";
    $componentTypeDefinitions[29] = "Workflow";
    $componentTypeDefinitions[31] = "Report";
    $componentTypeDefinitions[32] = "ReportEntity";
    $componentTypeDefinitions[33] = "ReportCategory";
    $componentTypeDefinitions[34] = "ReportVisibility";
    $componentTypeDefinitions[35] = "Attachment";
    $componentTypeDefinitions[36] = "Template";
    $componentTypeDefinitions[37] = "ContractTemplate";
    $componentTypeDefinitions[38] = "KbArticleTemplate";
    $componentTypeDefinitions[39] = "MailMergeTemplate";
    $componentTypeDefinitions[44] = "DuplicateRule";
    $componentTypeDefinitions[45] = "DuplicateRuleCondition";
    $componentTypeDefinitions[46] = "EntityMap";
    $componentTypeDefinitions[47] = "AttributeMap";
    $componentTypeDefinitions[48] = "RibbonCommand";
    $componentTypeDefinitions[49] = "RibbonContextGroup";
    $componentTypeDefinitions[50] = "RibbonCustomization";
    $componentTypeDefinitions[52] = "RibbonRule";
    $componentTypeDefinitions[53] = "RibbonTabToCommandMap";
    $componentTypeDefinitions[55] = "RibbonDiff";
    $componentTypeDefinitions[59] = "SavedQueryVisualization";
    $componentTypeDefinitions[60] = "SystemForm";
    $componentTypeDefinitions[61] = "WebResource";
    $componentTypeDefinitions[62] = "SiteMap";
    $componentTypeDefinitions[63] = "ConnectionRole";
    $componentTypeDefinitions[64] = "ComplexControl";
    $componentTypeDefinitions[66] = "CustomControl";
    $componentTypeDefinitions[68] = "CustomControlDefaultConfig";
    $componentTypeDefinitions[65] = "HierarchyRule";
    $componentTypeDefinitions[70] = "FieldSecurityProfile";
    $componentTypeDefinitions[71] = "FieldPermission";
    $componentTypeDefinitions[80] = "AppModule";
    $componentTypeDefinitions[90] = "PluginType";
    $componentTypeDefinitions[91] = "PluginAssembly";
    $componentTypeDefinitions[92] = "SdkMessageProcessingStep";
    $componentTypeDefinitions[93] = "SdkMessageProcessingStepImage";
    $componentTypeDefinitions[95] = "ServiceEndpoint";
    $componentTypeDefinitions[150] = "RoutingRule";
    $componentTypeDefinitions[151] = "RoutingRuleItem";
    $componentTypeDefinitions[152] = "SLA";
    $componentTypeDefinitions[153] = "SLAItem";
    $componentTypeDefinitions[154] = "ConvertRule";
    $componentTypeDefinitions[155] = "ConvertRuleItem";
    $componentTypeDefinitions[161] = "MobileOfflineProfile";
    $componentTypeDefinitions[162] = "MobileOfflineProfileItem";
    $componentTypeDefinitions[165] = "SimilarityRule";
    $componentTypeDefinitions[166] = "Data Source Mapping";
    $componentTypeDefinitions[201] = "SdkMessage";
    $componentTypeDefinitions[202] = "SdkMessageFilter";
    $componentTypeDefinitions[203] = "SdkMessagePair";
    $componentTypeDefinitions[204] = "SdkMessageRequest";
    $componentTypeDefinitions[205] = "SdkMessageRequestField";
    $componentTypeDefinitions[206] = "SdkMessageResponse";
    $componentTypeDefinitions[207] = "SdkMessageResponseField";
    $componentTypeDefinitions[208] = "ImportMap";
    $componentTypeDefinitions[210] = "WebWizard";
    $componentTypeDefinitions[300] = "CanvasApp";
    $componentTypeDefinitions[371] = "Connector";
    $componentTypeDefinitions[372] = "Connector";
    $componentTypeDefinitions[380] = "EnvironmentVariableDefinition";
    $componentTypeDefinitions[381] = "EnvironmentVariableValue";
    $componentTypeDefinitions[400] = "msdyn_AITemplate";
    $componentTypeDefinitions[401] = "msdyn_AIModel";
    $componentTypeDefinitions[402] = "msdyn_AIConfiguration";
    $componentTypeDefinitions[430] = "EntityAnalyticsConfig";
    $componentTypeDefinitions[431] = "AttributeImageConfig";
    $componentTypeDefinitions[432] = "EntityImageConfig";
    $componentTypeDefinitions;
}

<#
    .SYNOPSIS
    Names of the table before 2.0.0.81, where they differ from the platform names (M21): returned by Get-XrmSolutionComponentName
    without -PlatformName (its output is kept), and accepted as input.
#>
function Get-XrmSolutionComponentLegacyNameTableInternal {
    return @{
        9 = "Option Set";
        22 = "Display String";
        23 = "Display String Map";
        32 = "Report Entity";
        33 = "Report Category";
        34 = "Report Visibility";
        36 = "Email Template";
        37 = "Contract Template";
        38 = "KB Article Template";
        39 = "Mail Merge Template";
        44 = "Duplicate Rule";
        45 = "Duplicate Rule Condition";
        46 = "Entity Map";
        47 = "Attribute Map";
        48 = "Ribbon Command";
        49 = "Ribbon Context Group";
        50 = "Ribbon Customization";
        52 = "Ribbon Rule";
        53 = "Ribbon Tab To Command Map";
        55 = "Ribbon Diff";
        63 = "Connection Role";
        64 = "Complex Control";
        65 = "Hierarchy Rule";
        66 = "Custom Control";
        68 = "Custom Control Default Config";
        70 = "Field Security Profile";
        71 = "Field Permission";
        90 = "Plugin Type";
        91 = "Plugin Assembly";
        92 = "SDK Message Processing Step";
        93 = "SDK Message Processing Step Image";
        95 = "Service Endpoint";
        150 = "Routing Rule";
        151 = "Routing Rule Item";
        153 = "SLA Item";
        154 = "Convert Rule";
        155 = "Convert Rule Item";
        161 = "Mobile Offline Profile";
        162 = "Mobile Offline Profile Item";
        165 = "Similarity Rule";
        201 = "SDKMessage";
        202 = "SDKMessageFilter";
        208 = "Import Map";
        300 = "Canvas App";
        380 = "Environment Variable Definition";
        381 = "Environment Variable Value";
        400 = "AI Project Type";
        401 = "AI Project";
        402 = "AI Configuration";
        430 = "Entity Analytics Configuration";
        431 = "Attribute Image Configuration";
        432 = "Entity Image Configuration";
    };
}

<#
    .SYNOPSIS
    Platform name of a solution component type, from its current name or a former one ("Option Set" => "OptionSet").

    .DESCRIPTION
    Spaces and case are ignored, then the former names are looked up ("Email Template" => "Template"). An unknown name is returned unchanged (solution-aware tables).

    .PARAMETER Name
    Component type name given by the caller.
#>
function Resolve-XrmSolutionComponentNameInternal {
    param(
        [string]
        $Name
    )

    if ([string]::IsNullOrWhiteSpace($Name)) {
        return $Name;
    }
    $table = Get-XrmSolutionComponentTypeTableInternal;
    $compactName = $Name -replace '\s', '';
    foreach ($entry in $table.GetEnumerator()) {
        if (($entry.Value -replace '\s', '') -eq $compactName) {
            return $entry.Value;
        }
    }
    $legacyNames = Get-XrmSolutionComponentLegacyNameTableInternal;
    foreach ($entry in $legacyNames.GetEnumerator()) {
        if ($entry.Value -eq $Name.Trim()) {
            return $table[$entry.Key];
        }
    }
    return $Name;
}
