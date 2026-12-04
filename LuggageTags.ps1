#PDF Luggage Tag Tool v3.0 - Created 12/3/2026 by ahecht
#http://www3.zansstuff.com/luggage-tags

#Compile to EXE in PowerShell using:
#Install-Module ps2exe -Scope CurrentUser
#Invoke-ps2exe -inputFile "LuggageTags.ps1" -outputFile "LuggageTags.exe" -noConsole -STA

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$ScriptDirectory = if ($MyInvocation.MyCommand.Path) {
	Split-Path -Parent $MyInvocation.MyCommand.Path
} else {
	[System.IO.Path]::GetDirectoryName([System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName)
}
$lastBrowseDirectory = $ScriptDirectory
$BinaryDirectory = Join-Path $ScriptDirectory "bin"
$env:PATH = "$BinaryDirectory;$env:PATH"

foreach ($tool in @("gswin32c.exe", "pdftk.exe")) {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
        [System.Windows.Forms.MessageBox]::Show("'$tool' was not found in the 'bin' folder.", "Missing Dependency", "OK", "Error")
        exit
    }
}

# --- Helper: Check if Output File is Locked ---
function Test-FileLocked {
	param([string]$FilePath)
	if (-not (Test-Path $FilePath)) { return $false }
	try {
		$fileStream = [System.IO.File]::Open(
			$FilePath,
			[System.IO.FileMode]::Open,
			[System.IO.FileAccess]::ReadWrite,
			[System.IO.FileShare]::None
		)
		$fileStream.Close()
		$fileStream.Dispose()
		return $false
	} catch {
		return $true
	}
}

# --- Helper: Get PDF Page Count via Ghostscript ---
function Get-PdfPageCount {
	param([string]$FilePath)
	if (-not (Test-Path $FilePath)) { return 0 }
	try {
		$gsOutput = & gswin32c -q -dNODISPLAY -dNOSAFER -c "($($FilePath.Replace('\', '/'))) (r) file runpdfbegin pdfpagecount = quit" 2>$null
		if ($gsOutput -match '^\s*(\d+)\s*$') {
			return [int]$Matches[1]
		}
	} catch {}
	return 0
}

# --- Helper: Detect older luggage tags generated with Adobe InDesign ---
function Test-LegacyInDesignPdf {
	param([string]$FilePath)
	if (-not (Test-Path $FilePath)) { return $false }
	try {
		$isoEncoding = [System.Text.Encoding]::GetEncoding("ISO-8859-1")
		$rawPdfText = [System.IO.File]::ReadAllText($FilePath, $isoEncoding)
		if ($rawPdfText.Contains("Adobe InDesign")) { return $true }
		if ($rawPdfText -match '/MediaBox\s*\[\s*0(?:\.0+)?\s+0(?:\.0+)?\s+612(?:\.0+)?\s+792(?:\.0+)?\s*\]') {
			return $true
		}
	} catch {}
	return $false
}

# --- Main Form ---
$mainForm = New-Object System.Windows.Forms.Form
$mainForm.Text = "PDF Luggage Tag Tool v3.0"
$mainForm.AutoScaleMode = [System.Windows.Forms.AutoScaleMode]::Dpi
$mainForm.StartPosition = "CenterScreen"
$mainForm.FormBorderStyle = "FixedDialog"
$mainForm.MaximizeBox = $false
$mainForm.AllowDrop = $true
$mainForm.Font = New-Object System.Drawing.Font("Segoe UI", 9)

# --- 1. Files and Source Settings Group (Anchored at Top) ---
$fileSettingsGroup = New-Object System.Windows.Forms.GroupBox
$fileSettingsGroup.Text = "Source and Output PDF"
$fileSettingsGroup.Location = New-Object System.Drawing.Point(12, 10)
$fileSettingsGroup.Width = 520
$mainForm.Controls.Add($fileSettingsGroup)

# Instructions Header with Clickable URLs (Auto-sized height to prevent clipping)
$instructionsText = "Your luggage tags are either located in your Cruise Documents or in a Luggage Tags PDF file downloaded. Both will be available starting 40-49 days before your cruise. The Luggage Tag File can be downloaded by clicking the 'PRINT PAPER LUGGAGE TAG' button after completing online checkin at royalcaribbean.com. Your cruise documents are a long PDF file with 'GUEST TICKET BOOKLET' on the first page. You can get this file from www.royalcaribbean.com/edocs or your travel agent 40-45 days before your cruise."

$instructionsLinkLabel = New-Object System.Windows.Forms.LinkLabel
$instructionsLinkLabel.Text = $instructionsText
$instructionsLinkLabel.Location = New-Object System.Drawing.Point(15, 22)
$instructionsLinkLabel.MaximumSize = New-Object System.Drawing.Size(490, 0)
$instructionsLinkLabel.AutoSize = $true
$instructionsLinkLabel.Links.Clear()

$rcMainUrl = "royalcaribbean.com"
$rcMainStart = $instructionsText.IndexOf($rcMainUrl)
if ($rcMainStart -ge 0) {
	[void]$instructionsLinkLabel.Links.Add($rcMainStart, $rcMainUrl.Length, "https://www.royalcaribbean.com")
}

$rcEdocsUrl = "www.royalcaribbean.com/edocs"
$rcEdocsStart = $instructionsText.IndexOf($rcEdocsUrl)
if ($rcEdocsStart -ge 0) {
	[void]$instructionsLinkLabel.Links.Add($rcEdocsStart, $rcEdocsUrl.Length, "https://www.royalcaribbean.com/edocs")
}

$instructionsLinkLabel.Add_LinkClicked({
	param($sender, $eventArgs)
	Start-Process $eventArgs.Link.LinkData
})
$fileSettingsGroup.Controls.Add($instructionsLinkLabel)

# Input PDF (Positioned dynamically below the wrapped instructions)
$inputRowY = $instructionsLinkLabel.Bottom + 12

