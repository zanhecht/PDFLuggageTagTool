#PDF Luggage Tag Tool v3.0 - Created 11/13/2026 by ahecht
#http://www3.zansstuff.com/luggage-tags

#Compile to EXE in PowerShell using:
#Install-Module ps2exe -Scope CurrentUser
#Invoke-ps2exe -inputFile "LuggageTags.ps1" -outputFile "LuggageTags.exe" -noConsole

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$ScriptDirectory = if ($MyInvocation.MyCommand.Path) {
    Split-Path -Parent $MyInvocation.MyCommand.Path
} else {
    [System.IO.Path]::GetDirectoryName([System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName)
}
$BinaryDirectory = Join-Path $ScriptDirectory "bin"
$env:PATH = "$BinaryDirectory;$env:PATH"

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

# --- Helper: Binary-Safe ASCII String Replacement (Replaces xvi32) ---
function Invoke-PdfAsciiReplace {
	param(
		[string]$FilePath,
		[string]$SearchText,
		[string]$ReplaceText
	)
	$isoEncoding = [System.Text.Encoding]::GetEncoding("ISO-8859-1")
	$rawPdfText = [System.IO.File]::ReadAllText($FilePath, $isoEncoding)
	$updatedPdfText = $rawPdfText.Replace($SearchText, $ReplaceText)
	[System.IO.File]::WriteAllText($FilePath, $updatedPdfText, $isoEncoding)
}

# --- Main Form ---
$mainForm = New-Object System.Windows.Forms.Form
$mainForm.Text = "PDF Luggage Tag Tool v3.0"
$mainForm.AutoScaleMode = [System.Windows.Forms.AutoScaleMode]::Dpi
$mainForm.ClientSize = New-Object System.Drawing.Size(544, 475)
$mainForm.StartPosition = "CenterScreen"
$mainForm.FormBorderStyle = "FixedDialog"
$mainForm.MaximizeBox = $false
$mainForm.Font = New-Object System.Drawing.Font("Segoe UI", 9)

# --- 1. Mode Selection Group ---
$actionSelectionGroup = New-Object System.Windows.Forms.GroupBox
$actionSelectionGroup.Text = "1. Select Action"
$actionSelectionGroup.Location = New-Object System.Drawing.Point(12, 10)
$actionSelectionGroup.Size = New-Object System.Drawing.Size(520, 55)
$mainForm.Controls.Add($actionSelectionGroup)

$fourTagsModeRadio = New-Object System.Windows.Forms.RadioButton
$fourTagsModeRadio.Text = "Create 4-Tag Page"
$fourTagsModeRadio.Location = New-Object System.Drawing.Point(15, 22)
$fourTagsModeRadio.AutoSize = $true
$fourTagsModeRadio.Checked = $true
$actionSelectionGroup.Controls.Add($fourTagsModeRadio)

$singleTagModeRadio = New-Object System.Windows.Forms.RadioButton
$singleTagModeRadio.Text = "Add Name to Single Tag"
$singleTagModeRadio.Location = New-Object System.Drawing.Point(165, 22)
$singleTagModeRadio.AutoSize = $true
$actionSelectionGroup.Controls.Add($singleTagModeRadio)

$pdfUtilitiesModeRadio = New-Object System.Windows.Forms.RadioButton
$pdfUtilitiesModeRadio.Text = "Additional PDF Utilities"
$pdfUtilitiesModeRadio.Location = New-Object System.Drawing.Point(345, 22)
$pdfUtilitiesModeRadio.AutoSize = $true
$actionSelectionGroup.Controls.Add($pdfUtilitiesModeRadio)

# --- 2. Files & Source Settings Group ---
$fileSettingsGroup = New-Object System.Windows.Forms.GroupBox
$fileSettingsGroup.Text = "2. Source & Output PDF"
$fileSettingsGroup.Location = New-Object System.Drawing.Point(12, 72)
$fileSettingsGroup.Size = New-Object System.Drawing.Size(520, 145)
$mainForm.Controls.Add($fileSettingsGroup)

# Input PDF
$inputFileLabel = New-Object System.Windows.Forms.Label
$inputFileLabel.Text = "Input PDF:"
$inputFileLabel.Location = New-Object System.Drawing.Point(15, 26)
$inputFileLabel.AutoSize = $true
$fileSettingsGroup.Controls.Add($inputFileLabel)

$inputFileTextBox = New-Object System.Windows.Forms.TextBox
$inputFileTextBox.Location = New-Object System.Drawing.Point(90, 23)
$inputFileTextBox.Size = New-Object System.Drawing.Size(325, 23)
$fileSettingsGroup.Controls.Add($inputFileTextBox)

$browseInputButton = New-Object System.Windows.Forms.Button
$browseInputButton.Text = "Browse..."
$browseInputButton.Location = New-Object System.Drawing.Point(425, 22)
$browseInputButton.Size = New-Object System.Drawing.Size(80, 25)
$fileSettingsGroup.Controls.Add($browseInputButton)

# Document Type + Page Number + Download Links
$cruiseDocumentsRadio = New-Object System.Windows.Forms.RadioButton
$cruiseDocumentsRadio.Text = "Cruise Documents (Page:"
$cruiseDocumentsRadio.Location = New-Object System.Drawing.Point(90, 56)
$cruiseDocumentsRadio.AutoSize = $true
$cruiseDocumentsRadio.Checked = $true
$fileSettingsGroup.Controls.Add($cruiseDocumentsRadio)

$tagPageNumberInput = New-Object System.Windows.Forms.NumericUpDown
$tagPageNumberInput.Location = New-Object System.Drawing.Point(($cruiseDocumentsRadio.Right + 2), 54)
$tagPageNumberInput.Size = New-Object System.Drawing.Size(50, 23)
$tagPageNumberInput.Minimum = 1
$tagPageNumberInput.Maximum = 999
$tagPageNumberInput.Value = 9
$fileSettingsGroup.Controls.Add($tagPageNumberInput)
$tagPageNumberInput.BringToFront()

$closingParenthesisLabel = New-Object System.Windows.Forms.Label
$closingParenthesisLabel.Text = ")"
$closingParenthesisLabel.Location = New-Object System.Drawing.Point(($tagPageNumberInput.Right + 2), 57)
$closingParenthesisLabel.AutoSize = $true
$fileSettingsGroup.Controls.Add($closingParenthesisLabel)

$luggageTagPdfRadio = New-Object System.Windows.Forms.RadioButton
$luggageTagPdfRadio.Text = "Luggage Tag PDF (Page 1)"
$luggageTagPdfRadio.Location = New-Object System.Drawing.Point(($closingParenthesisLabel.Right + 12), 56)
$luggageTagPdfRadio.AutoSize = $true
$fileSettingsGroup.Controls.Add($luggageTagPdfRadio)

# Download Helper Links
$downloadCruiseDocsLink = New-Object System.Windows.Forms.LinkLabel
$downloadCruiseDocsLink.Text = "Download Cruise Docs"
$downloadCruiseDocsLink.Location = New-Object System.Drawing.Point(90, 83)
$downloadCruiseDocsLink.AutoSize = $true
$downloadCruiseDocsLink.Add_LinkClicked({ Start-Process "https://secure.royalcaribbean.com/edocs/displayBookingSelection.do" })
$fileSettingsGroup.Controls.Add($downloadCruiseDocsLink)

$downloadLuggageTagsLink = New-Object System.Windows.Forms.LinkLabel
$downloadLuggageTagsLink.Text = "Download Luggage Tags"
$downloadLuggageTagsLink.Location = New-Object System.Drawing.Point(235, 83)
$downloadLuggageTagsLink.AutoSize = $true
$downloadLuggageTagsLink.Add_LinkClicked({ Start-Process "https://secure.royalcaribbean.com/beforeyouboard/boardingDocuments.do" })
$fileSettingsGroup.Controls.Add($downloadLuggageTagsLink)

# Output PDF
$outputFileLabel = New-Object System.Windows.Forms.Label
$outputFileLabel.Text = "Save As:"
$outputFileLabel.Location = New-Object System.Drawing.Point(15, 112)
$outputFileLabel.AutoSize = $true
$fileSettingsGroup.Controls.Add($outputFileLabel)

$outputFileTextBox = New-Object System.Windows.Forms.TextBox
$outputFileTextBox.Location = New-Object System.Drawing.Point(90, 109)
$outputFileTextBox.Size = New-Object System.Drawing.Size(325, 23)
$fileSettingsGroup.Controls.Add($outputFileTextBox)

$saveAsButton = New-Object System.Windows.Forms.Button
$saveAsButton.Text = "Save As..."
$saveAsButton.Location = New-Object System.Drawing.Point(425, 108)
$saveAsButton.Size = New-Object System.Drawing.Size(80, 25)
$fileSettingsGroup.Controls.Add($saveAsButton)

# --- 3. Guest Names & Font Sizes Group ---
$guestTagsGroup = New-Object System.Windows.Forms.GroupBox
$guestTagsGroup.Text = "3. Guest Names & Font Sizes (Leave blank for no names; <=15 chars fits well at size 18)"
$guestTagsGroup.Location = New-Object System.Drawing.Point(12, 224)
$guestTagsGroup.Size = New-Object System.Drawing.Size(520, 155)
$mainForm.Controls.Add($guestTagsGroup)

$guestNameTextBoxes = @()
$guestFontSizeInputs = @()

for ($tagIndex = 0; $tagIndex -lt 4; $tagIndex++) {
	$verticalPosition = 26 + ($tagIndex * 30)

	$tagNumberLabel = New-Object System.Windows.Forms.Label
	$tagNumberLabel.Text = "Tag #$($tagIndex + 1):"
	$tagNumberLabel.Location = New-Object System.Drawing.Point(15, ($verticalPosition + 3))
	$tagNumberLabel.AutoSize = $true
	$guestTagsGroup.Controls.Add($tagNumberLabel)

	$guestNameTextBox = New-Object System.Windows.Forms.TextBox
	$guestNameTextBox.Location = New-Object System.Drawing.Point(70, $verticalPosition)
	$guestNameTextBox.Size = New-Object System.Drawing.Size(245, 23)
	$guestTagsGroup.Controls.Add($guestNameTextBox)
	$guestNameTextBoxes += $guestNameTextBox

	$fontSizeLabel = New-Object System.Windows.Forms.Label
	$fontSizeLabel.Text = "Size:"
	$fontSizeLabel.Location = New-Object System.Drawing.Point(325, ($verticalPosition + 3))
	$fontSizeLabel.AutoSize = $true
	$guestTagsGroup.Controls.Add($fontSizeLabel)

	$fontSizeInput = New-Object System.Windows.Forms.NumericUpDown
	$fontSizeInput.Location = New-Object System.Drawing.Point(360, $verticalPosition)
	$fontSizeInput.Size = New-Object System.Drawing.Size(50, 23)
	$fontSizeInput.Minimum = 6
	$fontSizeInput.Maximum = 36
	$fontSizeInput.Value = 12
	$guestTagsGroup.Controls.Add($fontSizeInput)
	$guestFontSizeInputs += $fontSizeInput
}

$copyFirstTagToAllButton = New-Object System.Windows.Forms.Button
$copyFirstTagToAllButton.Text = "Copy #1 to All"
$copyFirstTagToAllButton.Location = New-Object System.Drawing.Point(418, 25)
$copyFirstTagToAllButton.Size = New-Object System.Drawing.Size(90, 25)
$copyFirstTagToAllButton.Add_Click({
	for ($tagIndex = 1; $tagIndex -lt 4; $tagIndex++) {
		$guestNameTextBoxes[$tagIndex].Text = $guestNameTextBoxes[0].Text
		$guestFontSizeInputs[$tagIndex].Value = $guestFontSizeInputs[0].Value
	}
})
$guestTagsGroup.Controls.Add($copyFirstTagToAllButton)

# --- 3b. Additional Utilities Panel (Radio Buttons) ---
$pdfUtilitiesGroup = New-Object System.Windows.Forms.GroupBox
$pdfUtilitiesGroup.Text = "3. Additional PDF Utility Settings"
$pdfUtilitiesGroup.Location = New-Object System.Drawing.Point(12, 224)
$pdfUtilitiesGroup.Size = New-Object System.Drawing.Size(520, 155)
$pdfUtilitiesGroup.Visible = $false
$mainForm.Controls.Add($pdfUtilitiesGroup)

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

# --- Bottom Controls ---
$openOutputWhenFinishedCheckBox = New-Object System.Windows.Forms.CheckBox
$openOutputWhenFinishedCheckBox.Text = "Open output file when finished"
$openOutputWhenFinishedCheckBox.Location = New-Object System.Drawing.Point(15, 395)
$openOutputWhenFinishedCheckBox.AutoSize = $true
$openOutputWhenFinishedCheckBox.Checked = $true
$mainForm.Controls.Add($openOutputWhenFinishedCheckBox)

$statusMessageLabel = New-Object System.Windows.Forms.Label
$statusMessageLabel.Text = "Ready."
$statusMessageLabel.Location = New-Object System.Drawing.Point(15, 435)
$statusMessageLabel.Size = New-Object System.Drawing.Size(330, 25)
$statusMessageLabel.ForeColor = [System.Drawing.Color]::DarkBlue
$mainForm.Controls.Add($statusMessageLabel)

$generateButton = New-Object System.Windows.Forms.Button
$generateButton.Text = "Generate"
$generateButton.Location = New-Object System.Drawing.Point(360, 428)
$generateButton.Size = New-Object System.Drawing.Size(85, 32)
$mainForm.AcceptButton = $generateButton
$mainForm.Controls.Add($generateButton)

$exitButton = New-Object System.Windows.Forms.Button
$exitButton.Text = "Exit"
$exitButton.Location = New-Object System.Drawing.Point(450, 428)
$exitButton.Size = New-Object System.Drawing.Size(82, 32)
$exitButton.Add_Click({ $mainForm.Close() })
$mainForm.Controls.Add($exitButton)

# --- UI State Sync Logic ---
$updateDefaultOutputPath = {
	if ([string]::IsNullOrWhiteSpace($inputFileTextBox.Text)) { return }
	$inputDirectory = [System.IO.Path]::GetDirectoryName($inputFileTextBox.Text)
	$inputBaseName = [System.IO.Path]::GetFileNameWithoutExtension($inputFileTextBox.Text)

	if ($fourTagsModeRadio.Checked) {
		$outputFileTextBox.Text = Join-Path $inputDirectory "$($inputBaseName)_Tags.pdf"
	} elseif ($singleTagModeRadio.Checked) {
		$tagNamePrefix = if ($guestNameTextBoxes[0].Text) { $guestNameTextBoxes[0].Text } else { $inputBaseName }
		$outputFileTextBox.Text = Join-Path $inputDirectory "$tagNamePrefix Tags.pdf"
	} elseif ($pdfUtilitiesModeRadio.Checked) {
		if ($addMarginUtilityRadio.Checked) {
			$outputFileTextBox.Text = Join-Path $inputDirectory "$($inputBaseName)_margin.pdf"
		} elseif ($duplicatePageUtilityRadio.Checked) {
			$outputFileTextBox.Text = Join-Path $inputDirectory "$($inputBaseName)_2x.pdf"
		} elseif ($convertToPngUtilityRadio.Checked) {
			$outputFileTextBox.Text = Join-Path $inputDirectory "$($inputBaseName).png"
		} elseif ($extractPageUtilityRadio.Checked) {
			$outputFileTextBox.Text = Join-Path $inputDirectory "$($inputBaseName)_pg$($extractPageNumberInput.Value).pdf"
		}
	}
}

$synchronizeUserInterfaceState = {
	$guestTagsGroup.Visible = -not $pdfUtilitiesModeRadio.Checked
	$pdfUtilitiesGroup.Visible = $pdfUtilitiesModeRadio.Checked

	$cruiseDocumentsRadio.Enabled = -not $pdfUtilitiesModeRadio.Checked
	$luggageTagPdfRadio.Enabled = -not $pdfUtilitiesModeRadio.Checked
	$tagPageNumberInput.Enabled = (-not $pdfUtilitiesModeRadio.Checked) -and $cruiseDocumentsRadio.Checked

	for ($tagIndex = 1; $tagIndex -lt 4; $tagIndex++) {
		$guestNameTextBoxes[$tagIndex].Enabled = $fourTagsModeRadio.Checked
		$guestFontSizeInputs[$tagIndex].Enabled = $fourTagsModeRadio.Checked
	}
	$copyFirstTagToAllButton.Enabled = $fourTagsModeRadio.Checked

	$pngResolutionDpiInput.Enabled = $convertToPngUtilityRadio.Checked
	$extractPageNumberInput.Enabled = $extractPageUtilityRadio.Checked

	& $updateDefaultOutputPath
}

$fourTagsModeRadio.Add_CheckedChanged($synchronizeUserInterfaceState)
$singleTagModeRadio.Add_CheckedChanged($synchronizeUserInterfaceState)
$pdfUtilitiesModeRadio.Add_CheckedChanged($synchronizeUserInterfaceState)
$cruiseDocumentsRadio.Add_CheckedChanged($synchronizeUserInterfaceState)
$luggageTagPdfRadio.Add_CheckedChanged({
	if ($luggageTagPdfRadio.Checked) { $tagPageNumberInput.Value = 1 }
	& $synchronizeUserInterfaceState
})

$addMarginUtilityRadio.Add_CheckedChanged($synchronizeUserInterfaceState)
$duplicatePageUtilityRadio.Add_CheckedChanged($synchronizeUserInterfaceState)
$convertToPngUtilityRadio.Add_CheckedChanged($synchronizeUserInterfaceState)
$extractPageUtilityRadio.Add_CheckedChanged($synchronizeUserInterfaceState)

$pngResolutionDpiInput.Add_ValueChanged($updateDefaultOutputPath)
$extractPageNumberInput.Add_ValueChanged($updateDefaultOutputPath)
$guestNameTextBoxes[0].Add_TextChanged({ if ($singleTagModeRadio.Checked) { & $updateDefaultOutputPath } })

$browseInputButton.Add_Click({
	$openFileDialog = New-Object System.Windows.Forms.OpenFileDialog
	$openFileDialog.Filter = "PDF Files (*.pdf)|*.pdf"
	$openFileDialog.InitialDirectory = $ScriptDirectory
	if ($openFileDialog.ShowDialog() -eq "OK") {
		$inputFileTextBox.Text = $openFileDialog.FileName
		& $updateDefaultOutputPath
	}
})

$saveAsButton.Add_Click({
	$saveFileDialog = New-Object System.Windows.Forms.SaveFileDialog
	if ($pdfUtilitiesModeRadio.Checked -and $convertToPngUtilityRadio.Checked) {
		$saveFileDialog.Filter = "PNG Image (*.png)|*.png"
	} else {
		$saveFileDialog.Filter = "PDF Files (*.pdf)|*.pdf"
	}
	if ($outputFileTextBox.Text) {
		$saveFileDialog.InitialDirectory = [System.IO.Path]::GetDirectoryName($outputFileTextBox.Text)
		$saveFileDialog.FileName = [System.IO.Path]::GetFileName($outputFileTextBox.Text)
	}
	if ($saveFileDialog.ShowDialog() -eq "OK") { $outputFileTextBox.Text = $saveFileDialog.FileName }
})

# --- Execution Logic ---
$generateButton.Add_Click({
	$inputFilePath = $inputFileTextBox.Text.Trim()
	$outputFilePath = $outputFileTextBox.Text.Trim()

	if (-not (Test-Path $inputFilePath)) {
		[System.Windows.Forms.MessageBox]::Show("Please select a valid Input PDF file.", "Missing Input", "OK", "Warning")
		return
	}
	if ([string]::IsNullOrWhiteSpace($outputFilePath)) {
		[System.Windows.Forms.MessageBox]::Show("Please specify an output file path.", "Missing Output", "OK", "Warning")
		return
	}
	if ($inputFilePath -eq $outputFilePath) {
		[System.Windows.Forms.MessageBox]::Show("Output file must be different from the input PDF.", "File Conflict", "OK", "Warning")
		return
	}

	# Check if the output file is currently locked by a PDF reader or image viewer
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

	$generateButton.Enabled = $false
	$mainForm.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
	Push-Location $ScriptDirectory

	try {
		Remove-Item "*.tmp" -Force -ErrorAction SilentlyContinue
		$selectedTagPage = [int]$tagPageNumberInput.Value

		if ($fourTagsModeRadio.Checked) {
			$statusMessageLabel.Text = "Extracting tag from page $selectedTagPage..."
			$mainForm.Refresh()
			& gswin32c -q -dBATCH -dNOPAUSE -o tag.tmp -sDEVICE=pdfwrite -dUseCropbox "-dFirstPage=$selectedTagPage" "-dLastPage=$selectedTagPage" "$inputFilePath"

			$statusMessageLabel.Text = "Cropping and arranging 4 tags..."
			$mainForm.Refresh()
			Invoke-PdfAsciiReplace -FilePath "tag.tmp" -SearchText "[0 0 612.0 792.0]" -ReplaceText "[237.75 0 363.75 792.0]"
			& gswin32c -q -dBATCH -dNOPAUSE -o tag1.tmp -sDEVICE=pdfwrite -dUseCropbox tag.tmp 2>$null
			Invoke-PdfAsciiReplace -FilePath "tag1.tmp" -SearchText "/CropBox [237.75 0 363.75 792.0]" -ReplaceText ""

			& gswin32c -q -dBATCH -dNOPAUSE -o tag.tmp -sDEVICE=pdfwrite -dDEVICEWIDTHPOINTS=612 -dFIXEDMEDIA -c "<</PageOffset [-189.05 0]>>setpagedevice" -f tag1.tmp 2>$null
			& gswin32c -q -dBATCH -dNOPAUSE -o tag1.tmp -sDEVICE=pdfwrite -dDEVICEWIDTHPOINTS=612 -dFIXEDMEDIA -c "<</PageOffset [129.6 0]>>setpagedevice" -f tag.tmp 2>$null
			& pdftk tag.tmp stamp tag1.tmp output tag2.tmp
			& gswin32c -q -dBATCH -dNOPAUSE -o tag1.tmp -sDEVICE=pdfwrite -dDEVICEWIDTHPOINTS=612 -dFIXEDMEDIA -c "<</PageOffset [259.2 0]>>setpagedevice" -f tag2.tmp 2>$null
			& pdftk tag1.tmp stamp tag2.tmp output tag.tmp

			$hasAnyGuestNames = ($guestNameTextBoxes | Where-Object { $_.Text.Trim() -ne "" }).Count -gt 0
			if ($hasAnyGuestNames) {
				$statusMessageLabel.Text = "Stamping guest names..."
				$mainForm.Refresh()
				$tagHorizontalCenters = @(111.6, 241.2, 370.8, 500.4)
				$postScriptNameCommands = ""
				for ($tagIndex = 0; $tagIndex -lt 4; $tagIndex++) {
					$escapedGuestName = $guestNameTextBoxes[$tagIndex].Text.Replace("(", "\(").Replace(")", "\)")
					$selectedFontSize = [int]$guestFontSizeInputs[$tagIndex].Value
					$postScriptNameCommands += "/Helvetica-Narrow-Bold findfont $selectedFontSize scalefont setfont newpath $($tagHorizontalCenters[$tagIndex]) 370.2 moveto ($escapedGuestName) dup stringwidth pop 2 div neg 0 rmoveto show "
				}
				$postScriptNameCommands += "quit"
				& gswin32c -q -dBATCH -dNOPAUSE -o tag1.tmp -sDEVICE=pdfwrite -dDEVICEWIDTHPOINTS=612 -dDEVICEHEIGHTPOINTS=792 -c $postScriptNameCommands -f
				& pdftk tag.tmp stamp tag1.tmp output tag2.tmp
			} else {
				Copy-Item tag.tmp tag2.tmp -Force
			}

			$statusMessageLabel.Text = "Adding cut lines..."
			$mainForm.Refresh()
			$postScriptCutLines = "newpath 0 399.5 moveto 612 399.5 lineto 1 setlinewidth .784 setgray stroke newpath 46.8 0 moveto 46.8 792 lineto stroke newpath 176.4 0 moveto 176.4 792 lineto stroke newpath 306.0 0 moveto 306.0 792 lineto stroke newpath 435.6 0 moveto 435.6 792 lineto stroke newpath 565.2 0 moveto 565.2 792 lineto stroke quit"
			& gswin32c -q -dBATCH -dNOPAUSE -o tag1.tmp -sDEVICE=pdfwrite -dDEVICEWIDTHPOINTS=612 -dDEVICEHEIGHTPOINTS=792 -c $postScriptCutLines -f
			& pdftk tag2.tmp stamp tag1.tmp output "$outputFilePath"

		} elseif ($singleTagModeRadio.Checked) {
			$statusMessageLabel.Text = "Inserting name onto single tag..."
			$mainForm.Refresh()
			$escapedGuestName = $guestNameTextBoxes[0].Text.Replace("(", "\(").Replace(")", "\)")
			$selectedFontSize = [int]$guestFontSizeInputs[0].Value
			& gswin32c -q -dBATCH -dNOPAUSE -o tag1.tmp -sDEVICE=pdfwrite "-dFirstPage=$selectedTagPage" "-dLastPage=$selectedTagPage" "$inputFilePath"
			$postScriptNameCommands = "/Helvetica-Narrow-Bold findfont $selectedFontSize scalefont setfont newpath 300.75 370.2 moveto ($escapedGuestName) dup stringwidth pop 2 div neg 0 rmoveto show quit"
			& gswin32c -q -dBATCH -dNOPAUSE -o tag1name.tmp -sDEVICE=pdfwrite -dDEVICEWIDTHPOINTS=612 -dDEVICEHEIGHTPOINTS=792 -c $postScriptNameCommands -f
			& pdftk tag1.tmp stamp tag1name.tmp output "$outputFilePath"

		} elseif ($pdfUtilitiesModeRadio.Checked) {
			$statusMessageLabel.Text = "Running PDF utility..."
			$mainForm.Refresh()
			if ($addMarginUtilityRadio.Checked) {
				& gswin32c -q -dBATCH -dNOPAUSE -o "$outputFilePath" -sDEVICE=pdfwrite -dDEVICEWIDTHPOINTS=612 -dDEVICEHEIGHTPOINTS=792 -dFIXEDMEDIA -c "<</Install {13.77 17.82 translate .955 .955 scale } bind >> setpagedevice" -f "$inputFilePath"
			} elseif ($duplicatePageUtilityRadio.Checked) {
				& gswin32c -q -dBATCH -dNOPAUSE -sDEVICE=pdfwrite -o "$outputFilePath" "$inputFilePath" "$inputFilePath"
			} elseif ($convertToPngUtilityRadio.Checked) {
				$selectedDpi = [int]$pngResolutionDpiInput.Value
				& gswin32c -dBATCH -dNOPAUSE -sDEVICE=png16m "-sOutputFile=$outputFilePath" -dGraphicsAlphaBits=4 -dTextAlphaBits=4 "-r$selectedDpi" -q "$inputFilePath" -c quit
			} elseif ($extractPageUtilityRadio.Checked) {
				$selectedExtractPage = [int]$extractPageNumberInput.Value
				& gswin32c -q -dBATCH -dNOPAUSE -o "$outputFilePath" -sDEVICE=pdfwrite "-dFirstPage=$selectedExtractPage" "-dLastPage=$selectedExtractPage" "$inputFilePath"
			}
		}

		Remove-Item "*.tmp" -Force -ErrorAction SilentlyContinue
		$statusMessageLabel.Text = "Done! Saved to $([System.IO.Path]::GetFileName($outputFilePath))"
		if ($openOutputWhenFinishedCheckBox.Checked -and (Test-Path $outputFilePath)) {
			Start-Process "$outputFilePath"
		}
	} catch {
		$statusMessageLabel.Text = "Error occurred."
		[System.Windows.Forms.MessageBox]::Show($_.Exception.Message, "Error", "OK", "Error")
	} finally {
		Pop-Location
		$mainForm.Cursor = [System.Windows.Forms.Cursors]::Default
		$generateButton.Enabled = $true
	}
})

$mainForm.ClientSize = New-Object System.Drawing.Size(544, 475)
[void]$mainForm.ShowDialog()