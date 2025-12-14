# =========================================================
# CoPilot Cleaner v1.1
# Disable / Restore / Uninstall Windows 11 Copilot
# =========================================================

# ---- REQUIRE ADMIN ----
if (-not ([Security.Principal.WindowsPrincipal] `
    [Security.Principal.WindowsIdentity]::GetCurrent()
).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {

    Start-Process powershell.exe `
        -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" `
        -Verb RunAs
    exit
}

# ---- LOAD WPF ----
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

# =========================================================
# FUNCTIONS
# =========================================================

function Set-Status($text) {
    $StatusText.Text = "Status: $text"
}

function Disable-AI {

    Set-Status "Disabling Copilot and AI features..."

    # Copilot policy
    $copilotPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot"
    New-Item -Path $copilotPath -Force | Out-Null
    New-ItemProperty -Path $copilotPath -Name TurnOffWindowsCopilot -Value 1 -PropertyType DWord -Force | Out-Null

    # Recall
    $recallPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Recall"
    New-Item -Path $recallPath -Force | Out-Null
    New-ItemProperty -Path $recallPath -Name DisableRecall -Value 1 -PropertyType DWord -Force | Out-Null

    # Search AI
    $searchPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search"
    New-Item -Path $searchPath -Force | Out-Null
    Set-ItemProperty -Path $searchPath -Name BingSearchEnabled -Value 0
    Set-ItemProperty -Path $searchPath -Name CortanaConsent -Value 0

    # Telemetry
    $telemetryPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection"
    New-Item -Path $telemetryPath -Force | Out-Null
    New-ItemProperty -Path $telemetryPath -Name AllowTelemetry -Value 0 -PropertyType DWord -Force | Out-Null

    # Edge AI
    $edgePath = "HKLM:\SOFTWARE\Policies\Microsoft\Edge"
    New-Item -Path $edgePath -Force | Out-Null
    New-ItemProperty -Path $edgePath -Name HubsSidebarEnabled -Value 0 -PropertyType DWord -Force | Out-Null
    New-ItemProperty -Path $edgePath -Name DiscoverHubEnabled -Value 0 -PropertyType DWord -Force | Out-Null

    Set-Status "AI features disabled (restart recommended)"
}

function Restore-AI {

    Set-Status "Restoring AI features..."

    Remove-Item "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot" -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Recall" -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item "HKLM:\SOFTWARE\Policies\Microsoft\Edge" -Recurse -Force -ErrorAction SilentlyContinue

    $searchPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search"
    Set-ItemProperty -Path $searchPath -Name BingSearchEnabled -Value 1 -ErrorAction SilentlyContinue
    Set-ItemProperty -Path $searchPath -Name CortanaConsent -Value 1 -ErrorAction SilentlyContinue

    Set-Status "AI features restored (restart recommended)"
}

function Uninstall-Copilot {

    $confirm = [System.Windows.MessageBox]::Show(
        "This removes the Copilot interface by uninstalling Microsoft's Web Experience component.`n`nThis is reversible but intended for advanced users.`n`nContinue?",
        "Confirm Copilot Removal",
        "YesNo",
        "Warning"
    )

    if ($confirm -ne "Yes") { return }

    Set-Status "Removing Copilot UI..."

    $pkg = Get-AppxPackage -Name MicrosoftWindows.Client.WebExperience -ErrorAction SilentlyContinue

    if ($null -eq $pkg) {
        Set-Status "Copilot already removed"
        return
    }

    try {
        Remove-AppxPackage -Package $pkg.PackageFullName -ErrorAction Stop
        Set-Status "Copilot UI uninstalled (restart recommended)"
    }
    catch {
        Set-Status "Error removing Copilot"
    }
}

function Check-Status {

    $enabled = Test-Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot"
    $pkg = Get-AppxPackage -Name MicrosoftWindows.Client.WebExperience -ErrorAction SilentlyContinue

    if ($pkg -eq $null) {
        Set-Status "Copilot UI: Uninstalled"
    }
    elseif ($enabled) {
        Set-Status "Copilot: Disabled"
    }
    else {
        Set-Status "Copilot: Enabled"
    }
}

# =========================================================
# GUI (XAML)
# =========================================================

[xml]$XAML = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        Title="CoPilot Cleaner"
        Height="340"
        Width="420"
        ResizeMode="NoResize"
        WindowStartupLocation="CenterScreen">

    <Grid Margin="20">

        <TextBlock Text="CoPilot Cleaner"
                   FontSize="20"
                   FontWeight="Bold"
                   HorizontalAlignment="Center"
                   Margin="0,0,0,10"/>

        <Button Name="DisableBtn"
                Content="Disable Copilot &amp; AI"
                Height="40"
                Margin="0,30,0,0"/>

        <Button Name="UninstallBtn"
                Content="Uninstall Copilot (Advanced)"
                Height="40"
                Margin="0,90,0,0"/>

        <Button Name="RestoreBtn"
                Content="Restore Copilot &amp; AI"
                Height="30"
                Margin="0,145,0,0"/>

        <Button Name="CheckBtn"
                Content="Check Status"
                Height="30"
                Margin="0,195,0,0"/>

        <TextBlock Name="StatusText"
                   Text="Status: Ready"
                   FontSize="11"
                   Margin="0,255,0,0"/>

        <TextBlock Text="Restart recommended after changes"
                   FontSize="10"
                   Foreground="Gray"
                   Margin="0,275,0,0"/>

    </Grid>
</Window>
"@

$reader = New-Object System.Xml.XmlNodeReader $XAML
$window = [Windows.Markup.XamlReader]::Load($reader)

$DisableBtn   = $window.FindName("DisableBtn")
$UninstallBtn = $window.FindName("UninstallBtn")
$RestoreBtn   = $window.FindName("RestoreBtn")
$CheckBtn     = $window.FindName("CheckBtn")
$StatusText   = $window.FindName("StatusText")

$DisableBtn.Add_Click({ Disable-AI })
$UninstallBtn.Add_Click({ Uninstall-Copilot })
$RestoreBtn.Add_Click({ Restore-AI })
$CheckBtn.Add_Click({ Check-Status })

$window.ShowDialog() | Out-Null