$inputFileLabel = New-Object System.Windows.Forms.Label
$inputFileLabel.Text = "Input PDF:"
$inputFileLabel.Location = New-Object System.Drawing.Point(15, ($inputRowY + 3))
$inputFileLabel.AutoSize = $true
$fileSettingsGroup.Controls.Add($inputFileLabel)

$inputFileTextBox = New-Object System.Windows.Forms.TextBox
$inputFileTextBox.Location = New-Object System.Drawing.Point(90, $inputRowY)
$inputFileTextBox.Size = New-Object System.Drawing.Size(325, 23)
$inputFileTextBox.AllowDrop = $true
$fileSettingsGroup.Controls.Add($inputFileTextBox)

$browseInputButton = New-Object System.Windows.Forms.Button
$browseInputButton.Text = "Browse..."
$browseInputButton.Location = New-Object System.Drawing.Point(425, ($inputRowY - 1))
$browseInputButton.Size = New-Object System.Drawing.Size(80, 25)
$fileSettingsGroup.Controls.Add($browseInputButton)

# Document Type Selection (Native RadioButtons with zero trailing padding so hover works cleanly)
$docTypeRowY = $inputFileTextBox.Bottom + 8

$cruiseDocumentsRadio = New-Object System.Windows.Forms.RadioButton
$cruiseDocumentsRadio.Text = "Cruise Documents"
$cruiseDocumentsRadio.Location = New-Object System.Drawing.Point(90, $docTypeRowY)
$cruiseDocumentsRadio.Padding = New-Object System.Windows.Forms.Padding(0)
$cruiseDocumentsRadio.AutoSize = $true
$cruiseDocumentsRadio.Checked = $true
$fileSettingsGroup.Controls.Add($cruiseDocumentsRadio)

$downloadCruiseDocsLink = New-Object System.Windows.Forms.LinkLabel
$downloadCruiseDocsLink.Text = "(download)"
$downloadCruiseDocsLink.Location = New-Object System.Drawing.Point(($cruiseDocumentsRadio.Right - 3), ($docTypeRowY + 2))
$downloadCruiseDocsLink.Padding = New-Object System.Windows.Forms.Padding(0)
$downloadCruiseDocsLink.AutoSize = $true
$downloadCruiseDocsLink.Links.Clear()
[void]$downloadCruiseDocsLink.Links.Add(1, 8, "https://secure.royalcaribbean.com/edocs/displayBookingSelection.do")
$downloadCruiseDocsLink.Add_LinkClicked({
	param($sender, $eventArgs)
	Start-Process $eventArgs.Link.LinkData
})
$fileSettingsGroup.Controls.Add($downloadCruiseDocsLink)

$luggageTagPdfRadio = New-Object System.Windows.Forms.RadioButton
$luggageTagPdfRadio.Text = "Luggage Tag PDF"
$luggageTagPdfRadio.Location = New-Object System.Drawing.Point(($downloadCruiseDocsLink.Right + 14), $docTypeRowY)
$luggageTagPdfRadio.Padding = New-Object System.Windows.Forms.Padding(0)
$luggageTagPdfRadio.AutoSize = $true
$fileSettingsGroup.Controls.Add($luggageTagPdfRadio)

$downloadLuggageTagsLink = New-Object System.Windows.Forms.LinkLabel
$downloadLuggageTagsLink.Text = "(download)"
$downloadLuggageTagsLink.Location = New-Object System.Drawing.Point(($luggageTagPdfRadio.Right - 3), ($docTypeRowY + 2))
$downloadLuggageTagsLink.Padding = New-Object System.Windows.Forms.Padding(0)
$downloadLuggageTagsLink.AutoSize = $true
$downloadLuggageTagsLink.Links.Clear()
[void]$downloadLuggageTagsLink.Links.Add(1, 8, "https://secure.royalcaribbean.com/beforeyouboard/boardingDocuments.do")
$downloadLuggageTagsLink.Add_LinkClicked({
	param($sender, $eventArgs)
	Start-Process $eventArgs.Link.LinkData
})
$fileSettingsGroup.Controls.Add($downloadLuggageTagsLink)

# Page Number Input on Separate Line (Default = 9)
$pageRowY = $cruiseDocumentsRadio.Bottom + 8

$tagPageInstructionLabel = New-Object System.Windows.Forms.Label
$tagPageInstructionLabel.Text = "Page of cruise documents that luggage tags are on:"
$tagPageInstructionLabel.Location = New-Object System.Drawing.Point(90, ($pageRowY + 3))
$tagPageInstructionLabel.AutoSize = $true
$fileSettingsGroup.Controls.Add($tagPageInstructionLabel)

$tagPageNumberInput = New-Object System.Windows.Forms.NumericUpDown
$tagPageNumberInput.Location = New-Object System.Drawing.Point(($tagPageInstructionLabel.Right + 6), $pageRowY)
$tagPageNumberInput.Size = New-Object System.Drawing.Size(55, 23)
$tagPageNumberInput.Minimum = 1
$tagPageNumberInput.Maximum = 999
$tagPageNumberInput.Value = 9
$fileSettingsGroup.Controls.Add($tagPageNumberInput)
$tagPageNumberInput.BringToFront()

# Output PDF
$outputRowY = $tagPageNumberInput.Bottom + 8

$outputFileLabel = New-Object System.Windows.Forms.Label
$outputFileLabel.Text = "Save As:"
$outputFileLabel.Location = New-Object System.Drawing.Point(15, ($outputRowY + 3))
$outputFileLabel.AutoSize = $true
$fileSettingsGroup.Controls.Add($outputFileLabel)

$outputFileTextBox = New-Object System.Windows.Forms.TextBox
$outputFileTextBox.Location = New-Object System.Drawing.Point(90, $outputRowY)
$outputFileTextBox.Size = New-Object System.Drawing.Size(325, 23)
$fileSettingsGroup.Controls.Add($outputFileTextBox)

