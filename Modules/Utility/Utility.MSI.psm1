####################################################################################################
<#
.SYNOPSIS
    Gets the properties of an MSI file.
.DESCRIPTION
    Opens the MSI database read-only through the Windows Installer COM object and reads the Property table in one pass.
    The Summary Information stream is read too, because it holds the Package Code, the platform and the title.
    Every property is returned as an object with a Source, a Name and a Value. Use -Name to return only specific Property table properties.
    This works for signed and unsigned MSI files alike, because the digital signature does not change the Property table.
    The MSI file is not modified, installed or executed.
.EXAMPLE
    Get-MSIProperty -Path 'C:\Demo\Setup.msi'
.EXAMPLE
    (Get-MSIProperty -Path 'C:\Demo\Setup.msi' -Name 'ProductCode').Value
.INPUTS
    [System.String]
.OUTPUTS
    [System.Management.Automation.PSCustomObject[]]
.NOTES
    This script is part of the Application Delivery Assistant. Copyright (C) Iotana. Licensed under the Apache License 2.0.
    Version         : 6.12.0
    Author          : Imraan Iotana
    Creation Date   : October 2026
    Last Update     : October 2026
#>
####################################################################################################
function Get-MSIProperty {
    [CmdletBinding()]
    [OutputType([System.Management.Automation.PSCustomObject[]])]
    param (
        [Parameter(Mandatory=$true,HelpMessage='The path of the MSI file.')]
        [ValidateNotNullOrEmpty()]
        [System.String]$Path,

        [Parameter(Mandatory=$false,HelpMessage='Only return the Property table properties with these names.')]
        [System.String[]]$Name,

        [Parameter(Mandatory=$false,HelpMessage='Do not return the Summary Information properties.')]
        [System.Management.Automation.SwitchParameter]$ExcludeSummaryInformation
    )

    # PREPARATION
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { throw "The MSI file does not exist: $Path" }
    $Path = (Resolve-Path -LiteralPath $Path).ProviderPath
    [System.Collections.Generic.List[System.Object]]$Properties = New-Object -TypeName 'System.Collections.Generic.List[System.Object]'
    [System.Object]$Installer = $null
    [System.Object]$Database = $null
    [System.Object]$View = $null
    [System.Object]$Summary = $null
    # The Windows Installer COM object is late-bound, so its members are invoked through reflection
    [System.Reflection.BindingFlags]$InvokeMethod = 'InvokeMethod'
    [System.Reflection.BindingFlags]$GetProperty = 'GetProperty'

    try {
        # EXECUTION - OPEN THE DATABASE (read-only = 0)
        $Installer = New-Object -ComObject WindowsInstaller.Installer
        $Database = $Installer.GetType().InvokeMember('OpenDatabase', $InvokeMethod, $null, $Installer, @($Path, 0))

        # EXECUTION - PROPERTY TABLE
        $View = $Database.GetType().InvokeMember('OpenView', $InvokeMethod, $null, $Database, @('SELECT `Property`, `Value` FROM `Property`'))
        [void]$View.GetType().InvokeMember('Execute', $InvokeMethod, $null, $View, $null)
        while ($true) {
            [System.Object]$Record = $View.GetType().InvokeMember('Fetch', $InvokeMethod, $null, $View, $null)
            if ($null -eq $Record) { break }
            try {
                [System.String]$PropertyName = [System.String]$Record.GetType().InvokeMember('StringData', $GetProperty, $null, $Record, @(1))
                [System.String]$PropertyValue = [System.String]$Record.GetType().InvokeMember('StringData', $GetProperty, $null, $Record, @(2))
                if ($Name -and ($PropertyName -notin $Name)) { continue }
                $Properties.Add([PSCustomObject]@{ Source = 'Property'; Name = $PropertyName; Value = $PropertyValue })
            }
            finally {
                [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($Record)
            }
        }
        [void]$View.GetType().InvokeMember('Close', $InvokeMethod, $null, $View, $null)

        # EXECUTION - SUMMARY INFORMATION
        if (-not $ExcludeSummaryInformation.IsPresent -and -not $Name) {
            $Summary = $Database.SummaryInformation(0)
            [System.Collections.Specialized.OrderedDictionary]$SummaryIds = [ordered]@{ Title = 2; Subject = 3; Author = 4; Comments = 6; Template = 7; PackageCode = 9 }
            foreach ($SummaryName in $SummaryIds.Keys) {
                $Properties.Add([PSCustomObject]@{ Source = 'Summary'; Name = $SummaryName; Value = [System.String]$Summary.Property($SummaryIds[$SummaryName]) })
            }
        }

        # POST-EXECUTION
        $Properties.ToArray()
    }
    finally {
        # Release the COM objects in reverse order to avoid lingering file handles on the MSI
        foreach ($ComObject in @($Summary, $View, $Database, $Installer)) {
            if ($null -ne $ComObject) { [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($ComObject) }
        }
    }
}

### END OF FUNCTION
####################################################################################################
