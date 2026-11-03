####################################################################################################
<#
.SYNOPSIS
    Imports the MSI Properties feature into the General sub-tab.
.DESCRIPTION
    This function imports the MSI Properties feature into the General sub-tab by creating a new GroupBox and adding it to the specified parent TabPage.
    It provides an MSI file selection field and buttons for showing the properties, copying the GUID and creating a text report of the selected MSI file.
.EXAMPLE
    Import-FeatureMSIProperties -InputObject $MyApplicationObject -ParentTabPage $MyTabPage
.INPUTS
    [PSCustomObject]
    [System.Windows.Forms.TabPage]
    [System.Windows.Forms.GroupBox]
.OUTPUTS
    [System.Windows.Forms.GroupBox]
.NOTES
    This script is part of the Application Delivery Assistant.
    Version         : 6.12.1
    Author          : Imraan Iotana
    Creation Date   : October 2026
    Last Update     : November 2026
#>
####################################################################################################
function Import-FeatureMSIProperties {
    [CmdletBinding()]
    [OutputType([System.Windows.Forms.GroupBox])]
    param (
        [Parameter(Mandatory=$true,HelpMessage='The ApplicationObject containing the Settings.')]
        [PSCustomObject]$InputObject,

        [Parameter(Mandatory=$true,HelpMessage='The Parent TabPage to which this Feature will be added.')]
        [System.Windows.Forms.TabPage]$ParentTabPage,

        [Parameter(Mandatory=$false,HelpMessage='The GroupBox underneath which this Feature will be added.')]
        [System.Windows.Forms.GroupBox]$GroupBoxAbove,

        [Parameter(Mandatory=$false,HelpMessage='The color of the GroupBox.')]
        [System.String]$Color
    )

    try {
        # EXECUTION - GROUPBOX
        # Set the GroupBox properties
        [System.Collections.Hashtable]$GroupBoxProperties = @{
            InputObject     = $InputObject
            ParentTabPage   = $ParentTabPage
            Title           = 'Get MSI properties'
            Color           = $Color
            NumberOfRows    = 2
            GroupBoxAbove   = $GroupBoxAbove
        }
        # Create the GroupBox
        [System.Windows.Forms.GroupBox]$FeatureGroupBox = New-GroupBox @GroupBoxProperties

        # Set the TextBox properties
        [System.Collections.Hashtable]$FileTextBoxProperties = @{
            RowNumber       = 1
            Label           = 'Select MSI File'
            IsPath          = $true
            ToolTip         = 'The path of the Windows Installer package (.msi).'
            SizeType        = 'Medium'
            SmallButtons    = @(@(5,'Browse File','Msi'),@(6,'Paste'),@(7,'Open'))
        }
        # Create the TextBox
        [System.Windows.Forms.TextBox]$MSIPropertiesFilePathTextBox = New-TextBox @FileTextBoxProperties -InputObject $InputObject -ParentGroupBox $FeatureGroupBox -ReturnTextBox

        # EXECUTION - BUTTONS
        # Set the Button properties
        [System.Collections.Hashtable[]]$ActionButtons = @(
            @{
                ColumnNumber    = 1
                Text            = 'Get Properties'
                PNGFileName     = 'package_go'
                SizeType        = 'Medium'
                ToolTip         = 'Show the properties of the selected MSI file in the console.'
                Function        = { Show-MSIProperties -Path $MSIPropertiesFilePathTextBox.Text }.GetNewClosure()
            }
            @{
                ColumnNumber    = 2
                Text            = 'Copy GUID'
                PNGFileName     = 'page_copy'
                SizeType        = 'Medium'
                ToolTip         = 'Copy the ProductCode (GUID) of the selected MSI file to the clipboard.'
                Function        = { Copy-MSIProductCode -Path $MSIPropertiesFilePathTextBox.Text }.GetNewClosure()
            }
            @{
                ColumnNumber    = 3
                Text            = 'MSI Report'
                PNGFileName     = 'report_go'
                SizeType        = 'Medium'
                ToolTip         = 'Save the properties of the selected MSI file in a text file (MSI-Report_<name>.txt) in the output folder.'
                Function        = { New-MSIReport -Path $MSIPropertiesFilePathTextBox.Text }.GetNewClosure()
            }
            @{
                ColumnNumber    = 7
                Text            = 'Clear Fields'
                PNGFileName     = 'textfield_delete'
                SizeType        = 'Small'
                ToolTip         = 'Clear this field.'
                Function        = { Clear-TextBox -TextBox $MSIPropertiesFilePathTextBox }.GetNewClosure()
            }
        )
        # Create the Buttons
        New-ButtonLine -InputObject $InputObject -ButtonPropertiesArray $ActionButtons -ParentGroupBox $FeatureGroupBox -RowNumber 2

        # POST-EXECUTION
        # Return the GroupBox object
        $FeatureGroupBox
    }
    catch {
        Write-ErrorReport -ErrorRecord $_
    }
}