$saveAsButton = New-Object System.Windows.Forms.Button
$saveAsButton.Text = "Save As..."
$saveAsButton.Location = New-Object System.Drawing.Point(425, ($outputRowY - 1))
$saveAsButton.Size = New-Object System.Drawing.Size(80, 25)
$fileSettingsGroup.Controls.Add($saveAsButton)

# Set GroupBox height dynamically based on the bottom-most control inside it
$fileSettingsGroup.Height = $saveAsButton.Bottom + 14

# --- 2. Mode Selection Tabs (Positioned dynamically below Source Section) ---
$modeTabControl = New-Object System.Windows.Forms.TabControl
$modeTabControl.Location = New-Object System.Drawing.Point(12, ($fileSettingsGroup.Bottom + 10))
$modeTabControl.Size = New-Object System.Drawing.Size(520, 195)
$mainForm.Controls.Add($modeTabControl)

$fourTagsTab = New-Object System.Windows.Forms.TabPage
$fourTagsTab.Text = "Create 4-Tag Page"
$fourTagsTab.UseVisualStyleBackColor = $true

$singleTagTab = New-Object System.Windows.Forms.TabPage
$singleTagTab.Text = "Add Name to Single Tag"
$singleTagTab.UseVisualStyleBackColor = $true

$pdfUtilitiesTab = New-Object System.Windows.Forms.TabPage
$pdfUtilitiesTab.Text = "Additional PDF Utilities"
$pdfUtilitiesTab.UseVisualStyleBackColor = $true

$modeTabControl.TabPages.AddRange(@($fourTagsTab, $singleTagTab, $pdfUtilitiesTab))

# --- 2a. Guest Names and Font Sizes Group (Shared between Tab 0 and Tab 1) ---
$guestTagsGroup = New-Object System.Windows.Forms.GroupBox
$guestTagsGroup.Text = "Guest Names and Font Sizes (Leave blank for no names; <=15 chars fits well at size 18)"
$guestTagsGroup.Location = New-Object System.Drawing.Point(8, 6)
$guestTagsGroup.Size = New-Object System.Drawing.Size(496, 155)
$fourTagsTab.Controls.Add($guestTagsGroup)

$tagNumberLabels = @()
$guestNameTextBoxes = @()
$fontSizeLabels = @()
$guestFontSizeInputs = @()

for ($tagIndex = 0; $tagIndex -lt 4; $tagIndex++) {
	$verticalPosition = 26 + ($tagIndex * 30)

	$tagNumberLabel = New-Object System.Windows.Forms.Label
	$tagNumberLabel.Text = "Tag #$($tagIndex + 1):"
	$tagNumberLabel.Location = New-Object System.Drawing.Point(15, ($verticalPosition + 3))
	$tagNumberLabel.AutoSize = $true
	$guestTagsGroup.Controls.Add($tagNumberLabel)
	$tagNumberLabels += $tagNumberLabel

	$guestNameTextBox = New-Object System.Windows.Forms.TextBox
	$guestNameTextBox.Location = New-Object System.Drawing.Point(68, $verticalPosition)
	$guestNameTextBox.Size = New-Object System.Drawing.Size(228, 23)
	$guestTagsGroup.Controls.Add($guestNameTextBox)
	$guestNameTextBoxes += $guestNameTextBox

	$fontSizeLabel = New-Object System.Windows.Forms.Label
	$fontSizeLabel.Text = "Size:"
	$fontSizeLabel.Location = New-Object System.Drawing.Point(304, ($verticalPosition + 3))
	$fontSizeLabel.AutoSize = $true
	$guestTagsGroup.Controls.Add($fontSizeLabel)
	$fontSizeLabels += $fontSizeLabel

	$fontSizeInput = New-Object System.Windows.Forms.NumericUpDown
	$fontSizeInput.Location = New-Object System.Drawing.Point(338, $verticalPosition)
	$fontSizeInput.Size = New-Object System.Drawing.Size(48, 23)
	$fontSizeInput.Minimum = 6
	$fontSizeInput.Maximum = 36
	$fontSizeInput.Value = 12
	$guestTagsGroup.Controls.Add($fontSizeInput)
	$guestFontSizeInputs += $fontSizeInput
}

$copyFirstTagToAllButton = New-Object System.Windows.Forms.Button
$copyFirstTagToAllButton.Text = "Copy #1 to All"
$copyFirstTagToAllButton.Location = New-Object System.Drawing.Point(394, 25)
$copyFirstTagToAllButton.Size = New-Object System.Drawing.Size(90, 25)
$copyFirstTagToAllButton.Add_Click({
	for ($tagIndex = 1; $tagIndex -lt 4; $tagIndex++) {
		$guestNameTextBoxes[$tagIndex].Text = $guestNameTextBoxes[0].Text
		$guestFontSizeInputs[$tagIndex].Value = $guestFontSizeInputs[0].Value
	}
})
$guestTagsGroup.Controls.Add($copyFirstTagToAllButton)

# --- 2b. Additional Utilities Panel (Tab 2) ---
$pdfUtilitiesGroup = New-Object System.Windows.Forms.GroupBox
$pdfUtilitiesGroup.Text = "Additional PDF Utility Settings"
$pdfUtilitiesGroup.Location = New-Object System.Drawing.Point(8, 6)
$pdfUtilitiesGroup.Size = New-Object System.Drawing.Size(496, 155)
$pdfUtilitiesTab.Controls.Add($pdfUtilitiesGroup)

$addMarginUtilityRadio = New-Object System.Windows.Forms.RadioButton
$addMarginUtilityRadio.Text = "Add 1/4 inch margin to top and bottom of PDF"
$addMarginUtilityRadio.Location = New-Object System.Drawing.Point(18, 26)
$addMarginUtilityRadio.AutoSize = $true
$addMarginUtilityRadio.Checked = $true
$pdfUtilitiesGroup.Controls.Add($addMarginUtilityRadio)

