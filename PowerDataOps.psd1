@{
    RootModule = 'PowerDataOps'
    ModuleVersion = '2.0.0.82'
    GUID = 'bfa11058-d4b5-4300-b74a-cdc3d9560389'
    Author = 'Aymeric Mouillé'
    CompanyName = 'Unknown'
    Copyright = '(c) 2020 Aymeric Mouille. All rights reserved.'
    Description = 'PowerShell module for Microsoft Dataverse (ex Common Data Service) and Power Platform automation (Data Management, administration and DevOps activities)'
    # Windows PowerShell 5.1, or PowerShell 7.6 and later: the loader refuses 7.0 to 7.5 with a clear message (the manifest cannot say "5.1 or 7.6+", B30)
    PowerShellVersion = '5.1'
    CompatiblePSEditions = @('Desktop', 'Core')
    FunctionsToExport = '*'
    CmdletsToExport = '*'
    AliasesToExport = '*'
    PrivateData = @{
        PSData = @{
            Tags = 'Cds','PowerPlatform','DevOps','Xrm','D365','Dataverse','Dynamics'
            LicenseUri = 'https://licenses.nuget.org/MIT'
            ProjectUri = 'https://github.com/AymericM78/PowerDataOps'
        }
    }
}