### END OF FUNCTION
####################################################################################################


####################################################################################################
<#
.SYNOPSIS
    Shows the properties of an MSI file in the console.
.DESCRIPTION
    Gets the properties of the MSI file with Get-MSIProperty and writes them to the host.
    The key properties (product name, version, manufacturer, ProductCode, UpgradeCode, PackageCode, platform) are shown first, followed by the Summary Information and all other properties.
    Explorer-copied paths enclosed in double quotes are accepted. The MSI file is not modified, installed or executed.
.EXAMPLE
    Show-MSIProperties -Path 'C:\Demo\Setup.msi'
.INPUTS
    [System.String]
.OUTPUTS
    No objects are returned to the pipeline.
.NOTES
    This script is part of the Application Delivery Assistant. Copyright (C) Iotana. Licensed under the Apache License 2.0.
    Version         : 6.12.1
    Author          : Imraan Iotana
    Creation Date   : October 2026
    Last Update     : November 2026
#>
####################################################################################################
function Show-MSIProperties {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory=$false,HelpMessage='The MSI file of which the properties will be shown.')]
        [AllowNull()][AllowEmptyString()]
        [System.String]$Path
    )

    try {
        # VALIDATION
        $Path = ConvertFrom-ExplorerFilePath -Path $Path
        if (-not (Confirm-FileExtension -Path $Path -Name 'MSI File' -AllowedExtensions @('.msi'))) { return }

        # EXECUTION - GET THE PROPERTIES
        [PSCustomObject]$PropertyOverview = Get-MSIPropertyOverview -Path $Path

        # EXECUTION - WRITE THE PROPERTIES
        Write-Line "Properties of the MSI file: $Path" -Type Special
        foreach ($Section in $PropertyOverview.Sections) {
            Write-Line ''
            Write-Line $Section.Title -Type Info
            foreach ($Line in $Section.Lines) { Write-Line $Line }
        }
        Write-Line ''
        Write-Line "Read $($PropertyOverview.PropertyCount) properties from $(Split-Path -Path $Path -Leaf)." -Type Success
    }
    catch {
        Write-ErrorReport -ErrorRecord $_
    }
}

### END OF FUNCTION
####################################################################################################


####################################################################################################
<#
.SYNOPSIS
    Gets the properties of an MSI file, grouped in sections of formatted lines.
.DESCRIPTION
    Gets the properties of the MSI file with Get-MSIProperty and groups them in the sections KEY PROPERTIES, SUMMARY INFORMATION and ALL OTHER PROPERTIES.
    The key properties (product name, version, manufacturer, ProductCode, UpgradeCode, PackageCode, platform) come first. Each line is a name and a value, padded to a common width.
    This function is shared by Show-MSIProperties (console) and New-MSIReport (text file). The MSI file is opened read-only.
.EXAMPLE
    Get-MSIPropertyOverview -Path 'C:\Demo\Setup.msi'
.INPUTS
    [System.String]
.OUTPUTS
    [PSCustomObject] with the properties Sections (Title and Lines) and PropertyCount.
.NOTES
    This script is part of the Application Delivery Assistant. Copyright (C) Iotana. Licensed under the Apache License 2.0.
    Version         : 6.12.1
    Author          : Imraan Iotana
    Creation Date   : November 2026
    Last Update     : November 2026