$duplicatePageUtilityRadio = New-Object System.Windows.Forms.RadioButton
$duplicatePageUtilityRadio.Text = "Produce a 2-page PDF from a single-page PDF"
$duplicatePageUtilityRadio.Location = New-Object System.Drawing.Point(18, 56)
$duplicatePageUtilityRadio.AutoSize = $true
$pdfUtilitiesGroup.Controls.Add($duplicatePageUtilityRadio)

$convertToPngUtilityRadio = New-Object System.Windows.Forms.RadioButton
$convertToPngUtilityRadio.Text = "Convert first page of PDF to a PNG image (DPI:"
$convertToPngUtilityRadio.Location = New-Object System.Drawing.Point(18, 86)
$convertToPngUtilityRadio.AutoSize = $true
$pdfUtilitiesGroup.Controls.Add($convertToPngUtilityRadio)

$pngResolutionDpiInput = New-Object System.Windows.Forms.NumericUpDown
$pngResolutionDpiInput.Location = New-Object System.Drawing.Point(($convertToPngUtilityRadio.Right + 2), 84)
$pngResolutionDpiInput.Size = New-Object System.Drawing.Size(65, 23)
$pngResolutionDpiInput.Minimum = 72
$pngResolutionDpiInput.Maximum = 2400
$pngResolutionDpiInput.Value = 300
$pngResolutionDpiInput.Enabled = $false
$pdfUtilitiesGroup.Controls.Add($pngResolutionDpiInput)
$pngResolutionDpiInput.BringToFront()

$dpiClosingParenthesisLabel = New-Object System.Windows.Forms.Label
$dpiClosingParenthesisLabel.Text = ")"
$dpiClosingParenthesisLabel.Location = New-Object System.Drawing.Point(($pngResolutionDpiInput.Right + 2), 87)
$dpiClosingParenthesisLabel.AutoSize = $true
$pdfUtilitiesGroup.Controls.Add($dpiClosingParenthesisLabel)

$extractPageUtilityRadio = New-Object System.Windows.Forms.RadioButton
$extractPageUtilityRadio.Text = "Extract a single page from PDF (Page #:"
$extractPageUtilityRadio.Location = New-Object System.Drawing.Point(18, 116)
$extractPageUtilityRadio.AutoSize = $true
$pdfUtilitiesGroup.Controls.Add($extractPageUtilityRadio)

$extractPageNumberInput = New-Object System.Windows.Forms.NumericUpDown
$extractPageNumberInput.Location = New-Object System.Drawing.Point(($extractPageUtilityRadio.Right + 2), 114)
$extractPageNumberInput.Size = New-Object System.Drawing.Size(55, 23)
$extractPageNumberInput.Minimum = 1
$extractPageNumberInput.Maximum = 999
$extractPageNumberInput.Value = 1
$extractPageNumberInput.Enabled = $false
$pdfUtilitiesGroup.Controls.Add($extractPageNumberInput)
$extractPageNumberInput.BringToFront()

$extractPageClosingParenthesisLabel = New-Object System.Windows.Forms.Label
$extractPageClosingParenthesisLabel.Text = ")"
$extractPageClosingParenthesisLabel.Location = New-Object System.Drawing.Point(($extractPageNumberInput.Right + 2), 117)
$extractPageClosingParenthesisLabel.AutoSize = $true
$pdfUtilitiesGroup.Controls.Add($extractPageClosingParenthesisLabel)

# --- Bottom Controls (Positioned dynamically below TabControl) ---
$openOutputWhenFinishedCheckBox = New-Object System.Windows.Forms.CheckBox
$openOutputWhenFinishedCheckBox.Text = "Open output file when finished"
$openOutputWhenFinishedCheckBox.Location = New-Object System.Drawing.Point(15, ($modeTabControl.Bottom + 10))
$openOutputWhenFinishedCheckBox.AutoSize = $true
$openOutputWhenFinishedCheckBox.Checked = $true
$mainForm.Controls.Add($openOutputWhenFinishedCheckBox)

$statusMessageLabel = New-Object System.Windows.Forms.Label
$statusMessageLabel.Text = "Ready."
$statusMessageLabel.Location = New-Object System.Drawing.Point(15, ($openOutputWhenFinishedCheckBox.Bottom + 18))
$statusMessageLabel.Size = New-Object System.Drawing.Size(330, 25)
$statusMessageLabel.ForeColor = [System.Drawing.Color]::DarkBlue
$mainForm.Controls.Add($statusMessageLabel)

$generateButton = New-Object System.Windows.Forms.Button
$generateButton.Text = "Generate"
$generateButton.Location = New-Object System.Drawing.Point(360, ($openOutputWhenFinishedCheckBox.Bottom + 12))
$generateButton.Size = New-Object System.Drawing.Size(85, 32)
$mainForm.AcceptButton = $generateButton
$mainForm.Controls.Add($generateButton)

$exitButton = New-Object System.Windows.Forms.Button
$exitButton.Text = "Exit"
$exitButton.Location = New-Object System.Drawing.Point(450, ($openOutputWhenFinishedCheckBox.Bottom + 12))
$exitButton.Size = New-Object System.Drawing.Size(82, 32)
$exitButton.Add_Click({ $mainForm.Close() })
$mainForm.Controls.Add($exitButton)

# --- Bottom License and Disclaimer Footer (Smaller font below buttons) ---
$footerDisclaimerLabel = New-Object System.Windows.Forms.Label
$footerDisclaimerLabel.Text = "This script and its constituent programs are distributed under the GPL or similar open licenses. Please see the doc folder for more information. This program is in no way affiliated with nor endorsed by Royal Caribbean International or Royal Caribbean Cruises Ltd."
$footerDisclaimerLabel.Font = New-Object System.Drawing.Font("Segoe UI", 7.5)
$footerDisclaimerLabel.ForeColor = [System.Drawing.SystemColors]::GrayText
$footerDisclaimerLabel.Location = New-Object System.Drawing.Point(14, ($generateButton.Bottom + 12))
$footerDisclaimerLabel.MaximumSize = New-Object System.Drawing.Size(516, 0)
$footerDisclaimerLabel.AutoSize = $true
$mainForm.Controls.Add($footerDisclaimerLabel)

