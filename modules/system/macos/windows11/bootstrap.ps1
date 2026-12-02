[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = [Security.Principal.WindowsPrincipal]::new($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run this in an elevated Windows PowerShell window under your own account.'
}
if ($env:PROCESSOR_ARCHITECTURE -ne 'ARM64') {
    throw 'Run this in native ARM64 Windows PowerShell.'
}

$temp = Join-Path $env:TEMP ([guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $temp | Out-Null
try {
    $archive = Join-Path $temp 'Win11Debloat.zip'
    Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/Raphire/Win11Debloat/releases/download/2026.10.30/Win11Debloat.zip' -OutFile $archive
    if ((Get-FileHash $archive).Hash -ne '6830BF501D2740C3317133AC0ECDC2A3AB80ED7F6C83E7F0F20DC66AFBF758A7') {
        throw 'Win11Debloat archive checksum mismatch.'
    }
    Expand-Archive -Path $archive -DestinationPath $temp
    $debloat = Join-Path $temp 'Win11Debloat-2026.10.30\Win11Debloat.ps1'
    $apps = @(
        'Clipchamp.Clipchamp', 'Microsoft.BingNews', 'Microsoft.BingWeather',
        'Microsoft.GetHelp', 'Microsoft.Getstarted', 'Microsoft.MicrosoftOfficeHub',
        'Microsoft.MicrosoftSolitaireCollection', 'Microsoft.MixedReality.Portal', 'Microsoft.OutlookForWindows',
        'Microsoft.People', 'Microsoft.PowerAutomateDesktop', 'Microsoft.SkypeApp',
        'Microsoft.Todos', 'Microsoft.WindowsFeedbackHub', 'Microsoft.WindowsMaps',
        'Microsoft.YourPhone', 'Microsoft.ZuneMusic', 'Microsoft.ZuneVideo',
        'Microsoft.GamingApp', 'Microsoft.XboxApp', 'Microsoft.XboxGamingOverlay',
        'Microsoft.XboxIdentityProvider', 'Microsoft.XboxSpeechToTextOverlay', 'MicrosoftWindows.CrossDevice',
        'MSTeams', 'Microsoft.OneDrive', 'Microsoft.Windows.AIHub',
        'Microsoft.XboxGameOverlay', 'Microsoft.Windows.DevHome', 'MicrosoftCorporationII.QuickAssist',
        'Microsoft.MicrosoftStickyNotes', 'Microsoft.WindowsSoundRecorder', 'Microsoft.WindowsCamera',
        'Microsoft.WindowsAlarms'
    )
    $debloatArgs = @(
        '-Silent', '-SkipExplorerRestart',
        '-RemoveApps', '-Apps', ($apps -join ','),
        '-DisableTelemetry', '-DisableSuggestions', '-DisableLockscreenTips',
        '-DisableDesktopSpotlight', '-DisableSettings365Ads', '-DisableEdgeAds',
        '-DisableBing', '-DisableStoreSearchSuggestions', '-DisableStartRecommended', '-DisableStartAllApps',
        '-DisableWidgets', '-DisableStartPhoneLink', '-HideSearchTb', '-HideTaskview',
        '-DisableCopilot', '-DisableRecall', '-DisableClickToDo', '-DisableAISvcAutoStart',
        '-DisableDVR', '-DisableGameBarIntegration', '-DisableDeliveryOptimization',
        '-DisableDeviceAutoAppDownload', '-ShowKnownFileExt'
    )
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $debloat @debloatArgs
    if ($LASTEXITCODE -ne 0) { throw "Win11Debloat exited with $LASTEXITCODE." }

    # Game Assist is absent from the pinned Win11Debloat app catalog.
    $gameAssist = 'Microsoft.Edge.GameAssist'
    Get-AppxProvisionedPackage -Online | Where-Object DisplayName -eq $gameAssist | ForEach-Object {
        Remove-AppxProvisionedPackage -Online -PackageName $_.PackageName | Out-Null
    }
    Get-AppxPackage -AllUsers -Name $gameAssist | ForEach-Object {
        Remove-AppxPackage -AllUsers -Package $_.PackageFullName
    }

    # Use the Configure Start Pins policy with applyOnce so edits made later persist.
    $layoutDir = Join-Path $env:ProgramData 'Windows11Base'
    New-Item -ItemType Directory -Path $layoutDir -Force | Out-Null
    $layoutPath = Join-Path $layoutDir 'start-pins.json'
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'start-pins.json') -Destination $layoutPath -Force
    $policy = 'HKCU:\Software\Policies\Microsoft\Windows\Explorer'
    if (-not (Test-Path $policy)) { New-Item -Path $policy -Force | Out-Null }
    New-ItemProperty -Path $policy -Name ConfigureStartPinsJSON -Value $layoutPath -PropertyType ExpandString -Force | Out-Null
    New-ItemProperty -Path $policy -Name ConfigureStartPins -Value 1 -PropertyType DWord -Force | Out-Null

    $scoop = Join-Path $HOME 'scoop\shims\scoop.ps1'
    if (-not (Test-Path $scoop)) {
        $installer = Join-Path $temp 'scoop-install.ps1'
        Invoke-WebRequest -UseBasicParsing -Uri 'https://raw.githubusercontent.com/ScoopInstaller/Install/1e2f334083d609986d8c8bc9e31ae8e87c39fab4/install.ps1' -OutFile $installer
        if ((Get-FileHash $installer).Hash -ne '94F983B190438311E006B957DB7C8422709E0BA62A6C2AC04E278164108F2512') {
            throw 'Scoop installer checksum mismatch.'
        }
        & $installer -RunAsAdmin
        if (-not (Test-Path $scoop)) { throw 'Scoop installation failed.' }
    }
    & $scoop install 7zip ripgrep fd
    if ($LASTEXITCODE -ne 0) { throw "Scoop exited with $LASTEXITCODE." }

} finally {
    Remove-Item $temp -Recurse -Force
}

Write-Host 'Base installed. Restart so the shell picks up the cleanup settings.'
Write-Host 'Keep the taskbar at the bottom and enable Automatically hide under Settings > Personalization > Taskbar > Taskbar behaviors.'
