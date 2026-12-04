# Installing `PowerDataOps` Module

## Overview

By default, modules are installed from the [PowerShell Gallery](https://www.powershellgallery.com/), which is the central repository for accessing published PowerShell modules (equivalent to NuGet for .NET, npm for JavaScript, etc.). With the [`Install-Module`](https://docs.microsoft.com/en-us/powershell/module/powershellget/install-module) cmdlet, users can specify which modules they want to install; in addition, users can provide the `-Repository` parameter to specify which repository they want to install modules from (if this parameter isn't provided, then the cmdlet defaults to using PowerShell Gallery).

## Requirements

- **Windows PowerShell 5.1**, or **PowerShell 7.6 or later** (Windows, Linux, macOS). Since 2.0.0.79 the module refuses to import in PowerShell 7.0 to 7.5: it uses the WCF, Newtonsoft.Json and cryptography assemblies that PowerShell 7.6 provides, instead of shipping its own copies.
- Some commands need Windows: SolutionPackager (`Invoke-XrmSolutionPackager`, `Backup-XrmSolutionsBuild`), Excel and the browser commands. They fail with an explicit message elsewhere.

## Registering Repositories

In some cases, users will need to install modules from a different repository than the PowerShell Gallery -- this can be a new endpoint, or even a local folder containing `.nupkg` files. In either case, the [`Register-PSRepository`](https://docs.microsoft.com/en-us/powershell/module/powershellget/register-psrepository) cmdlet should be used to create a new local repository that can be used to install modules from.

Below is an example of registering a new repository from a local folder containing `.nupkg` files:

```Powershell
Register-PSRepository -Name "{{repository_name}}" -SourceLocation "{{folder_with_nupkg_files}}" -PackageManagementProvider NuGet -InstallationPolicy Trusted
```

## Installing Module

To install PowerDataOps module from the PowerShell Gallery, run the following command:

```Powershell
Install-Module -Name "PowerDataOps"
```

To install PowerDataOps module from a specific repository, run the following command:

```Powershell
Install-Module -Name "PowerDataOps" -Repository "{{repository_name}}"
```

## Next steps

- [PowerDataOps usage](https://github.com/AymericM78/PowerDataOps/blob/main/documentation/usage.md)
- [Samples](https://github.com/AymericM78/PowerDataOps/tree/main/documentation/samples)