# --- UI State Sync Logic ---
$updateModeSwitch = {
	$script:generateMode = $modeTabControl.SelectedIndex
	if ($script:generateMode -eq 2) {
		if ($addMarginUtilityRadio.Checked) { $script:generateMode = "margin" }
		elseif ($duplicatePageUtilityRadio.Checked) { $script:generateMode = "dup" }
		elseif ($convertToPngUtilityRadio.Checked) { $script:generateMode = "png" }
		elseif ($extractPageUtilityRadio.Checked) { $script:generateMode = "extract" }
	}

	if ([string]::IsNullOrWhiteSpace($inputFileTextBox.Text)) { return }

	$inputDirectory = [System.IO.Path]::GetDirectoryName($inputFileTextBox.Text)
	$inputBaseName = [System.IO.Path]::GetFileNameWithoutExtension($inputFileTextBox.Text)

	if ($script:generateMode -eq 0) {
		$outputFileTextBox.Text = Join-Path $inputDirectory "$($inputBaseName)_4Tags.pdf"
	} elseif ($script:generateMode -eq 1) {
		$safeName = $guestNameTextBoxes[0].Text.Trim() -replace '[\\/:*?"<>|]', '_'
		$tagNamePrefix = if ($safeName) { $safeName } else { $inputBaseName }
		$outputFileTextBox.Text = Join-Path $inputDirectory "$tagNamePrefix Tags.pdf"
	} elseif ($script:generateMode -eq "margin") {
		$outputFileTextBox.Text = Join-Path $inputDirectory "$($inputBaseName)_margin.pdf"
	} elseif ($script:generateMode -eq "dup") {
		$outputFileTextBox.Text = Join-Path $inputDirectory "$($inputBaseName)_2x.pdf"
	} elseif ($script:generateMode -eq "png") {
		$outputFileTextBox.Text = Join-Path $inputDirectory "$($inputBaseName).png"
	} elseif ($script:generateMode -eq "extract") {
		$outputFileTextBox.Text = Join-Path $inputDirectory "$($inputBaseName)_pg$($extractPageNumberInput.Value).pdf"
	}
}


$synchronizeUserInterfaceState = {
	& $updateModeSwitch
	$activeTab = $modeTabControl.SelectedTab

	$isTagMode = ($script:generateMode -is [int])
	$cruiseDocumentsRadio.Enabled = $isTagMode
	$downloadCruiseDocsLink.Enabled = $isTagMode
	$luggageTagPdfRadio.Enabled = $isTagMode
	$downloadLuggageTagsLink.Enabled = $isTagMode
	$tagPageInstructionLabel.Enabled = $isTagMode -and $cruiseDocumentsRadio.Checked
	$tagPageNumberInput.Enabled = $isTagMode -and $cruiseDocumentsRadio.Checked

	# Move Guest Names box between Tab 0 (4-Tag) and Tab 1 (Single Tag)
	if ($isTagMode) {
		if (-not $activeTab.Controls.Contains($guestTagsGroup)) {
			$activeTab.Controls.Add($guestTagsGroup)
		}
	}

	$isFourTagMode = ($script:generateMode -eq 0)
	for ($tagIndex = 1; $tagIndex -lt 4; $tagIndex++) {
		$tagNumberLabels[$tagIndex].Visible = $isFourTagMode
		$guestNameTextBoxes[$tagIndex].Visible = $isFourTagMode
		$fontSizeLabels[$tagIndex].Visible = $isFourTagMode
		$guestFontSizeInputs[$tagIndex].Visible = $isFourTagMode
	}
	$copyFirstTagToAllButton.Visible = $isFourTagMode

	$pngResolutionDpiInput.Enabled = $convertToPngUtilityRadio.Checked
	$extractPageNumberInput.Enabled = $extractPageUtilityRadio.Checked
}

$modeTabControl.Add_SelectedIndexChanged($synchronizeUserInterfaceState)
$cruiseDocumentsRadio.Add_CheckedChanged($synchronizeUserInterfaceState)
$luggageTagPdfRadio.Add_CheckedChanged({
	if ($luggageTagPdfRadio.Checked) { $tagPageNumberInput.Value = 1 }
	& $synchronizeUserInterfaceState
})

$addMarginUtilityRadio.Add_CheckedChanged($synchronizeUserInterfaceState)
$duplicatePageUtilityRadio.Add_CheckedChanged($synchronizeUserInterfaceState)
$convertToPngUtilityRadio.Add_CheckedChanged($synchronizeUserInterfaceState)
$extractPageUtilityRadio.Add_CheckedChanged($synchronizeUserInterfaceState)

$pngResolutionDpiInput.Add_ValueChanged($updateModeSwitch)
$extractPageNumberInput.Add_ValueChanged($updateModeSwitch)
$guestNameTextBoxes[0].Add_TextChanged({ if ($modeTabControl.SelectedIndex -eq 1) { & $updateModeSwitch } })

# --- Shared Input Processing (Browse, Manual Entry, Drag-and-Drop) ---
$processSelectedInputFile = {
	param([string]$FilePath)
	if ([string]::IsNullOrWhiteSpace($FilePath) -or -not (Test-Path $FilePath -PathType Leaf)) { return }

	$script:lastBrowseDirectory = Split-Path $FilePath -Parent
	$pageCount = Get-PdfPageCount -FilePath $FilePath

	if ($pageCount -ge 1) {
		$tagPageNumberInput.Maximum = $pageCount
		$extractPageNumberInput.Maximum = $pageCount
		$extractPageNumberInput.Value = [Math]::Min([int]$extractPageNumberInput.Value, $pageCount)
	}

	if ($pageCount -eq 1) {
		$luggageTagPdfRadio.Checked = $true
		$tagPageNumberInput.Value = 1
	} elseif ($pageCount -gt 1) {
		$cruiseDocumentsRadio.Checked = $true
		$tagPageNumberInput.Value = [Math]::Min(9, $pageCount)
	}

	& $updateModeSwitch
}

