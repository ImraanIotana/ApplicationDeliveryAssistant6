####################################################################################################
<#
.SYNOPSIS
    Imports the General sub-tab into the Tools tab.
.DESCRIPTION
    This function imports the General sub-tab into the Tools tab by creating a new TabPage and adding it to the specified parent TabControl.
.EXAMPLE
    Import-SubTabPackaging -InputObject $MyApplicationObject -ParentTabControl $MySubTabControl
.INPUTS
    [PSCustomObject]
    [System.Windows.Forms.TabControl]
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
function Import-SubTabPackaging {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory=$true,HelpMessage='The ApplicationObject containing the Settings.')]
        [PSCustomObject]$InputObject,

        [Parameter(Mandatory=$true,HelpMessage='The Parent TabControl to which this TabPage will be added.')]
        [System.Windows.Forms.TabControl]$ParentTabControl
    )

    try {
        # PREPARATION - TAB PROPERTIES
        # Tab properties
        [System.Collections.Hashtable]$TabProperties = @{
            ParentTabControl    = $ParentTabControl
            Title               = 'GENERAL'
            Version             = '6.12.1'
            BackGroundColor     = 'DarkBlue'
        }
        # Set the main color for the GroupBoxes in this sub-tab
        [System.String]$MainColor = 'Cyan'

        # EXECUTION - TAB
        # Create the TabPage
        [System.Windows.Forms.TabPage]$ParentTabPage = New-TabPage @TabProperties

        # EXECUTION - FEATURES
        # Import the Features and store the returned GroupBoxes in variables to be used as the GroupBoxAbove parameter for the next Feature
        $MSIPropertiesGroupBox = Import-FeatureMSIProperties -InputObject $InputObject -ParentTabPage $ParentTabPage -Color $MainColor
        $MSISetupGroupBox = Import-FeatureMSISetup -InputObject $InputObject -ParentTabPage $ParentTabPage -Color $MainColor -GroupBoxAbove $MSIPropertiesGroupBox
        $ISSSetupGroupBox = Import-FeatureISSSetup -InputObject $InputObject -ParentTabPage $ParentTabPage -Color $MainColor -GroupBoxAbove $MSISetupGroupBox
        $INNOSetupGroupBox = Import-FeatureINNOSetup -InputObject $InputObject -ParentTabPage $ParentTabPage -Color $MainColor -GroupBoxAbove $ISSSetupGroupBox
        $ShortcutExportGroupBox = Import-FeatureShortcutExport -InputObject $InputObject -ParentTabPage $ParentTabPage -Color $MainColor -GroupBoxAbove $INNOSetupGroupBox
        $ConvertImageToIconGroupBox = Import-FeatureConvertImageToIcon -InputObject $InputObject -ParentTabPage $ParentTabPage -Color $MainColor -GroupBoxAbove $ShortcutExportGroupBox
        $null = Import-FeatureShowCsvFileGridView -InputObject $InputObject -ParentTabPage $ParentTabPage -Color $MainColor -GroupBoxAbove $ConvertImageToIconGroupBox
    }
    catch {
        Write-ErrorReport -ErrorRecord $_
    }
}

### END OF FUNCTION
####################################################################################################