#>
####################################################################################################
function Get-MSIPropertyOverview {
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param (
        [Parameter(Mandatory=$true,HelpMessage='The MSI file of which the properties will be returned.')]
        [System.String]$Path
    )

    # PREPARATION - GET AND SORT THE PROPERTIES
    [System.Object[]]$AllProperties = @(Get-MSIProperty -Path $Path)
    [System.Object[]]$TablePropertyList = @($AllProperties | Where-Object { $_.Source -eq 'Property' })
    [System.Object[]]$SummaryPropertyList = @($AllProperties | Where-Object { $_.Source -eq 'Summary' })
    [System.String[]]$KeyNames = @('ProductName','ProductVersion','Manufacturer','ProductCode','UpgradeCode','ProductLanguage')
    [System.Object[]]$KeyProperties = @($KeyNames | ForEach-Object { $KeyName = $_ ; $TablePropertyList | Where-Object { $_.Name -eq $KeyName } })
    [System.Object[]]$OtherProperties = @($TablePropertyList | Where-Object { $_.Name -notin $KeyNames } | Sort-Object -Property Name)
    [System.Int32]$NameWidth = (@($AllProperties | ForEach-Object { $_.Name.Length }) + 0 | Measure-Object -Maximum).Maximum + 2

    # EXECUTION - BUILD THE SECTIONS
    [System.Object[]]$KeySection = @($KeyProperties) + @($SummaryPropertyList | Where-Object { $_.Name -in @('PackageCode','Template') })
    [System.Object[]]$SummarySection = @($SummaryPropertyList | Where-Object { $_.Name -notin @('PackageCode','Template') })
    [System.Object[]]$Sections = @(
        [PSCustomObject]@{ Title = 'KEY PROPERTIES'; Lines = @($KeySection | ForEach-Object { '{0}{1}' -f $_.Name.PadRight($NameWidth), $_.Value }) }
        [PSCustomObject]@{ Title = 'SUMMARY INFORMATION'; Lines = @($SummarySection | ForEach-Object { '{0}{1}' -f $_.Name.PadRight($NameWidth), $_.Value }) }
        [PSCustomObject]@{ Title = ('ALL OTHER PROPERTIES ({0})' -f $OtherProperties.Count); Lines = @($OtherProperties | ForEach-Object { '{0}{1}' -f $_.Name.PadRight($NameWidth), $_.Value }) }
    )

    # POST-EXECUTION
    [PSCustomObject]@{ Sections = $Sections; PropertyCount = $TablePropertyList.Count }
}

### END OF FUNCTION
####################################################################################################


####################################################################################################
<#
.SYNOPSIS
    Creates a text report with the properties of an MSI file.
.DESCRIPTION
    Gets the properties of the MSI file and writes them to the text file MSI-Report_<MSI file name>.txt in the output folder (a setting of the application).
    The report contains the key properties, the Summary Information and all other properties. An existing report of the same MSI file name is replaced.
    The output folder is opened afterwards. Explorer-copied paths enclosed in double quotes are accepted. The MSI file is not modified, installed or executed.
.EXAMPLE
    New-MSIReport -Path 'C:\Demo\Setup.msi'
.EXAMPLE
    New-MSIReport -Path 'C:\Demo\Setup.msi' -OutputFolder 'C:\Demo\Reports'
.INPUTS
    [System.String]
.OUTPUTS
    No objects are returned to the pipeline.
.NOTES
    This script is part of the Application Delivery Assistant. Copyright (C) Iotana. Licensed under the Apache License 2.0.
    Version         : 6.12.1
    Author          : Imraan Iotana
    Creation Date   : November 2026
    Last Update     : November 2026