$browseInputButton.Add_Click({
	$openFileDialog = New-Object System.Windows.Forms.OpenFileDialog
	$openFileDialog.Filter = "PDF Files (*.pdf)|*.pdf"
	if (-not [string]::IsNullOrWhiteSpace($inputFileTextBox.Text) -and (Test-Path (Split-Path $inputFileTextBox.Text -Parent))) {
		$openFileDialog.InitialDirectory = Split-Path $inputFileTextBox.Text -Parent
	} else {
		$openFileDialog.InitialDirectory = $script:lastBrowseDirectory
	}
	if ($openFileDialog.ShowDialog() -eq "OK") {
		$inputFileTextBox.Text = $openFileDialog.FileName
		& $processSelectedInputFile $openFileDialog.FileName
	}
})

$inputFileTextBox.Add_Leave({
	& $processSelectedInputFile $inputFileTextBox.Text.Trim()
})

$inputFileTextBox.Add_KeyDown({
	param($sender, $eventArgs)
	if ($eventArgs.KeyCode -eq [System.Windows.Forms.Keys]::Enter) {
		$eventArgs.SuppressKeyPress = $true
		& $processSelectedInputFile $inputFileTextBox.Text.Trim()
	}
})

# Drag-and-Drop Support for PDF Files
$handlePdfDragEnter = {
	param($sender, $eventArgs)
	if ($eventArgs.Data.GetDataPresent([System.Windows.Forms.DataFormats]::FileDrop)) {
		$droppedFiles = $eventArgs.Data.GetData([System.Windows.Forms.DataFormats]::FileDrop)
		if ($droppedFiles -and $droppedFiles.Count -gt 0 -and ($droppedFiles[0] -like "*.pdf")) {
			$eventArgs.Effect = [System.Windows.Forms.DragDropEffects]::Copy
			return
		}
	}
	$eventArgs.Effect = [System.Windows.Forms.DragDropEffects]::None
}

$handlePdfDragDrop = {
	param($sender, $eventArgs)
	$droppedFiles = $eventArgs.Data.GetData([System.Windows.Forms.DataFormats]::FileDrop)
	if ($droppedFiles -and $droppedFiles.Count -gt 0 -and ($droppedFiles[0] -like "*.pdf")) {
		$inputFileTextBox.Text = $droppedFiles[0]
		& $processSelectedInputFile $droppedFiles[0]
	}
}

$mainForm.Add_DragEnter($handlePdfDragEnter)
$mainForm.Add_DragDrop($handlePdfDragDrop)
$inputFileTextBox.Add_DragEnter($handlePdfDragEnter)
$inputFileTextBox.Add_DragDrop($handlePdfDragDrop)

$saveAsButton.Add_Click({
	$saveFileDialog = New-Object System.Windows.Forms.SaveFileDialog
	if (($modeTabControl.SelectedIndex -eq 2) -and $convertToPngUtilityRadio.Checked) {
		$saveFileDialog.Filter = "PNG Image (*.png)|*.png"
	} else {
		$saveFileDialog.Filter = "PDF Files (*.pdf)|*.pdf"
	}
	if ($outputFileTextBox.Text) {
		$saveFileDialog.InitialDirectory = [System.IO.Path]::GetDirectoryName($outputFileTextBox.Text)
		$saveFileDialog.FileName = [System.IO.Path]::GetFileName($outputFileTextBox.Text)
	} else {
		$saveFileDialog.InitialDirectory = $script:lastBrowseDirectory
	}
	if ($saveFileDialog.ShowDialog() -eq "OK") {
		$outputFileTextBox.Text = $saveFileDialog.FileName
		$script:lastBrowseDirectory = Split-Path $saveFileDialog.FileName -Parent
	}
})

