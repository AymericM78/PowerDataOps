<#
    .SYNOPSIS
    Build a MoneyAttributeMetadata for a Dataverse column.

    .DESCRIPTION
    Creates a configured Microsoft.Xrm.Sdk.Metadata.MoneyAttributeMetadata object
    that can be passed to Add-XrmColumn.

    .PARAMETER LogicalName
    Column logical name.

    .PARAMETER SchemaName
    Column schema name.

    .PARAMETER DisplayName
    Column display name.

    .PARAMETER Precision
    Decimal precision (0 to 4). Given alone, PrecisionSource is set to 0 so that the platform uses it.

    .PARAMETER MinValue
    Minimum accepted value.

    .PARAMETER MaxValue
    Maximum accepted value.

    .PARAMETER Description
    Column description label.

    .PARAMETER RequiredLevel
    Required level. Default: None.

    .PARAMETER EnableForInteractiveExperience
    Enables the column for interactive dashboards (sets IsGlobalFilterEnabled and IsSortableEnabled).

    .PARAMETER LanguageCode
    Label language code. Default: 1033.

    .PARAMETER PrecisionSource
    Where the precision comes from: 0 = the Precision parameter, 1 = the pricing decimal precision of the organization, 2 = the precision of the currency of the record.
    Default: 0 when Precision is given, else not set (the platform default applies). Before 2.0.0.81 it was never set, so Precision could be ignored (B14).

    .OUTPUTS
    Microsoft.Xrm.Sdk.Metadata.MoneyAttributeMetadata.

    .EXAMPLE
    $attribute = New-XrmMoneyColumn -LogicalName "new_amount" -SchemaName "new_Amount" -DisplayName "Amount";
    Add-XrmColumn -EntityLogicalName "account" -Attribute $attribute;

    .LINK
    https://github.com/AymericM78/PowerDataOps/blob/main/documentation/commands/New-XrmMoneyColumn.md

    .LINK
    https://learn.microsoft.com/power-apps/developer/data-platform/define-custom-columns
#>
function New-XrmMoneyColumn {
    [CmdletBinding()]
    [OutputType([Microsoft.Xrm.Sdk.Metadata.MoneyAttributeMetadata])]
    param
    (
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]
        $LogicalName,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]
        $SchemaName,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]
        $DisplayName,

        [Parameter(Mandatory = $false)]
        [ValidateRange(0, 4)]
        [int]
        $Precision = 2,

        [Parameter(Mandatory = $false)]
        [decimal]
        $MinValue = 0,

        [Parameter(Mandatory = $false)]
        [decimal]
        $MaxValue = 1000000000,

        [Parameter(Mandatory = $false)]
        [string]
        $Description,

        [Parameter(Mandatory = $false)]
        [Microsoft.Xrm.Sdk.Metadata.AttributeRequiredLevel]
        $RequiredLevel = [Microsoft.Xrm.Sdk.Metadata.AttributeRequiredLevel]::None,

        [Parameter(Mandatory = $false)]
        [switch]
        $EnableForInteractiveExperience,

        [Parameter(Mandatory = $false)]
        [int]
        $LanguageCode = 1033,

        [Parameter(Mandatory = $false)]
        [ValidateRange(0, 2)]
        [int]
        $PrecisionSource
    )
    begin {
        $StopWatch = [System.Diagnostics.Stopwatch]::StartNew();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Start -Parameters ($MyInvocation.MyCommand.Parameters);
    }
    process {
        $attribute = [Microsoft.Xrm.Sdk.Metadata.MoneyAttributeMetadata]::new();
        $attribute.LogicalName = $LogicalName;
        $attribute.SchemaName = $SchemaName;
        $attribute.DisplayName = New-XrmLabel -Text $DisplayName -LanguageCode $LanguageCode;
        $attribute.Precision = $Precision;
        if ($PSBoundParameters.ContainsKey('PrecisionSource')) {
            $attribute.PrecisionSource = $PrecisionSource;
        }
        elseif ($PSBoundParameters.ContainsKey('Precision')) {
            $attribute.PrecisionSource = 0;
        }
        $attribute.MinValue = $MinValue;
        $attribute.MaxValue = $MaxValue;
        $attribute.RequiredLevel = [Microsoft.Xrm.Sdk.Metadata.AttributeRequiredLevelManagedProperty]::new($RequiredLevel);

        if (-not [string]::IsNullOrWhiteSpace($Description)) {
            $attribute.Description = New-XrmLabel -Text $Description -LanguageCode $LanguageCode;
        }

        if ($EnableForInteractiveExperience.IsPresent) {
            $attribute.IsGlobalFilterEnabled = [Microsoft.Xrm.Sdk.BooleanManagedProperty]::new($true);
            $attribute.IsSortableEnabled = [Microsoft.Xrm.Sdk.BooleanManagedProperty]::new($true);
        }

        $attribute;
    }
    end {
        $StopWatch.Stop();
        Trace-XrmFunction -Name $MyInvocation.MyCommand.Name -Stage Stop -StopWatch $StopWatch;
    }
}

# Module-qualified: an alias resolves its target from the scope of the caller (B31)
Set-Alias -Name New-MoneyColumn -Value PowerDataOps\New-XrmMoneyColumn -WhatIf:$false;
Export-ModuleMember -Function New-XrmMoneyColumn -Alias *;