#>
####################################################################################################
function New-MSIReport {
    [CmdletBinding()]
    [OutputType([System.Void])]
    param (
        [Parameter(Mandatory=$false,HelpMessage='The MSI file of which the report will be created.')]
        [AllowNull()][AllowEmptyString()]
        [System.String]$Path,

        [Parameter(Mandatory=$false,HelpMessage='The output folder where the report will be saved.')]
        [System.String]$OutputFolder = (Get-Folder -OutputFolder)
    )

    try {
        # VALIDATION
        $Path = ConvertFrom-ExplorerFilePath -Path $Path
        if (-not (Confirm-FileExtension -Path $Path -Name 'MSI File' -AllowedExtensions @('.msi'))) { return }
        if (Test-String -IsEmpty $OutputFolder) {
            Write-Line 'The output folder is empty. Please configure a valid output folder first.' -Type Warning
            return
        }

        # PREPARATION
        [PSCustomObject]$PropertyOverview = Get-MSIPropertyOverview -Path $Path
        [System.String]$InvalidFileNameCharacters = [System.Text.RegularExpressions.Regex]::Escape(-join [System.IO.Path]::GetInvalidFileNameChars())
        [System.String]$SafeFileName = [System.Text.RegularExpressions.Regex]::Replace([System.IO.Path]::GetFileNameWithoutExtension($Path), "[$InvalidFileNameCharacters]", '_')
        [System.String]$OutputFile = Join-Path -Path $OutputFolder -ChildPath "MSI-Report_$SafeFileName.txt"
        [System.String]$Separator = '-' * 70

        # EXECUTION
        [System.Collections.Generic.List[System.String]]$ReportLines = [System.Collections.Generic.List[System.String]]::new()
        $ReportLines.Add($Separator)
        $ReportLines.Add("MSI-Report for: $Path")
        $ReportLines.Add("Timestamp: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
        $ReportLines.Add("Source host: $env:COMPUTERNAME")
        $ReportLines.Add($Separator)
        foreach ($Section in $PropertyOverview.Sections) {
            $ReportLines.Add('')
            $ReportLines.Add($Separator)
            $ReportLines.Add($Section.Title)
            $ReportLines.Add($Separator)
            foreach ($Line in $Section.Lines) { $ReportLines.Add($Line) }
        }
        $ReportLines.Add('')
        $ReportLines.Add($Separator)
        if (-not (Test-Path -LiteralPath $OutputFolder -PathType Container)) { [void](New-Item -Path $OutputFolder -ItemType Directory -Force) }
        $ReportLines | Out-File -FilePath $OutputFile -Encoding utf8 -Force

        # POST-EXECUTION
        Write-Line "Created the MSI report with $($PropertyOverview.PropertyCount) properties: $OutputFile" -Type Success
        Open-Folder -Path $OutputFolder
    }
    catch {
        Write-ErrorReport -ErrorRecord $_
    }
}

### END OF FUNCTION
####################################################################################################


####################################################################################################
<#
.SYNOPSIS
    Copies the ProductCode (GUID) of an MSI file to the clipboard.
.DESCRIPTION
    Gets the ProductCode of the MSI file with Get-MSIProperty and places it on the clipboard, including the curly braces, for example {5532BD1C-C46A-407D-825E-EE366C25FC17}.
    Explorer-copied paths enclosed in double quotes are accepted. The MSI file is not modified, installed or executed.
.EXAMPLE
    Copy-MSIProductCode -Path 'C:\Demo\Setup.msi'
.INPUTS
    [System.String]
.OUTPUTS
    No objects are returned to the pipeline.
.NOTES
    This script is part of the Application Delivery Assistant. Copyright (C) Iotana. Licensed under the Apache License 2.0.
    Version         : 6.12.0
    Author          : Imraan Iotana
    Creation Date   : October 2026
    Last Update     : October 2026
#>
####################################################################################################
function Copy-MSIProductCode {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory=$false,HelpMessage='The MSI file of which the ProductCode will be copied.')]
        [AllowNull()][AllowEmptyString()]
        [System.String]$Path
    )

    try {
        # VALIDATION
        $Path = ConvertFrom-ExplorerFilePath -Path $Path
        if (-not (Confirm-FileExtension -Path $Path -Name 'MSI File' -AllowedExtensions @('.msi'))) { return }

        # EXECUTION
        [System.String]$ProductCode = [System.String](Get-MSIProperty -Path $Path -Name 'ProductCode' | Select-Object -First 1 -ExpandProperty Value)
        if ([System.String]::IsNullOrWhiteSpace($ProductCode)) {
            Write-Line "The MSI file has no ProductCode property. ($Path)" -Type Warning
            return
        }
        [System.Windows.Forms.Clipboard]::SetText($ProductCode)

        # POST-EXECUTION
        Write-Line "Copied the ProductCode to the clipboard: $ProductCode" -Type Success
    }
    catch {
        Write-ErrorReport -ErrorRecord $_
    }
}

### END OF FUNCTION
####################################################################################################