# --- Execution Logic ---
$generateButton.Add_Click({
	$inputFilePath = $inputFileTextBox.Text.Trim()
	$outputFilePath = $outputFileTextBox.Text.Trim()

	# Check for valid file paths
	if (-not (Test-Path $inputFilePath)) {
		[System.Windows.Forms.MessageBox]::Show("Please select a valid Input PDF file.", "Missing Input", "OK", "Warning")
		return
	}
	if ([string]::IsNullOrWhiteSpace($outputFilePath)) {
		[System.Windows.Forms.MessageBox]::Show("Please specify an output file path.", "Missing Output", "OK", "Warning")
		return
	}
	if ([string]::IsNullOrWhiteSpace([System.IO.Path]::GetFileName($outputFilePath))) {
	    [System.Windows.Forms.MessageBox]::Show("Please include a valid filename in the Save As path.", "Invalid Output", "OK", "Warning")
	    return
	}

	# Add extension if missing
	$expectedExt = if ($script:generateMode -eq "png") { ".png" } else { ".pdf" }
	if (-not [System.IO.Path]::HasExtension($outputFilePath)) {
	    $outputFilePath += $expectedExt
	    $outputFileTextBox.Text = $outputFilePath
	}

	# Check if the output file is same as input or is locked by a PDF reader or image viewer
	$fullInputPath = [System.IO.Path]::GetFullPath($inputFilePath)
	$fullOutputPath = [System.IO.Path]::GetFullPath($outputFilePath)
	if ($fullInputPath -eq $fullOutputPath) {
	    [System.Windows.Forms.MessageBox]::Show("Output file must be different from the input PDF.", "File Conflict", "OK", "Warning")
	    return
	}

	while (Test-FileLocked -FilePath $outputFilePath) {
		$outputFileNameOnly = [System.IO.Path]::GetFileName($outputFilePath)
		$dialogChoice = [System.Windows.Forms.MessageBox]::Show(
			"The output file '$outputFileNameOnly' is currently open in another program.`n`nPlease close your PDF reader (or choose a different Save As filename) and click Retry.",
			"Output File In Use",
			[System.Windows.Forms.MessageBoxButtons]::RetryCancel,
			[System.Windows.Forms.MessageBoxIcon]::Warning
		)
		if ($dialogChoice -eq [System.Windows.Forms.DialogResult]::Cancel) {
			$statusMessageLabel.Text = "Cancelled (output file was open)."
			return
		}
	}

	# Validate page numbers against actual PDF page count
	$pageCount = Get-PdfPageCount -FilePath $inputFilePath
	if ($pageCount -gt 0) {
		$tagPageNumberInput.Maximum = $pageCount
		$extractPageNumberInput.Maximum = $pageCount
	
		$requestedPage = if ($script:generateMode -is [int]) {
		    [int]$tagPageNumberInput.Value
		} elseif ($script:generateMode -eq "extract") {
		    [int]$extractPageNumberInput.Value
		}
	
		if ($requestedPage -and $requestedPage -gt $pageCount) {
		    if ($script:generateMode -is [int] -and $pageCount -eq 1) {
		        $luggageTagPdfRadio.Checked = $true
		        $tagPageNumberInput.Value = 1
		    } else {
		        [System.Windows.Forms.MessageBox]::Show(
		            "The selected PDF only has $pageCount page(s), so page $requestedPage does not exist.",
		            "Invalid Page Number",
		            "OK",
		            "Warning"
		        )
		        return
		    }
		}
	}

	$generateButton.Enabled = $false
	$mainForm.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
	$outputDirectory = Split-Path $outputFilePath -Parent
	if ([string]::IsNullOrWhiteSpace($outputDirectory)) { $outputDirectory = $ScriptDirectory }
	$pushedLocation = $false

	try {
		if (-not (Test-Path $outputDirectory)) {
		    New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null
		}
		Push-Location $outputDirectory
		$pushedLocation = $true
		
		Remove-Item "*.tmp" -Force -ErrorAction SilentlyContinue
		$selectedTagPage = [int]$tagPageNumberInput.Value

		# Detect template geometry once for both 4-Tag and Single-Tag modes
		if ($script:generateMode -is [int]) {
			$isLegacyPdf = Test-LegacyInDesignPdf -FilePath $inputFilePath
			if ($isLegacyPdf) {
				$cropLeftX = 237.75
				$tagWidth = 126
				$firstColumnOffset = 48.7
				$nameBaselineY = 370.2
				$singleTagCenterX = 300.75
				$foldLine = 399.5
				$foldLineWidth = 1
				$templateLabel = "legacy "
			} else {
				$cropLeftX = 246
				$tagWidth = 119.5
				$firstColumnOffset = 51.85
				$nameBaselineY = 365.5
				$singleTagCenterX = 305.75
				$foldLine = 394.5
				$foldLineWidth = 2
				$templateLabel = ""
			}
		}

		if ($script:generateMode -eq 0) {
			$statusMessageLabel.Text = "Extracting and cropping $($templateLabel)tag"
			if ($pageCount -eq 1) {
				$statusMessageLabel.Text += "..."
			} else {
				$statusMessageLabel.Text += " from page $selectedTagPage..."
			}
			$mainForm.Refresh()

			# 1. Crop the center tag strip directly in Ghostscript
			& gswin32c -q -dBATCH -dNOPAUSE -o tag1.tmp -sDEVICE=pdfwrite `
				"-dDEVICEWIDTHPOINTS=$tagWidth" -dDEVICEHEIGHTPOINTS=792 -dFIXEDMEDIA `
				"-dFirstPage=$selectedTagPage" "-dLastPage=$selectedTagPage" `
				-c "<</PageOffset [-$cropLeftX 0]>>setpagedevice" -f "$inputFilePath" 2>$null

			$statusMessageLabel.Text = "Arranging 4 tags..."
			$mainForm.Refresh()

			# 2. Place onto a 612x792 page and double twice (1 -> 2 -> 4 tags)
			& gswin32c -q -dBATCH -dNOPAUSE -o tag.tmp -sDEVICE=pdfwrite -dDEVICEWIDTHPOINTS=612 -dDEVICEHEIGHTPOINTS=792 -dFIXEDMEDIA -c "<</PageOffset [$firstColumnOffset 0]>>setpagedevice" -f tag1.tmp 2>$null
			& gswin32c -q -dBATCH -dNOPAUSE -o tag1.tmp -sDEVICE=pdfwrite -dDEVICEWIDTHPOINTS=612 -dDEVICEHEIGHTPOINTS=792 -dFIXEDMEDIA -c "<</PageOffset [129.6 0]>>setpagedevice" -f tag.tmp 2>$null
			& pdftk tag.tmp stamp tag1.tmp output tag2.tmp
			& gswin32c -q -dBATCH -dNOPAUSE -o tag1.tmp -sDEVICE=pdfwrite -dDEVICEWIDTHPOINTS=612 -dDEVICEHEIGHTPOINTS=792 -dFIXEDMEDIA -c "<</PageOffset [259.2 0]>>setpagedevice" -f tag2.tmp 2>$null
			& pdftk tag1.tmp stamp tag2.tmp output tag.tmp

			# 3. Render guest names + cut/fold lines in a single PostScript pass and stamp once
			$statusMessageLabel.Text = "Stamping names and cut lines..."
			$mainForm.Refresh()
			$tagHorizontalCenters = @(111.6, 241.2, 370.8, 500.4)
			$postScriptOverlay = ""
			for ($tagIndex = 0; $tagIndex -lt 4; $tagIndex++) {
				$rawGuestName = $guestNameTextBoxes[$tagIndex].Text.Trim()
				if ($rawGuestName -ne "") {
					$escapedGuestName = $rawGuestName.Replace("\", "\\").Replace("(", "\(").Replace(")", "\)")
					$selectedFontSize = [int]$guestFontSizeInputs[$tagIndex].Value
					$postScriptOverlay += "/Helvetica-Narrow-Bold findfont $selectedFontSize scalefont setfont newpath $($tagHorizontalCenters[$tagIndex]) $nameBaselineY moveto ($escapedGuestName) dup stringwidth pop 2 div neg 0 rmoveto show "
				}
			}
			$postScriptOverlay += "newpath 0 $foldLine moveto 612 $foldLine lineto $foldLineWidth setlinewidth .784 setgray stroke newpath 46.8 0 moveto 46.8 792 lineto stroke newpath 176.4 0 moveto 176.4 792 lineto stroke newpath 306.0 0 moveto 306.0 792 lineto stroke newpath 435.6 0 moveto 435.6 792 lineto stroke newpath 565.2 0 moveto 565.2 792 lineto stroke quit"

			& gswin32c -q -dBATCH -dNOPAUSE -o tag1.tmp -sDEVICE=pdfwrite -dDEVICEWIDTHPOINTS=612 -dDEVICEHEIGHTPOINTS=792 -c $postScriptOverlay -f
			& pdftk tag.tmp stamp tag1.tmp output "$outputFilePath"

		} elseif ($script:generateMode -eq 1) {
			$rawGuestName = $guestNameTextBoxes[0].Text.Trim()
			if ($rawGuestName -eq "") {
				$statusMessageLabel.Text = "Extracting single $($templateLabel)tag..."
				$mainForm.Refresh()
				& gswin32c -q -dBATCH -dNOPAUSE -o "$outputFilePath" -sDEVICE=pdfwrite "-dFirstPage=$selectedTagPage" "-dLastPage=$selectedTagPage" "$inputFilePath"
			} else {
				$statusMessageLabel.Text = "Inserting name onto single $($templateLabel)tag..."
				$mainForm.Refresh()
				$escapedGuestName = $rawGuestName.Replace("\", "\\").Replace("(", "\(").Replace(")", "\)")
				$selectedFontSize = [int]$guestFontSizeInputs[0].Value
				& gswin32c -q -dBATCH -dNOPAUSE -o tag1.tmp -sDEVICE=pdfwrite "-dFirstPage=$selectedTagPage" "-dLastPage=$selectedTagPage" "$inputFilePath"
				$postScriptNameCommands = "/Helvetica-Narrow-Bold findfont $selectedFontSize scalefont setfont newpath $singleTagCenterX $nameBaselineY moveto ($escapedGuestName) dup stringwidth pop 2 div neg 0 rmoveto show quit"
				& gswin32c -q -dBATCH -dNOPAUSE -o tag.tmp -sDEVICE=pdfwrite -dDEVICEWIDTHPOINTS=612 -dDEVICEHEIGHTPOINTS=792 -c $postScriptNameCommands -f
				& pdftk tag1.tmp stamp tag.tmp output "$outputFilePath"
			}

		} elseif ($script:generateMode -is [string]) {
			$statusMessageLabel.Text = "Running PDF utility..."
			$mainForm.Refresh()
			if ($script:generateMode -eq "margin") {
				& gswin32c -q -dBATCH -dNOPAUSE -o "$outputFilePath" -sDEVICE=pdfwrite -dDEVICEWIDTHPOINTS=612 -dDEVICEHEIGHTPOINTS=792 -dFIXEDMEDIA -c "<</Install {13.77 17.82 translate .955 .955 scale } bind >> setpagedevice" -f "$inputFilePath"
			} elseif ($script:generateMode -eq "dup") {
				& gswin32c -q -dBATCH -dNOPAUSE -sDEVICE=pdfwrite -o "$outputFilePath" "$inputFilePath" "$inputFilePath"
			} elseif ($script:generateMode -eq "png") {
				$selectedDpi = [int]$pngResolutionDpiInput.Value
				& gswin32c -dBATCH -dNOPAUSE -sDEVICE=png16m "-sOutputFile=$outputFilePath" -dGraphicsAlphaBits=4 -dTextAlphaBits=4 "-r$selectedDpi" -q "$inputFilePath" -c quit
			} elseif ($script:generateMode -eq "extract") {
				$selectedExtractPage = [int]$extractPageNumberInput.Value
				& gswin32c -q -dBATCH -dNOPAUSE -o "$outputFilePath" -sDEVICE=pdfwrite "-dFirstPage=$selectedExtractPage" "-dLastPage=$selectedExtractPage" "$inputFilePath"
			}
		}

		Remove-Item "*.tmp" -Force -ErrorAction SilentlyContinue
		if (-not (Test-Path $outputFilePath) -or (Get-Item $outputFilePath).Length -eq 0) {
		    throw "Failed to generate output file. The source PDF may be encrypted or corrupted."
		}
		$statusMessageLabel.Text = "Done! Saved $([System.IO.Path]::GetFileName($outputFilePath))"
		if ($openOutputWhenFinishedCheckBox.Checked -and (Test-Path $outputFilePath)) {
			Start-Process "$outputFilePath"
		}
	} catch {
		$statusMessageLabel.Text = "Error occurred."
		[System.Windows.Forms.MessageBox]::Show($_.Exception.Message, "Error", "OK", "Error")
	} finally {
		Remove-Item "*.tmp" -Force -ErrorAction SilentlyContinue
		if ($pushedLocation) { Pop-Location }
		$mainForm.Cursor = [System.Windows.Forms.Cursors]::Default
		$generateButton.Enabled = $true
	}
})

& $synchronizeUserInterfaceState
$mainForm.ClientSize = New-Object System.Drawing.Size(544, ($footerDisclaimerLabel.Bottom + 12))
[void]$mainForm.ShowDialog()
$mainForm.Dispose()
