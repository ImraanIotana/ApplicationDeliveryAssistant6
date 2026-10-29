####################################################################################################
<#
.SYNOPSIS
    Imports the MSI Properties feature into the General sub-tab.
.DESCRIPTION
    This function imports the MSI Properties feature into the General sub-tab by creating a new GroupBox and adding it to the specified parent TabPage.
    It provides an MSI file selection field and a button for showing the properties of the selected MSI file.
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
    Version         : 6.12.0
    Author          : Imraan Iotana
    Creation Date   : October 2026
    Last Update     : October 2026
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
    Version         : 6.12.0
    Author          : Imraan Iotana
    Creation Date   : October 2026
    Last Update     : October 2026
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
        [System.Object[]]$AllProperties = @(Get-MSIProperty -Path $Path)
        [System.Object[]]$TablePropertyList = @($AllProperties | Where-Object { $_.Source -eq 'Property' })
        [System.Object[]]$SummaryPropertyList = @($AllProperties | Where-Object { $_.Source -eq 'Summary' })

        # PREPARATION - SORT THE PROPERTIES
        [System.String[]]$KeyNames = @('ProductName','ProductVersion','Manufacturer','ProductCode','UpgradeCode','ProductLanguage')
        [System.Object[]]$KeyProperties = @($KeyNames | ForEach-Object { $KeyName = $_ ; $TablePropertyList | Where-Object { $_.Name -eq $KeyName } })
        [System.Object[]]$OtherProperties = @($TablePropertyList | Where-Object { $_.Name -notin $KeyNames } | Sort-Object -Property Name)
        [System.String]$FileName = Split-Path -Path $Path -Leaf
        [System.Int32]$NameWidth = (@($AllProperties | ForEach-Object { $_.Name.Length }) + 0 | Measure-Object -Maximum).Maximum + 2

        # EXECUTION - WRITE THE PROPERTIES
        Write-Line "Properties of the MSI file: $Path" -Type Special
        Write-Line ''
        Write-Line 'KEY PROPERTIES' -Type Info
        foreach ($Property in $KeyProperties) { Write-Line ('{0}{1}' -f $Property.Name.PadRight($NameWidth), $Property.Value) }
        foreach ($Property in ($SummaryPropertyList | Where-Object { $_.Name -in @('PackageCode','Template') })) { Write-Line ('{0}{1}' -f $Property.Name.PadRight($NameWidth), $Property.Value) }
        Write-Line ''
        Write-Line 'SUMMARY INFORMATION' -Type Info
        foreach ($Property in ($SummaryPropertyList | Where-Object { $_.Name -notin @('PackageCode','Template') })) { Write-Line ('{0}{1}' -f $Property.Name.PadRight($NameWidth), $Property.Value) }
        Write-Line ''
        Write-Line ('ALL OTHER PROPERTIES ({0})' -f $OtherProperties.Count) -Type Info
        foreach ($Property in $OtherProperties) { Write-Line ('{0}{1}' -f $Property.Name.PadRight($NameWidth), $Property.Value) }
        Write-Line ''
        Write-Line "Read $($TablePropertyList.Count) properties from $FileName." -Type Success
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
