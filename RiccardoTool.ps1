# RiccardoTool Modern V3.2
# Based on V0.8 by Riccardo Plehan
# V3.2: System Info Bar, 1-Click "Setup Nuovo PC", Quick Search & Install, Modern WPF DNS Panel,
#       Diagnostics & PC Report, async Runspace engine, live log console, Chocolatey/Winget dual engine.

$appVersion  = "3.2"
$repoBaseUrl = "https://raw.githubusercontent.com/RC8Dev/WinTools/main"

# --- 1. Controllo Privilegi di Amministratore (supporta sia file locale sia avvio remoto irm | iex) ---
if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "Richiesta permessi di amministratore..." -ForegroundColor Yellow
    if (-not [string]::IsNullOrWhiteSpace($PSCommandPath) -and (Test-Path $PSCommandPath)) {
        Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs
    }
    else {
        Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"irm '$repoBaseUrl/RiccardoTool.ps1?r=$(Get-Random)' | iex`"" -Verb RunAs
    }
    exit
}

# --- 2. Setup Ambiente ---
Write-Host "Tool Created By Riccardo Plehan - Social ---> https://e-z.bio/richy88"
Write-Host "Avvio RiccardoTool V$appVersion..."
Write-Host "  _____   _____ ___  
 |  __ \ / ____/ _ \ 
 | |__) | |   | (_) |
 |  _  /| |    > _ < 
 | | \ \| |___| (_) |
 |_|  \_\\_____\___/ "

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

$scriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }

# Forza TLS 1.2 per download affidabili su Windows 10/11
[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072

# --- 3. Caricamento Catalogo Pacchetti (packages.json locale -> GitHub -> fallback) ---
function Get-FallbackCatalog {
    return [PSCustomObject]@{
        version  = "3.3-fallback"
        presets  = [PSCustomObject]@{
            all  = [PSCustomObject]@{ label = "Tutti (Win 10/11)"; exclude = @("kis", "kav", "quickheal-av", "geforce-game-ready-driver", "amd-ryzen-chipset") }
            lite = [PSCustomObject]@{ label = "Lite (Win 10/11)"; include = @("open-shell", "googlechrome", "thunderbird", "adobereader", "7zip.install", "libreoffice-fresh", "k-litecodecpackfull", "paint.net") }
        }
        packages = @(
            [PSCustomObject]@{ id = "googlechrome"; name = "Google Chrome"; category = "Internet & Mail"; winget = "Google.Chrome"; choco = "googlechrome"; fallbackUrl = "https://dl.google.com/chrome/install/GoogleChromeStandaloneEnterprise64.msi"; fallbackArgs = "/qn /norestart" }
            [PSCustomObject]@{ id = "thunderbird"; name = "Mozilla Thunderbird"; category = "Internet & Mail"; winget = "Mozilla.Thunderbird"; choco = "thunderbird"; fallbackUrl = "https://download.mozilla.org/?product=thunderbird-latest-SSL&os=win64&lang=it"; fallbackFile = "ThunderbirdSetup.exe"; fallbackArgs = "-ms" }
            [PSCustomObject]@{ id = "adobereader"; name = "Adobe Acrobat Reader"; category = "Ufficio & PDF"; winget = "Adobe.Acrobat.Reader.64-bit"; choco = "adobereader"; fallbackPage = "https://get.adobe.com/it/reader/" }
            [PSCustomObject]@{ id = "libreoffice-fresh"; name = "LibreOffice"; category = "Ufficio & PDF"; winget = "TheDocumentFoundation.LibreOffice"; choco = "libreoffice-fresh"; fallbackPage = "https://it.libreoffice.org/download/download/" }
            [PSCustomObject]@{ id = "7zip.install"; name = "7-Zip"; category = "Utility"; winget = "7zip.7zip"; choco = "7zip.install"; fallbackGithub = "ip7z/7zip"; fallbackPattern = "*-x64.exe"; fallbackArgs = "/S" }
            [PSCustomObject]@{ id = "cdburnerxp"; name = "CDBurnerXP"; category = "Utility"; winget = "Canneverbe.CDBurnerXP"; choco = "cdburnerxp"; fallbackUrl = "https://cdburnerxp.se/downloadsetup.exe"; fallbackArgs = "/VERYSILENT /NORESTART" }
            [PSCustomObject]@{ id = "open-shell"; name = "Open-Shell Menu"; category = "Sistema & UI"; winget = "Open-Shell.Open-Shell-Menu"; choco = "open-shell"; fallbackGithub = "Open-Shell/Open-Shell-Menu"; fallbackPattern = "*OpenShellSetup*.exe"; fallbackArgs = "/qn" }
            [PSCustomObject]@{ id = "k-litecodecpackfull"; name = "K-Lite Codec Pack Full"; category = "Multimedia"; winget = "CodecGuide.K-LiteCodecPack.Full"; choco = "k-litecodecpackfull"; fallbackPage = "https://codecguide.com/download_k-lite_codec_pack_full.htm" }
            [PSCustomObject]@{ id = "paint.net"; name = "Paint.NET"; category = "Multimedia"; winget = "dotPDN.PaintDotNet"; choco = "paint.net"; fallbackGithub = "paintdotnet/release"; fallbackPattern = "*install.x64.zip"; fallbackArgs = "/auto" }
            [PSCustomObject]@{ id = "kis"; name = "Kaspersky Internet Security"; category = "Sicurezza"; winget = $null; choco = "kis"; fallbackPage = "https://www.kaspersky.it/downloads" }
            [PSCustomObject]@{ id = "kav"; name = "Kaspersky Anti-Virus"; category = "Sicurezza"; winget = $null; choco = "kav"; fallbackPage = "https://www.kaspersky.it/downloads" }
            [PSCustomObject]@{ id = "quickheal-av"; name = "Quick Heal Antivirus"; category = "Sicurezza"; winget = $null; choco = $null; directUrl = "https://download.quickheal.com/builds/2600/av/italy/QHAV.EXE" }
            [PSCustomObject]@{ id = "geforce-game-ready-driver"; name = "NVIDIA GeForce Game Ready Driver"; category = "Driver"; winget = $null; choco = "geforce-game-ready-driver"; fallbackPage = "https://www.nvidia.com/it-it/drivers/" }
            [PSCustomObject]@{ id = "amd-ryzen-chipset"; name = "AMD Ryzen Chipset Driver"; category = "Driver"; winget = $null; choco = "amd-ryzen-chipset"; fallbackPage = "https://www.amd.com/en/support/download/drivers.html" }
        )
    }
}

function Merge-FallbackMetadata ($LoadedCatalog) {
    $fbMap = @{}
    foreach ($fp in (Get-FallbackCatalog).packages) { $fbMap[$fp.id] = $fp }
    $fbFields = @('directUrl', 'fallbackUrl', 'fallbackFile', 'fallbackArgs', 'fallbackGithub', 'fallbackPattern', 'fallbackPage')
    foreach ($p in $LoadedCatalog.packages) {
        if ($fbMap.ContainsKey($p.id)) {
            $ref = $fbMap[$p.id]
            foreach ($f in $fbFields) {
                $hasVal = ($p.PSObject.Properties[$f] -and -not [string]::IsNullOrWhiteSpace([string]$p.$f))
                $refHas = ($ref.PSObject.Properties[$f] -and -not [string]::IsNullOrWhiteSpace([string]$ref.$f))
                if (-not $hasVal -and $refHas) {
                    $p | Add-Member -NotePropertyName $f -NotePropertyValue $ref.$f -Force
                }
            }
        }
    }
    return $LoadedCatalog
}

function Load-PackageCatalog {
    $localJson = Join-Path $scriptDir "packages.json"
    if (Test-Path $localJson) {
        try {
            return (Merge-FallbackMetadata (Get-Content -Path $localJson -Raw -Encoding UTF8 | ConvertFrom-Json))
        }
        catch {
            Write-Warning "Errore lettura packages.json locale: $_"
        }
    }

    try {
        $resp = Invoke-WebRequest -Uri "$repoBaseUrl/packages.json?r=$(Get-Random)" -UseBasicParsing -TimeoutSec 6 -ErrorAction Stop
        return (Merge-FallbackMetadata ($resp.Content | ConvertFrom-Json))
    }
    catch {
        Write-Warning "Uso catalogo pacchetti interno (packages.json non raggiungibile)."
        return Get-FallbackCatalog
    }
}

$catalog = Load-PackageCatalog

# --- 4. Interfaccia Grafica (XAML) ---
[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="RiccardoTool Modern V3.2" Height="795" Width="1180"
        MinHeight="680" MinWidth="960"
        WindowStartupLocation="CenterScreen"
        ResizeMode="CanResize"
        Background="#1E1E1E" Foreground="White">
    <Window.Resources>
        <!-- Stile Pulsanti Moderni -->
        <Style TargetType="Button">
            <Setter Property="Background" Value="#333333"/>
            <Setter Property="Foreground" Value="White"/>
            <Setter Property="FontSize" Value="12.5"/>
            <Setter Property="Margin" Value="4,3"/>
            <Setter Property="Padding" Value="10,6"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="border" Background="{TemplateBinding Background}" CornerRadius="6" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="border" Property="Background" Value="#505050"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="border" Property="Background" Value="#007ACC"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="border" Property="Opacity" Value="0.45"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Stile CheckBox -->
        <Style TargetType="CheckBox">
            <Setter Property="Foreground" Value="#E0E0E0"/>
            <Setter Property="FontSize" Value="12.5"/>
            <Setter Property="Margin" Value="4,1"/>
            <Setter Property="VerticalContentAlignment" Value="Center"/>
        </Style>

        <!-- Stile ScrollBar Moderno Dark e Sottile -->
        <Style TargetType="ScrollBar">
            <Setter Property="Stylus.IsFlicksEnabled" Value="False"/>
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Width" Value="8"/>
            <Setter Property="MinWidth" Value="8"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ScrollBar">
                        <Grid Background="Transparent" Margin="1,2">
                            <Track x:Name="PART_Track" IsDirectionReversed="True">
                                <Track.DecreaseRepeatButton>
                                    <RepeatButton Command="ScrollBar.PageUpCommand" Opacity="0" Focusable="False"/>
                                </Track.DecreaseRepeatButton>
                                <Track.Thumb>
                                    <Thumb>
                                        <Thumb.Template>
                                            <ControlTemplate TargetType="Thumb">
                                                <Border x:Name="ThumbBorder" Background="#4A4A4F" CornerRadius="4"/>
                                                <ControlTemplate.Triggers>
                                                    <Trigger Property="IsMouseOver" Value="True">
                                                        <Setter TargetName="ThumbBorder" Property="Background" Value="#4CC9F0"/>
                                                    </Trigger>
                                                    <Trigger Property="IsDragging" Value="True">
                                                        <Setter TargetName="ThumbBorder" Property="Background" Value="#007ACC"/>
                                                    </Trigger>
                                                </ControlTemplate.Triggers>
                                            </ControlTemplate>
                                        </Thumb.Template>
                                    </Thumb>
                                </Track.Thumb>
                                <Track.IncreaseRepeatButton>
                                    <RepeatButton Command="ScrollBar.PageDownCommand" Opacity="0" Focusable="False"/>
                                </Track.IncreaseRepeatButton>
                            </Track>
                        </Grid>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Stile GroupBox -->
        <Style TargetType="GroupBox">
            <Setter Property="Foreground" Value="#4CC9F0"/>
            <Setter Property="FontSize" Value="13.5"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Margin" Value="3,2"/>
            <Setter Property="Padding" Value="6,4"/>
            <Setter Property="BorderBrush" Value="#3E3E42"/>
            <Setter Property="BorderThickness" Value="1"/>
        </Style>

        <!-- Stile ComboBox Moderno Dark -->
        <Style TargetType="ComboBox">
            <Setter Property="Foreground" Value="White"/>
            <Setter Property="Background" Value="#252526"/>
            <Setter Property="BorderBrush" Value="#3E3E42"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="SnapsToDevicePixels" Value="True"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ComboBox">
                        <Grid>
                            <ToggleButton x:Name="ToggleButton"
                                          Focusable="False"
                                          IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}"
                                          ClickMode="Press">
                                <ToggleButton.Template>
                                    <ControlTemplate TargetType="ToggleButton">
                                        <Border x:Name="Border"
                                                Background="#252526"
                                                BorderBrush="#3E3E42"
                                                BorderThickness="1"
                                                CornerRadius="6">
                                            <Grid>
                                                <Grid.ColumnDefinitions>
                                                    <ColumnDefinition Width="*"/>
                                                    <ColumnDefinition Width="24"/>
                                                </Grid.ColumnDefinitions>
                                                <Path x:Name="Arrow" Grid.Column="1"
                                                      Data="M 0 0 L 4 4 L 8 0 Z"
                                                      Fill="#CCCCCC"
                                                      HorizontalAlignment="Center"
                                                      VerticalAlignment="Center"/>
                                            </Grid>
                                        </Border>
                                        <ControlTemplate.Triggers>
                                            <Trigger Property="IsMouseOver" Value="True">
                                                <Setter TargetName="Border" Property="Background" Value="#2D2D30"/>
                                                <Setter TargetName="Border" Property="BorderBrush" Value="#4CC9F0"/>
                                                <Setter TargetName="Arrow" Property="Fill" Value="#4CC9F0"/>
                                            </Trigger>
                                            <Trigger Property="IsChecked" Value="True">
                                                <Setter TargetName="Border" Property="BorderBrush" Value="#4CC9F0"/>
                                                <Setter TargetName="Arrow" Property="Fill" Value="#4CC9F0"/>
                                            </Trigger>
                                        </ControlTemplate.Triggers>
                                    </ControlTemplate>
                                </ToggleButton.Template>
                            </ToggleButton>

                            <ContentPresenter x:Name="ContentSite"
                                              IsHitTestVisible="False"
                                              Content="{TemplateBinding SelectionBoxItem}"
                                              ContentTemplate="{TemplateBinding SelectionBoxItemTemplate}"
                                              ContentTemplateSelector="{TemplateBinding ItemTemplateSelector}"
                                              Margin="9,2,26,2"
                                              VerticalAlignment="Center"
                                              HorizontalAlignment="Left"/>

                            <Popup x:Name="Popup"
                                   Placement="Bottom"
                                   IsOpen="{TemplateBinding IsDropDownOpen}"
                                   AllowsTransparency="True"
                                   Focusable="False"
                                   PopupAnimation="Slide">
                                <Grid MinWidth="{TemplateBinding ActualWidth}"
                                      MaxHeight="{TemplateBinding MaxDropDownHeight}">
                                    <Border Background="#252526"
                                            BorderBrush="#4CC9F0"
                                            BorderThickness="1"
                                            CornerRadius="6"
                                            Margin="0,3,0,0"
                                            Padding="2">
                                        <ScrollViewer VerticalScrollBarVisibility="Auto" SnapsToDevicePixels="True">
                                            <StackPanel IsItemsHost="True" KeyboardNavigation.DirectionalNavigation="Contained"/>
                                        </ScrollViewer>
                                    </Border>
                                </Grid>
                            </Popup>
                        </Grid>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter Property="Opacity" Value="0.45"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Stile ComboBoxItem Moderno Dark -->
        <Style TargetType="ComboBoxItem">
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Foreground" Value="#E0E0E0"/>
            <Setter Property="Padding" Value="8,5"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ComboBoxItem">
                        <Border x:Name="ItemBorder" Background="{TemplateBinding Background}" CornerRadius="4" Padding="{TemplateBinding Padding}" Margin="1">
                            <ContentPresenter VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsHighlighted" Value="True">
                                <Setter TargetName="ItemBorder" Property="Background" Value="#007ACC"/>
                                <Setter Property="Foreground" Value="White"/>
                            </Trigger>
                            <Trigger Property="IsSelected" Value="True">
                                <Setter TargetName="ItemBorder" Property="Background" Value="#333337"/>
                                <Setter Property="Foreground" Value="#4CC9F0"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
    </Window.Resources>

    <Grid>
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>
        <Grid.ColumnDefinitions>
            <ColumnDefinition Width="335" />
            <ColumnDefinition Width="*" />
        </Grid.ColumnDefinitions>

        <!-- BARRA INFO SISTEMA IN ALTO -->
        <Border Grid.Row="0" Grid.ColumnSpan="2" Background="#252526" BorderBrush="#3E3E42" BorderThickness="0,0,0,1" Padding="12,5">
            <DockPanel LastChildFill="True">
                <Button Name="BtnRefreshSysInfo" DockPanel.Dock="Right" Content="&#x1F504;" ToolTip="Aggiorna informazioni di sistema"
                        Padding="6,2" Margin="8,0,0,0" FontSize="11.5" Background="#2D2D30" VerticalAlignment="Center"/>
                <TextBlock Name="TxtSysInfo" Text="Caricamento informazioni di sistema..." Foreground="#CCCCCC"
                           FontSize="12" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/>
            </DockPanel>
        </Border>

        <!-- COLONNA SINISTRA: Catalogo Pacchetti, Filtri e Azioni -->
        <Grid Grid.Row="1" Grid.Column="0" Margin="10,8,6,6">
            <Grid.RowDefinitions>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="*"/>
                <RowDefinition Height="Auto"/>
            </Grid.RowDefinitions>

            <!-- Titolo + Motore -->
            <DockPanel Grid.Row="0" Margin="0,0,0,8">
                <TextBlock Text="&#x1F4E6; Pacchetti" FontSize="20" FontWeight="Bold" Foreground="White" VerticalAlignment="Center"/>
                <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
                    <TextBlock Text="Motore:" Foreground="#AAAAAA" FontSize="12" VerticalAlignment="Center" Margin="0,0,6,0"/>
                    <ComboBox Name="CmbBackend" Width="135" Height="26" FontSize="12" VerticalContentAlignment="Center">
                        <ComboBoxItem Content="Chocolatey" Tag="choco"/>
                        <ComboBoxItem Content="Winget" Tag="winget"/>
                    </ComboBox>
                </StackPanel>
            </DockPanel>

            <!-- Barra di ricerca -->
            <Grid Grid.Row="1" Margin="0,0,0,6">
                <TextBox Name="TxtSearch" Height="28" Padding="8,4" Background="#252526" Foreground="White"
                         CaretBrush="White" BorderBrush="#3E3E42" BorderThickness="1" FontSize="13" VerticalContentAlignment="Center"/>
                <TextBlock Name="TxtSearchPlaceholder" Text="&#x1F50D; Cerca pacchetto..." Foreground="#777777"
                           FontSize="12.5" Margin="10,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
            </Grid>

            <!-- Filtro categoria -->
            <ComboBox Name="CmbCategory" Grid.Row="2" Height="26" Margin="0,0,0,8" FontSize="12.5" VerticalContentAlignment="Center"/>

            <!-- Lista Pacchetti -->
            <Border Grid.Row="3" Background="#252526" CornerRadius="8" BorderBrush="#3E3E42" BorderThickness="1">
                <ScrollViewer VerticalScrollBarVisibility="Auto" Margin="4">
                    <StackPanel Name="PackageListPanel"/>
                </ScrollViewer>
            </Border>

            <!-- Controlli Installazione Rapida / Progresso -->
            <StackPanel Grid.Row="4" Margin="0,8,0,0">
                <!-- Installa pacchetto al volo con ricerca -->
                <Grid Margin="4,0,4,6">
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="Auto"/>
                    </Grid.ColumnDefinitions>
                    <Grid Grid.Column="0">
                        <TextBox Name="TxtQuickPkg" Height="28" Padding="8,4" Background="#252526" Foreground="White"
                                 CaretBrush="White" BorderBrush="#3E3E42" BorderThickness="1" FontSize="12.5" VerticalContentAlignment="Center"
                                 ToolTip="Scrivi il nome di un programma (es. vlc, anydesk, rustdesk) e premi Invio per cercarlo e installarlo al volo"/>
                        <TextBlock Name="TxtQuickPkgPlaceholder" Text="&#x2795; Installa al volo (es. vlc, anydesk)..." Foreground="#777777"
                                   FontSize="12" Margin="9,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
                    </Grid>
                    <Button Name="BtnQuickPkgSearch" Grid.Column="1" Content="&#x1F50D; Cerca" Background="#007ACC"
                            Height="28" Padding="10,2" Margin="5,0,0,0" FontSize="12" FontWeight="SemiBold"
                            ToolTip="Cerca il pacchetto su Chocolatey/Winget e scegli quale installare"/>
                </Grid>

                <ProgressBar Name="PkgProgressBar" Height="10" Margin="4,2" Background="#333333" Foreground="#00E676" Visibility="Collapsed"/>
                <TextBlock Name="StatusText" Text="Pronto." Foreground="#AAAAAA" FontSize="12" Margin="4,2,4,4" HorizontalAlignment="Center" TextWrapping="Wrap"/>

                <Button Name="BtnInstall" Content="&#x2B07; INSTALLA SELEZIONATI" Background="#2E7D32" FontWeight="Bold" FontSize="14" Height="38"/>
                <Grid>
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="*"/>
                    </Grid.ColumnDefinitions>
                    <Button Name="BtnUpgradeAll" Grid.Column="0" Content="&#x1F504; AGGIORNA TUTTI" Background="#1565C0" FontWeight="SemiBold" FontSize="12.5"/>
                    <Button Name="BtnUninstall" Grid.Column="1" Content="&#x1F5D1; DISINSTALLA" Background="#C62828" FontWeight="SemiBold" FontSize="12.5"/>
                </Grid>
                <Button Name="BtnCancelTask" Content="&#x23F9; ANNULLA OPERAZIONE" Background="#E65100" FontWeight="Bold" Visibility="Collapsed"/>
            </StackPanel>
        </Grid>

        <!-- COLONNA DESTRA: Strumenti + Console Log Integrata -->
        <Grid Grid.Row="1" Grid.Column="1" Margin="6,8,10,6">
            <Grid.RowDefinitions>
                <RowDefinition Height="*"/>
                <RowDefinition Height="6"/>
                <RowDefinition Height="145" MinHeight="95"/>
            </Grid.RowDefinitions>

            <!-- Strumenti e Utility -->
            <ScrollViewer Grid.Row="0" VerticalScrollBarVisibility="Auto">
                <StackPanel Margin="2,0,4,2">
                    <DockPanel Margin="4,0,4,6">
                        <Button Name="BtnNewPcSetup" DockPanel.Dock="Right" Content="&#x1F680; Setup Nuovo PC (1-Click)"
                                Background="#6A1B9A" Foreground="White" FontWeight="Bold" FontSize="12.5" Padding="12,6" Margin="8,0,0,0"
                                ToolTip="Esegue in sequenza: Preset Lite (+ Driver NVIDIA / AMD Ryzen automatici se rilevati) + OEM Info + Privacy &amp; No Ads + Sfondo Immagine (no Spotlight) + Taskbar Sx &amp; No Widget + Icona Questo PC/Cestino + Menu Classico W11 + Estensioni/File Nascosti + Max Prestazioni + Disattiva BitLocker (se attivo)"/>
                        <TextBlock Text="&#x1F6E0; Windows Tools V3.2 - Powered by Richy88_" FontSize="20" FontWeight="Bold" Foreground="#FFFF00" VerticalAlignment="Center"/>
                    </DockPanel>

                    <!-- Selezione Rapida -->
                    <GroupBox Header=" Selezione Rapida &amp; Stato ">
                        <WrapPanel Orientation="Horizontal">
                            <Button Name="BtnSelectAll" Content="Tutti (Win 10/11)" MinWidth="135"/>
                            <Button Name="BtnSelectLite" Content="Lite (Win 10/11)" MinWidth="135"/>
                            <Button Name="BtnDeselectAll" Content="Deseleziona Tutto" MinWidth="140"/>
                            <Button Name="BtnRefreshInstalled" Content="&#x2705; Verifica Installati" MinWidth="150" Background="#00695C" ToolTip="Scansiona i pacchetti gia presenti sul PC"/>
                        </WrapPanel>
                    </GroupBox>

                    <!-- Prestazioni & Pulizia -->
                    <GroupBox Header=" Prestazioni &amp; Pulizia ">
                        <WrapPanel>
                            <Button Name="BtnCleanDisk" Content="&#x1F9F9; Pulizia Avanzata" MinWidth="135" ToolTip="Configura ed esegue Pulizia Disco (cleanmgr) e svuota Temp"/>
                            <Button Name="BtnPowerPlan" Content="&#x26A1; Max Prestazioni" MinWidth="135" ToolTip="Attiva Prestazioni Elevate (con fallback Modern Standby)"/>
                            <Button Name="BtnDisableBgApps" Content="&#x1F6AB; No App Backgr." MinWidth="135" ToolTip="Disabilita le app UWP in background per l'utente corrente"/>
                            <Button Name="BtnDebloatApps" Content="&#x1F5D1; Debloat App UWP" MinWidth="140" ToolTip="Rimuove in sicurezza app bloatware/sponsorizzate UWP (senza toccare Store, Xbox, Foto, Calc, Edge)"/>
                            <Button Name="BtnPrivacyTweaks" Content="&#x1F6E1; Privacy &amp; No Ads" MinWidth="135" ToolTip="Riduce telemetria, disabilita pubblicita Start, suggerimenti Esplora File e ricerca Bing in Start"/>
                        </WrapPanel>
                    </GroupBox>

                    <!-- Diagnostica & Riparazione -->
                    <GroupBox Header=" Diagnostica &amp; Riparazione ">
                        <WrapPanel>
                            <Button Name="BtnSysScan" Content="&#x1F50D; Scan &amp; Repair" MinWidth="135" ToolTip="Esegue CHKDSK, DISM e SFC nella console integrata"/>
                            <Button Name="BtnBatteryReport" Content="&#x1F50B; Report Batteria" MinWidth="135" ToolTip="Genera il report stato batteria (powercfg /batteryreport) e lo apre nel browser"/>
                            <Button Name="BtnDiskHealth" Content="&#x1F4BE; Salute Dischi" MinWidth="130" ToolTip="Controlla stato salute e contatori SMART dei dischi fisici"/>
                            <Button Name="BtnTemperatures" Content="&#x1F321; Temperature" MinWidth="130" ToolTip="Monitor live di temperature (GPU NVIDIA, SSD/NVMe, zone termiche ACPI) e carico CPU/RAM"/>
                            <Button Name="BtnNetReset" Content="&#x1F310; Reset Rete" MinWidth="120" ToolTip="Esegue flush DNS, renew IP, reset Winsock e stack TCP/IP"/>
                            <Button Name="BtnExportPcReport" Content="&#x1F4C4; Esporta Scheda PC" MinWidth="150" ToolTip="Esporta una scheda tecnica HTML completa del PC sul Desktop e la apre nel browser"/>
                        </WrapPanel>
                    </GroupBox>

                    <!-- Interfaccia & Personalizzazione -->
                    <GroupBox Header=" Interfaccia &amp; Personalizzazione ">
                        <WrapPanel>
                            <Button Name="BtnMyPcIcon" Content="&#x1F5A5; Icona Questo PC" MinWidth="145" ToolTip="Mostra l'icona Questo PC sul desktop"/>
                            <Button Name="BtnTaskbarLeft" Content="&#x2B05; Win11 Toolbar Sx" MinWidth="145" ToolTip="Allinea la barra delle applicazioni a sinistra su Windows 11"/>
                            <Button Name="BtnClassicMenu" Content="&#x1F4CB; Menu Classico W11" MinWidth="150" ToolTip="Ripristina il menu contestuale classico (tasto destro) su Windows 11"/>
                            <Button Name="BtnShowHiddenExt" Content="&#x1F4C2; Estensioni &amp; Nascosti" MinWidth="160" ToolTip="Mostra estensioni file conosciute e file/cartelle nascosti in Esplora File"/>
                            <Button Name="BtnInfoReg" Content="&#x1F4DD; Info OEM Reg" MinWidth="135" ToolTip="Imposta le informazioni OEM Elettronet nel registro"/>
                        </WrapPanel>
                    </GroupBox>

                    <!-- Admin & Network -->
                    <GroupBox Header=" Admin &amp; Network ">
                        <WrapPanel>
                            <Button Name="BtnActivateWin" Content="&#x1F511; Attiva Windows" MinWidth="145" Background="#5D4037" ToolTip="Avvia script Massgrave"/>
                            <Button Name="BtnDnsPanel" Content="&#x1F310; DNS Panel" MinWidth="145" ToolTip="Apre il DNS Panel integrato moderno (Google, Cloudflare, Blocco 18+, Anti-Malware, AdGuard, DHCP)"/>
                            <Button Name="BtnNetplwiz" Content="&#x1F464; Netplwiz" MinWidth="120" ToolTip="Gestione account utente avanzata"/>
                            <Button Name="BtnDisableBitLocker" Content="&#x1F513; Disattiva BitLocker" MinWidth="155" ToolTip="Controlla i dischi fissi e avvia la decrittografia BitLocker se attivo"/>
                        </WrapPanel>
                    </GroupBox>

                    <!-- Console e Spegnimento -->
                    <GroupBox Header=" Power &amp; Console ">
                        <WrapPanel>
                            <Button Name="BtnOpenCmd" Content="&#x1F4BB; CMD" MinWidth="95"/>
                            <Button Name="BtnClearConsole" Content="&#x1F9FD; Pulisci Log" MinWidth="110"/>
                            <Button Name="BtnRestart" Content="&#x1F504; RIAVVIA" Background="#EF6C00" Foreground="Black" MinWidth="115" FontWeight="Bold"/>
                            <Button Name="BtnShutdown" Content="&#x1F534; SPEGNI" Background="#B71C1C" MinWidth="115" FontWeight="Bold"/>
                            <Button Name="BtnExit" Content="&#x274C; ESCI" MinWidth="95"/>
                        </WrapPanel>
                    </GroupBox>
                </StackPanel>
            </ScrollViewer>

            <!-- Divisore ridimensionabile tra Strumenti e Console -->
            <GridSplitter Grid.Row="1" Height="6" HorizontalAlignment="Stretch" VerticalAlignment="Center"
                          Background="Transparent" Cursor="SizeNS" ToolTip="Trascina per ridimensionare la console"/>

            <!-- Console Log Integrata -->
            <Border Grid.Row="2" Background="#141414" CornerRadius="8" BorderBrush="#3E3E42" BorderThickness="1" Padding="8,6">
                <Grid>
                    <Grid.RowDefinitions>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="*"/>
                    </Grid.RowDefinitions>
                    <DockPanel Grid.Row="0" Margin="0,0,0,4">
                        <TextBlock Text="&#x1F4DF; Console Output (Live)" Foreground="#4CC9F0" FontWeight="SemiBold" FontSize="13" VerticalAlignment="Center"/>
                        <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
                            <Button Name="BtnSaveLog" Content="&#x1F4BE; Salva Log" Padding="8,2" Margin="0,0,6,0" FontSize="11.5" Background="#2D2D30" ToolTip="Salva il contenuto della console in un file .txt sul Desktop"/>
                            <Button Name="BtnClearLog" Content="Pulisci" Padding="8,2" Margin="0" FontSize="11.5" Background="#2D2D30"/>
                        </StackPanel>
                    </DockPanel>
                    <TextBox Name="LogConsole" Grid.Row="1" IsReadOnly="True" AcceptsReturn="True" TextWrapping="Wrap"
                             FontFamily="Consolas" FontSize="12" Background="#0F0F0F" Foreground="#D4D4D4"
                             BorderThickness="0" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled"/>
                </Grid>
            </Border>
        </Grid>

        <!-- Footer -->
        <TextBlock Name="FooterLink" Grid.Row="2" Grid.ColumnSpan="2"
                   Text="Windows Tool V3.2 - Powered by Richy88_"
                   Foreground="#666666" Cursor="Hand"
                   HorizontalAlignment="Center" Margin="5,0,5,8" FontSize="12.5">
            <TextBlock.Style>
                <Style TargetType="TextBlock">
                    <Style.Triggers>
                        <Trigger Property="IsMouseOver" Value="True">
                            <Setter Property="Foreground" Value="#4CC9F0"/>
                            <Setter Property="TextDecorations" Value="Underline"/>
                        </Trigger>
                    </Style.Triggers>
                </Style>
            </TextBlock.Style>
        </TextBlock>
    </Grid>
</Window>
"@

# --- 5. Caricamento XAML ---
$reader = (New-Object System.Xml.XmlNodeReader $xaml)
try {
    $window = [Windows.Markup.XamlReader]::Load($reader)
}
catch {
    Write-Warning "Errore XAML: $_"
    Read-Host "Premi Invio per uscire"
    exit
}

# --- 6. Helper UI, Registro, Asset e Motore Asincrono ---
function Get-Ctrl ($name) {
    $ctrl = $window.FindName($name)
    if ($null -eq $ctrl) { Write-Host "ATTENZIONE: Controllo '$name' non trovato nello XAML." -ForegroundColor Red }
    return $ctrl
}

function Show-Msg {
    param(
        [string]$msg,
        [string]$title = "Info",
        [string]$icon = "Information",
        [string]$buttons = "OK"
    )
    return [System.Windows.MessageBox]::Show(
        $msg,
        $title,
        [System.Windows.MessageBoxButton]::$buttons,
        [System.Windows.MessageBoxImage]::$icon
    )
}

function Set-RegistryValue {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)]$Value,
        [ValidateSet("String", "ExpandString", "Binary", "DWord", "MultiString", "QWord")]
        [string]$Type = "DWord"
    )
    if (-not (Test-Path $Path)) {
        New-Item -Path $Path -Force | Out-Null
    }
    New-ItemProperty -Path $Path -Name $Name -Value $Value -PropertyType $Type -Force | Out-Null
}

function Restart-Explorer {
    Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 600
    if (-not (Get-Process -Name explorer -ErrorAction SilentlyContinue)) {
        Start-Process "explorer.exe"
    }
}

function Get-RepoAsset {
    param(
        [Parameter(Mandatory)][string]$FileName,
        [Parameter(Mandatory)][string]$Destination
    )
    $localFile = Join-Path $scriptDir $FileName
    $destDir = Split-Path -Path $Destination -Parent
    if ($destDir -and -not (Test-Path $destDir)) {
        New-Item -Path $destDir -ItemType Directory -Force | Out-Null
    }

    if (Test-Path $localFile) {
        if ($localFile -ne $Destination) {
            Copy-Item -Path $localFile -Destination $Destination -Force
        }
        return $Destination
    }

    $url = "$repoBaseUrl/$FileName?r=$(Get-Random)"
    Invoke-WebRequest -Uri $url -OutFile $Destination -UseBasicParsing -ErrorAction Stop
    return $Destination
}

# Stato condiviso thread-safe per esecuzione asincrona
$sync = [hashtable]::Synchronized(@{
    LogQueue        = [System.Collections.Concurrent.ConcurrentQueue[string]]::new()
    IsRunning       = $false
    CancelRequested = $false
    ProgressCurrent = 0
    ProgressMax     = 1
    IsIndeterminate = $false
    Status          = "Pronto."
    CurrentProcess  = $null
    ResultData      = $null
    Error           = $null
})

$script:activePs = $null
$script:activeHandle = $null
$script:activeRunspace = $null
$script:onTaskComplete = $null

$logConsole   = Get-Ctrl "LogConsole"
$pbar         = Get-Ctrl "PkgProgressBar"
$statusText   = Get-Ctrl "StatusText"
$btnCancel    = Get-Ctrl "BtnCancelTask"
$cmbBackend   = Get-Ctrl "CmbBackend"
$txtSearch    = Get-Ctrl "TxtSearch"
$txtSearchPh  = Get-Ctrl "TxtSearchPlaceholder"
$cmbCategory  = Get-Ctrl "CmbCategory"
$txtQuickPkg  = Get-Ctrl "TxtQuickPkg"
$txtQuickPh   = Get-Ctrl "TxtQuickPkgPlaceholder"

$taskButtons = @(
    (Get-Ctrl "BtnInstall"),
    (Get-Ctrl "BtnUpgradeAll"),
    (Get-Ctrl "BtnUninstall"),
    (Get-Ctrl "BtnRefreshInstalled"),
    (Get-Ctrl "BtnSysScan"),
    (Get-Ctrl "BtnNewPcSetup"),
    (Get-Ctrl "BtnDebloatApps"),
    (Get-Ctrl "BtnNetReset"),
    (Get-Ctrl "BtnQuickPkgSearch")
)

$script:activeGreenBrush   = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#2E7D32")
$script:defaultButtonBrush = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#333333")

function Set-BtnActiveState {
    param([string]$Name, [bool]$IsActive)
    $btn = Get-Ctrl $Name
    if ($null -ne $btn) {
        $btn.Background = if ($IsActive) { $script:activeGreenBrush } else { $script:defaultButtonBrush }
    }
}

function Update-TweakButtonStates {
    # 1. Power Plan Prestazioni Elevate
    $isHighPerf = $false
    try {
        $scheme = (& powercfg /getactivescheme 2>$null) -join " "
        if ($scheme -match '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c|Prestazioni elevate|High performance|Prestazioni eccellenti|Ultimate Performance') {
            $isHighPerf = $true
        }
    } catch {}
    Set-BtnActiveState "BtnPowerPlan" $isHighPerf

    # 2. No App in Background
    $isNoBg = $false
    try {
        $v = (Get-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications" -Name "GlobalUserDisabled" -ErrorAction SilentlyContinue).GlobalUserDisabled
        $isNoBg = ($v -eq 1)
    } catch {}
    Set-BtnActiveState "BtnDisableBgApps" $isNoBg

    # 3. Privacy & No Ads
    $isPrivacy = $false
    try {
        $bing = (Get-ItemProperty -Path "HKCU:\Software\Policies\Microsoft\Windows\Explorer" -Name "DisableSearchBoxSuggestions" -ErrorAction SilentlyContinue).DisableSearchBoxSuggestions
        $ads  = (Get-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo" -Name "Enabled" -ErrorAction SilentlyContinue).Enabled
        $isPrivacy = ($bing -eq 1 -and $ads -eq 0)
    } catch {}
    Set-BtnActiveState "BtnPrivacyTweaks" $isPrivacy

    # 4. Icona Questo PC
    $isMyPc = $false
    try {
        $v = (Get-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel" -Name "{20D04FE0-3AEA-1069-A2D8-08002B30309D}" -ErrorAction SilentlyContinue).'{20D04FE0-3AEA-1069-A2D8-08002B30309D}'
        $isMyPc = ($null -ne $v -and $v -eq 0)
    } catch {}
    Set-BtnActiveState "BtnMyPcIcon" $isMyPc

    # 5. Win11 Toolbar Sx
    $isTaskbarLeft = $false
    try {
        $v = (Get-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name "TaskbarAl" -ErrorAction SilentlyContinue).TaskbarAl
        $isTaskbarLeft = ($null -ne $v -and $v -eq 0)
    } catch {}
    Set-BtnActiveState "BtnTaskbarLeft" $isTaskbarLeft

    # 6. Menu Classico W11 (entrambe le chiavi 24H2/25H2/26H2)
    $isClassicMenu = $false
    try {
        $k1 = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32")
        $k2 = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("Software\Classes\CLSID\{51668040-5e31-4023-bbe3-149163bd80f1}\InprocServer32")
        if ($null -ne $k1 -and $null -ne $k2) {
            $v1 = $k1.GetValue("", $null)
            $v2 = $k2.GetValue("", $null)
            $isClassicMenu = ($null -ne $v1 -and $v1 -eq "" -and $null -ne $v2 -and $v2 -eq "")
        }
        if ($k1) { $k1.Close() }
        if ($k2) { $k2.Close() }
    } catch {}
    Set-BtnActiveState "BtnClassicMenu" $isClassicMenu

    # 7. Estensioni & File Nascosti
    $isHiddenExt = $false
    try {
        $adv = Get-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -ErrorAction SilentlyContinue
        $isHiddenExt = ($null -ne $adv -and $adv.HideFileExt -eq 0 -and $adv.Hidden -eq 1)
    } catch {}
    Set-BtnActiveState "BtnShowHiddenExt" $isHiddenExt

    # 8. Info OEM Elettronet
    $isOem = $false
    try {
        $mfg = (Get-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\OEMInformation" -Name "Manufacturer" -ErrorAction SilentlyContinue).Manufacturer
        $isOem = ($mfg -match 'ELETTRONET')
    } catch {}
    Set-BtnActiveState "BtnInfoReg" $isOem

    # 9. BitLocker Disattivato (verde se nessun disco fisso e cifrato/protetto)
    $isBitLockerOff = $false
    try {
        if (Get-Command Get-BitLockerVolume -ErrorAction SilentlyContinue) {
            $vols = @(Get-BitLockerVolume -ErrorAction Stop)
            if ($vols.Count -gt 0) {
                $anyActive = @($vols | Where-Object { $_.ProtectionStatus -ne "Off" -or $_.VolumeStatus -in @("FullyEncrypted", "EncryptionInProgress") }).Count -gt 0
                $isBitLockerOff = (-not $anyActive)
            }
        }
    } catch {}
    Set-BtnActiveState "BtnDisableBitLocker" $isBitLockerOff
}

$txtSysInfo = Get-Ctrl "TxtSysInfo"

function Update-SystemInfo {
    try {
        $hostname = $env:COMPUTERNAME

        $osText = "Windows"
        try {
            $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
            $caption = ($os.Caption -replace '^Microsoft\s+', '').Trim()
            $dispVer = (Get-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion" -Name "DisplayVersion" -ErrorAction SilentlyContinue).DisplayVersion
            $osText = if ($dispVer) { "$caption ($dispVer)" } else { $caption }
        }
        catch {}

        $cpuText = "CPU N/D"
        try {
            $cpu = (Get-CimInstance -ClassName Win32_Processor -ErrorAction Stop | Select-Object -First 1).Name
            $cpuText = ($cpu -replace '\(R\)|\(TM\)|\s+CPU\s+@.*|\s+Processor', '' -replace '\s+', ' ').Trim()
        }
        catch {}

        $ramText = "RAM N/D"
        try {
            $cs = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop
            $ramGb = [math]::Round($cs.TotalPhysicalMemory / 1GB, 0)
            $ramText = "$ramGb GB RAM"
        }
        catch {}

        $diskText = "C: N/D"
        try {
            $drive = [System.IO.DriveInfo]::new("C")
            if ($drive.IsReady) {
                $freeGb  = [math]::Round($drive.AvailableFreeSpace / 1GB, 1)
                $totalGb = [math]::Round($drive.TotalSize / 1GB, 0)
                $diskText = "C: $freeGb/$totalGb GB liberi"
            }
        }
        catch {}

        $ipText = "Offline"
        try {
            $ip = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction Stop |
                  Where-Object { $_.IPAddress -notlike "127.*" -and $_.IPAddress -notlike "169.254.*" -and $_.InterfaceAlias -notmatch "Loopback|vEthernet" } |
                  Select-Object -First 1 -ExpandProperty IPAddress
            if (-not $ip) {
                $ip = [System.Net.Dns]::GetHostAddresses($hostname) |
                      Where-Object { $_.AddressFamily -eq 'InterNetwork' -and $_.IPAddressToString -notlike '127.*' } |
                      Select-Object -First 1 -ExpandProperty IPAddressToString
            }
            if ($ip) { $ipText = $ip }
        }
        catch {}

        $txtSysInfo.Text = "PC: $hostname   |   OS: $osText   |   CPU: $cpuText   |   $ramText   |   $diskText   |   IP: $ipText"
        $txtSysInfo.ToolTip = "Hostname: $hostname`nOS: $osText`nCPU: $cpuText`nMemoria: $ramText`nDisco: $diskText`nIP Locale: $ipText"
    }
    catch {
        $txtSysInfo.Text = "PC: $env:COMPUTERNAME | Informazioni di sistema non disponibili"
    }
}

function Write-Log {
    param([string]$Text)
    $ts = (Get-Date).ToString("HH:mm:ss")
    $sync.LogQueue.Enqueue("[$ts] $Text")
}

function Set-TaskUiState {
    param([bool]$Running)
    foreach ($btn in $taskButtons) {
        if ($null -ne $btn) { $btn.IsEnabled = (-not $Running) }
    }
    $cmbBackend.IsEnabled = (-not $Running)
    $btnCancel.Visibility = if ($Running) { "Visible" } else { "Collapsed" }
    $pbar.Visibility = if ($Running) { "Visible" } else { "Collapsed" }
}

function Get-SelectedBackend {
    if ($null -ne $cmbBackend.SelectedItem -and $cmbBackend.SelectedItem.Tag) {
        return [string]$cmbBackend.SelectedItem.Tag
    }
    return "choco"
}

function Start-AsyncTask {
    param(
        [Parameter(Mandatory)][scriptblock]$ScriptBlock,
        [hashtable]$Parameters = @{},
        [scriptblock]$OnComplete = $null,
        [string]$InitialStatus = "Operazione in corso...",
        [bool]$Indeterminate = $false
    )

    if ($sync.IsRunning) {
        Show-Msg "C'e gia un'operazione in corso. Attendi o clicca Annulla." "Operazione attiva" "Warning"
        return
    }

    $sync.IsRunning       = $true
    $sync.CancelRequested = $false
    $sync.ProgressCurrent = 0
    $sync.ProgressMax     = 1
    $sync.IsIndeterminate = $Indeterminate
    $sync.Status          = $InitialStatus
    $sync.CurrentProcess  = $null
    $sync.ResultData      = $null
    $sync.Error           = $null

    $script:onTaskComplete = $OnComplete
    Set-TaskUiState -Running $true

    $rs = [runspacefactory]::CreateRunspace()
    $rs.ApartmentState = "MTA"
    $rs.Open()

    $ps = [powershell]::Create()
    $ps.Runspace = $rs
    [void]$ps.AddScript($runspaceHelpers)
    [void]$ps.AddStatement()
    [void]$ps.AddScript($ScriptBlock)
    [void]$ps.AddParameter("Sync", $sync)
    foreach ($kv in $Parameters.GetEnumerator()) {
        [void]$ps.AddParameter($kv.Key, $kv.Value)
    }

    $script:activeRunspace = $rs
    $script:activePs       = $ps
    $script:activeHandle   = $ps.BeginInvoke()
}

# DispatcherTimer per drenare la coda log e aggiornare la UI senza blocchi
$uiTimer = New-Object System.Windows.Threading.DispatcherTimer
$uiTimer.Interval = [TimeSpan]::FromMilliseconds(100)
$uiTimer.Add_Tick({
    $batch = New-Object System.Text.StringBuilder
    $line = $null
    $count = 0
    while ($count -lt 120 -and $sync.LogQueue.TryDequeue([ref]$line)) {
        [void]$batch.AppendLine($line)
        $count++
    }
    if ($batch.Length -gt 0) {
        $logConsole.AppendText($batch.ToString())
        $logConsole.ScrollToEnd()
    }

    if ($statusText.Text -ne $sync.Status) {
        $statusText.Text = $sync.Status
    }

    if ($sync.IsRunning) {
        $pbar.IsIndeterminate = [bool]$sync.IsIndeterminate
        if (-not $sync.IsIndeterminate) {
            $pbar.Maximum = [math]::Max(1, [int]$sync.ProgressMax)
            $pbar.Value   = [math]::Min([int]$sync.ProgressCurrent, $pbar.Maximum)
        }
    }

    if ($null -ne $script:activeHandle -and $script:activeHandle.IsCompleted) {
        try {
            $script:activePs.EndInvoke($script:activeHandle) | Out-Null
            if ($script:activePs.Streams.Error.Count -gt 0) {
                foreach ($errRec in $script:activePs.Streams.Error) {
                    Write-Log "[ERR] $($errRec.Exception.Message)"
                }
            }
        }
        catch {
            $sync.Error = $_.Exception.Message
            Write-Log "ERRORE: $($sync.Error)"
        }
        finally {
            $script:activePs.Dispose()
            $script:activeRunspace.Close()
            $script:activeRunspace.Dispose()
            $script:activePs       = $null
            $script:activeHandle   = $null
            $script:activeRunspace = $null
            $sync.IsRunning        = $false
            $sync.CurrentProcess   = $null
        }

        Set-TaskUiState -Running $false

        $cb = $script:onTaskComplete
        $script:onTaskComplete = $null
        if ($null -ne $cb) {
            & $cb $sync
        }
    }
})
$uiTimer.Start()

# Helper script condiviso per i Runspace (esecuzione processi con streaming live)
$runspaceHelpers = @'
function Write-AsyncLog ($Sync, [string]$Msg) {
    $ts = (Get-Date).ToString("HH:mm:ss")
    $Sync.LogQueue.Enqueue("[$ts] $Msg")
}

function Invoke-StreamedProcess {
    param(
        [Parameter(Mandatory)]$Sync,
        [Parameter(Mandatory)][string]$FileName,
        [Parameter(Mandatory)][string]$Arguments,
        [switch]$CollectOutput
    )
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $FileName
    $psi.Arguments = $Arguments
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8

    $proc = New-Object System.Diagnostics.Process
    $proc.StartInfo = $psi
    [void]$proc.Start()
    $Sync.CurrentProcess = $proc

    $errTask = $proc.StandardError.ReadToEndAsync()
    $collected = New-Object System.Collections.Generic.List[string]

    while ($null -ne ($outLine = $proc.StandardOutput.ReadLine())) {
        if ($Sync.CancelRequested) {
            try { if (-not $proc.HasExited) { $proc.Kill() } } catch {}
            break
        }
        $trimmed = $outLine.Trim()
        # Filtra righe vuote o frame spinner di winget
        if ($trimmed -and $trimmed -notin @("-", "\", "|", "/")) {
            if ($CollectOutput) {
                $collected.Add($outLine)
            }
            else {
                $Sync.LogQueue.Enqueue($outLine)
            }
        }
    }

    $proc.WaitForExit()
    $Sync.CurrentProcess = $null

    $errText = ""
    try { $errText = $errTask.Result } catch {}
    if (-not [string]::IsNullOrWhiteSpace($errText) -and -not $CollectOutput) {
        foreach ($eLine in ($errText -split "`r?`n")) {
            if (-not [string]::IsNullOrWhiteSpace($eLine)) {
                $Sync.LogQueue.Enqueue("[ERR] $eLine")
            }
        }
    }

    return [PSCustomObject]@{
        ExitCode = $proc.ExitCode
        Output   = $collected
        Error    = $errText
    }
}

function Ensure-ChocoAsync ($Sync) {
    if (Get-Command choco.exe -ErrorAction SilentlyContinue) { return $true }
    Write-AsyncLog $Sync "Chocolatey non trovato. Installazione automatica in corso..."
    try {
        [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
        Set-ExecutionPolicy Bypass -Scope Process -Force
        Invoke-Expression ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1')) | Out-Null
        $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")
        if (Get-Command choco.exe -ErrorAction SilentlyContinue) {
            Write-AsyncLog $Sync "Chocolatey installato correttamente."
            return $true
        }
    }
    catch {
        Write-AsyncLog $Sync "Errore installazione Chocolatey: $_"
    }
    return $false
}

function Invoke-VendorFallbackInstall {
    param(
        [Parameter(Mandatory)]$Sync,
        [Parameter(Mandatory)]$Pkg,
        [string]$PriorError = ""
    )
    [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
    $headers = @{ "User-Agent" = "Mozilla/5.0 (Windows NT 10.0; Win64; x64)" }
    $dlDir   = Join-Path $env:TEMP "RiccardoTool_Downloads"
    if (-not (Test-Path $dlDir)) { New-Item -Path $dlDir -ItemType Directory -Force | Out-Null }

    $dlUrl       = $null
    $fileName    = $null
    $installArgs = if ($Pkg.fallbackArgs) { [string]$Pkg.fallbackArgs } else { "" }

    if ($Pkg.directUrl -and -not [string]::IsNullOrWhiteSpace([string]$Pkg.directUrl)) {
        $dlUrl = [string]$Pkg.directUrl
    }
    elseif ($Pkg.fallbackUrl -and -not [string]::IsNullOrWhiteSpace([string]$Pkg.fallbackUrl)) {
        $dlUrl = [string]$Pkg.fallbackUrl
        if ($Pkg.fallbackFile) { $fileName = [string]$Pkg.fallbackFile }
    }
    elseif ($Pkg.fallbackGithub -and -not [string]::IsNullOrWhiteSpace([string]$Pkg.fallbackGithub)) {
        try {
            Write-AsyncLog $Sync "[PRODUTTORE] Ricerca ultima release GitHub ($($Pkg.fallbackGithub))..."
            $rel = Invoke-RestMethod -Uri "https://api.github.com/repos/$($Pkg.fallbackGithub)/releases/latest" -Headers $headers -TimeoutSec 15 -ErrorAction Stop
            $pat = if ($Pkg.fallbackPattern) { [string]$Pkg.fallbackPattern } else { "*.exe" }
            $asset = $rel.assets | Where-Object { $_.name -like $pat } | Select-Object -First 1
            if ($asset) {
                $dlUrl    = [string]$asset.browser_download_url
                $fileName = [string]$asset.name
            }
        }
        catch {
            Write-AsyncLog $Sync "[PRODUTTORE] Errore API GitHub per $($Pkg.name): $_"
        }
    }

    if ($dlUrl) {
        try {
            if ([string]::IsNullOrWhiteSpace($fileName)) {
                $fileName = [System.IO.Path]::GetFileName(([System.Uri]$dlUrl).AbsolutePath)
            }
            if ([string]::IsNullOrWhiteSpace($fileName) -or $fileName -notmatch '\.(exe|msi|zip)$') {
                $fileName = "$($Pkg.id)_setup.exe"
            }
            $destPath = Join-Path $dlDir $fileName

            Write-AsyncLog $Sync "[PRODUTTORE] Download $($Pkg.name) in %TEMP% da: $dlUrl"
            $Sync.Status = "Download produttore: $($Pkg.name)..."
            Invoke-WebRequest -Uri $dlUrl -OutFile $destPath -Headers $headers -UseBasicParsing -ErrorAction Stop

            if ($Sync.CancelRequested) { return $null }

            $installerPath = $destPath
            if ($destPath -like "*.zip") {
                $extDir = Join-Path $dlDir "$($Pkg.id)_ext"
                if (Test-Path $extDir) { Remove-Item -Path $extDir -Recurse -Force -ErrorAction SilentlyContinue }
                Write-AsyncLog $Sync "[PRODUTTORE] Estrazione archivio $fileName..."
                Expand-Archive -Path $destPath -DestinationPath $extDir -Force
                $foundExe = Get-ChildItem -Path $extDir -Include "*.exe", "*.msi" -Recurse | Select-Object -First 1
                if (-not $foundExe) { throw "Nessun installer (.exe/.msi) trovato nello ZIP estratto." }
                $installerPath = $foundExe.FullName
            }

            Write-AsyncLog $Sync "[PRODUTTORE] Avvio installazione: $([System.IO.Path]::GetFileName($installerPath)) $installArgs"
            $Sync.Status = "Installazione produttore: $($Pkg.name)..."

            if ($installerPath -like "*.msi") {
                $msiArgs = if (-not [string]::IsNullOrWhiteSpace($installArgs)) { "/i `"$installerPath`" $installArgs" } else { "/i `"$installerPath`" /qn /norestart" }
                $proc = Start-Process -FilePath "msiexec.exe" -ArgumentList $msiArgs -PassThru
            }
            elseif (-not [string]::IsNullOrWhiteSpace($installArgs)) {
                $proc = Start-Process -FilePath $installerPath -ArgumentList $installArgs -PassThru
            }
            else {
                $proc = Start-Process -FilePath $installerPath -PassThru
            }

            $Sync.CurrentProcess = $proc
            $proc.WaitForExit()
            $Sync.CurrentProcess = $null

            if ($proc.ExitCode -in @(0, 3010)) {
                Write-AsyncLog $Sync "[PRODUTTORE] '$($Pkg.name)' installato con successo dal sito ufficiale (exit $($proc.ExitCode))!"
                return $null
            }
            return "$($Pkg.name) (installer produttore exit $($proc.ExitCode))"
        }
        catch {
            Write-AsyncLog $Sync "[PRODUTTORE] Errore download/installazione $($Pkg.name): $_"
            if ($PriorError) { return "$PriorError + produttore fallito" }
            return "$($Pkg.name) (download produttore fallito: $($_.Exception.Message))"
        }
    }

    if ($Pkg.fallbackPage -and -not [string]::IsNullOrWhiteSpace([string]$Pkg.fallbackPage)) {
        Write-AsyncLog $Sync "[PRODUTTORE] Choco/Winget falliti: apertura pagina ufficiale per '$($Pkg.name)' -> $($Pkg.fallbackPage)"
        try {
            Start-Process "cmd.exe" -ArgumentList "/c start `"`" `"$($Pkg.fallbackPage)`"" -WindowStyle Hidden
        } catch {}
        return "$($Pkg.name) (aperta pagina ufficiale per download manuale)"
    }

    Write-AsyncLog $Sync "[PRODUTTORE] Nessun URL diretto/pagina produttore configurato per '$($Pkg.name)'."
    return $PriorError
}

function Test-PackageAlreadyInstalled {
    param([Parameter(Mandatory)]$Pkg)
    $patterns = New-Object System.Collections.Generic.List[string]
    if ($Pkg.name) { [void]$patterns.Add([regex]::Escape([string]$Pkg.name)) }

    switch ($Pkg.id) {
        "adobereader"               { [void]$patterns.Add('Adobe\s+(Acrobat|Reader)') }
        "libreoffice-fresh"         { [void]$patterns.Add('LibreOffice') }
        "k-litecodecpackfull"       { [void]$patterns.Add('K-Lite\s+Codec\s+Pack') }
        "open-shell"                { [void]$patterns.Add('Open-Shell') }
        "paint.net"                 { [void]$patterns.Add('paint\.net') }
        "7zip.install"              { [void]$patterns.Add('7-Zip') }
        "thunderbird"               { [void]$patterns.Add('Thunderbird') }
        "googlechrome"              { [void]$patterns.Add('Google\s+Chrome') }
        "cdburnerxp"                { [void]$patterns.Add('CDBurnerXP') }
        "quickheal-av"              { [void]$patterns.Add('Quick\s*Heal') }
        "kis"                       { [void]$patterns.Add('Kaspersky\s+Internet\s+Security') }
        "kav"                       { [void]$patterns.Add('Kaspersky\s+Anti-Virus') }
        "geforce-game-ready-driver" { [void]$patterns.Add('NVIDIA\s+Graphics\s+Driver') }
        "amd-ryzen-chipset"         { [void]$patterns.Add('AMD\s+Chipset\s+Software') }
    }

    if ($patterns.Count -eq 0) { return $false }
    $combinedRegex = '(?i)(' + ($patterns -join '|') + ')'

    foreach ($uPath in @(
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )) {
        try {
            $hit = Get-ItemProperty -Path $uPath -Name "DisplayName" -ErrorAction SilentlyContinue |
                   Where-Object { $_.DisplayName -and ($_.DisplayName -match $combinedRegex) } |
                   Select-Object -First 1
            if ($hit) { return $true }
        } catch {}
    }
    return $false
}

function Install-PackageWithFallback {
    param(
        [Parameter(Mandatory)]$Sync,
        [Parameter(Mandatory)]$Pkg,
        [Parameter(Mandatory)][string]$Backend
    )
    # Controllo preventivo: se il programma e gia installato sul PC, salta tutto (evita riscaricamenti)
    if (Test-PackageAlreadyInstalled -Pkg $Pkg) {
        Write-AsyncLog $Sync "[SKIP] '$($Pkg.name)' risulta gia installato su questo PC: salto installazione."
        return $null
    }

    # 0. Installer diretto esclusivo (es. Quick Heal Antivirus)
    if ($Pkg.directUrl -and -not [string]::IsNullOrWhiteSpace([string]$Pkg.directUrl)) {
        return (Invoke-VendorFallbackInstall -Sync $Sync -Pkg $Pkg)
    }

    $hasWingetId   = -not [string]::IsNullOrWhiteSpace($Pkg.winget)
    $hasChocoId    = -not [string]::IsNullOrWhiteSpace($Pkg.choco)
    $wingetAvail   = [bool](Get-Command winget.exe -ErrorAction SilentlyContinue)
    $wingetOkCodes = @(0, -1978335189, -1978335135, -1978335212)
    $errSummary    = $null

    if ($Backend -eq "winget") {
        if ($hasWingetId -and $wingetAvail) {
            $resW = Invoke-StreamedProcess -Sync $Sync -FileName "winget.exe" -Arguments "install --id $($Pkg.winget) -e --accept-package-agreements --accept-source-agreements --disable-interactivity"
            if ($resW.ExitCode -in $wingetOkCodes) { return $null }
            if ($Sync.CancelRequested) { return $null }
            $errSummary = "$($Pkg.name) (winget exit $($resW.ExitCode))"

            if ($hasChocoId) {
                Write-AsyncLog $Sync "[FALLBACK] Winget fallito su '$($Pkg.name)' (exit $($resW.ExitCode)). Tentativo con Chocolatey ($($Pkg.choco))..."
                if (Ensure-ChocoAsync $Sync) {
                    $resC = Invoke-StreamedProcess -Sync $Sync -FileName "choco.exe" -Arguments "install $($Pkg.choco) -y"
                    if ($resC.ExitCode -eq 0) {
                        Write-AsyncLog $Sync "[FALLBACK] '$($Pkg.name)' installato con successo tramite Chocolatey!"
                        return $null
                    }
                    $errSummary = "$($Pkg.name) (winget exit $($resW.ExitCode), choco exit $($resC.ExitCode))"
                }
            }
        }
        else {
            if (-not $hasWingetId) {
                Write-AsyncLog $Sync "$($Pkg.name) non ha ID Winget: uso Chocolatey ($($Pkg.choco))..."
            }
            if ($hasChocoId -and (Ensure-ChocoAsync $Sync)) {
                $resC = Invoke-StreamedProcess -Sync $Sync -FileName "choco.exe" -Arguments "install $($Pkg.choco) -y"
                if ($resC.ExitCode -eq 0) { return $null }
                $errSummary = "$($Pkg.name) (choco exit $($resC.ExitCode))"
            }
            else {
                $errSummary = "$($Pkg.name) (motore non disponibile)"
            }
        }
    }
    else {
        # Motore principale: Chocolatey -> Fallback 1: Winget -> Fallback 2: Sito Produttore in %TEMP%
        $chocoExit = $null
        if ($hasChocoId -and (Ensure-ChocoAsync $Sync)) {
            $resC = Invoke-StreamedProcess -Sync $Sync -FileName "choco.exe" -Arguments "install $($Pkg.choco) -y"
            if ($resC.ExitCode -eq 0) { return $null }
            if ($Sync.CancelRequested) { return $null }
            $chocoExit = $resC.ExitCode
        }

        $reason = if ($null -ne $chocoExit) { "exit $chocoExit" } else { "non disponibile" }
        $errSummary = "$($Pkg.name) (choco $reason)"

        if ($hasWingetId -and $wingetAvail) {
            Write-AsyncLog $Sync "[FALLBACK] Chocolatey fallito su '$($Pkg.name)' ($reason). Tentativo automatico con Winget ($($Pkg.winget))..."
            $resW = Invoke-StreamedProcess -Sync $Sync -FileName "winget.exe" -Arguments "install --id $($Pkg.winget) -e --accept-package-agreements --accept-source-agreements --disable-interactivity"
            if ($resW.ExitCode -in $wingetOkCodes) {
                Write-AsyncLog $Sync "[FALLBACK] '$($Pkg.name)' installato con successo tramite Winget!"
                return $null
            }
            $errSummary = "$($Pkg.name) (choco $reason, winget exit $($resW.ExitCode))"
        }
    }

    if ($Sync.CancelRequested) { return $null }

    # Tier 3: Fallback diretto dal sito del produttore in %TEMP%
    Write-AsyncLog $Sync "[FALLBACK] Choco e Winget falliti su '$($Pkg.name)'. Tentativo download dal sito del produttore..."
    return (Invoke-VendorFallbackInstall -Sync $Sync -Pkg $Pkg -PriorError $errSummary)
}

function Set-DesktopIconsPosition {
    # Disabilita Disponi icone automaticamente (FFlags bit 0x1) se attivo, cosi le posizioni restano salvate
    try {
        $bagPath = "HKCU:\Software\Microsoft\Windows\Shell\Bags\1\Desktop"
        if (Test-Path $bagPath) {
            $cur = (Get-ItemProperty -Path $bagPath -Name "FFlags" -ErrorAction SilentlyContinue).FFlags
            if ($null -ne $cur -and (($cur -band 1) -ne 0)) {
                Set-ItemProperty -Path $bagPath -Name "FFlags" -Value ($cur -band (-bnot 1)) -Force
            }
        }
    } catch {}

    if (-not ("DesktopIconLayout.IconMover" -as [type])) {
        $iconCode = @"
using System;
using System.Runtime.InteropServices;
using System.Text;

namespace DesktopIconLayout {
    [StructLayout(LayoutKind.Sequential)]
    public struct LVITEMW {
        public uint mask;
        public int iItem;
        public int iSubItem;
        public uint state;
        public uint stateMask;
        public IntPtr pszText;
        public int cchTextMax;
        public int iImage;
        public IntPtr lParam;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct POINT { public int X; public int Y; }

    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }

    public static class IconMover {
        const uint PROCESS_VM_OPERATION = 0x0008;
        const uint PROCESS_VM_READ = 0x0010;
        const uint PROCESS_VM_WRITE = 0x0020;
        const uint MEM_COMMIT = 0x1000;
        const uint MEM_RESERVE = 0x2000;
        const uint MEM_RELEASE = 0x8000;
        const uint PAGE_READWRITE = 0x04;
        const int LVM_GETITEMCOUNT = 0x1004;
        const int LVM_SETITEMPOSITION32 = 0x1031;
        const int LVM_GETITEMTEXTW = 0x1073;
        const uint SPI_GETWORKAREA = 0x0030;

        delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

        [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr FindWindow(string cls, string title);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr FindWindowEx(IntPtr parent, IntPtr childAfter, string cls, string title);
        [DllImport("user32.dll")] static extern bool EnumWindows(EnumWindowsProc cb, IntPtr lParam);
        [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
        [DllImport("user32.dll")] static extern IntPtr SendMessage(IntPtr hWnd, int msg, IntPtr wParam, IntPtr lParam);
        [DllImport("user32.dll")] static extern bool SystemParametersInfo(uint uiAction, uint uiParam, out RECT pvParam, uint fWinIni);
        [DllImport("kernel32.dll")] static extern IntPtr OpenProcess(uint access, bool inherit, uint pid);
        [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
        [DllImport("kernel32.dll")] static extern IntPtr VirtualAllocEx(IntPtr hProc, IntPtr addr, uint size, uint allocType, uint protect);
        [DllImport("kernel32.dll")] static extern bool VirtualFreeEx(IntPtr hProc, IntPtr addr, uint size, uint freeType);
        [DllImport("kernel32.dll")] static extern bool WriteProcessMemory(IntPtr hProc, IntPtr baseAddr, byte[] buf, uint size, out IntPtr written);
        [DllImport("kernel32.dll")] static extern bool ReadProcessMemory(IntPtr hProc, IntPtr baseAddr, byte[] buf, uint size, out IntPtr read);

        private static IntPtr GetDesktopListView() {
            IntPtr progman = FindWindow("Progman", null);
            IntPtr defView = FindWindowEx(progman, IntPtr.Zero, "SHELLDLL_DefView", null);
            if (defView == IntPtr.Zero) {
                EnumWindows((hWnd, lParam) => {
                    IntPtr p = FindWindowEx(hWnd, IntPtr.Zero, "SHELLDLL_DefView", null);
                    if (p != IntPtr.Zero) { defView = p; return false; }
                    return true;
                }, IntPtr.Zero);
            }
            if (defView == IntPtr.Zero) return IntPtr.Zero;
            return FindWindowEx(defView, IntPtr.Zero, "SysListView32", "FolderView");
        }

        public static string PositionIcons() {
            IntPtr lv = GetDesktopListView();
            if (lv == IntPtr.Zero) return "Desktop ListView non trovato";

            uint pid;
            GetWindowThreadProcessId(lv, out pid);
            IntPtr hProc = OpenProcess(PROCESS_VM_OPERATION | PROCESS_VM_READ | PROCESS_VM_WRITE, false, pid);
            if (hProc == IntPtr.Zero) return "Impossibile aprire Explorer";

            RECT wa;
            SystemParametersInfo(SPI_GETWORKAREA, 0, out wa, 0);
            int topLeftX  = wa.Left + 15;
            int topLeftY  = wa.Top + 15;
            int botRightX = Math.Max(wa.Left + 20, wa.Right - 95);
            int botRightY = Math.Max(wa.Top + 20, wa.Bottom - 105);

            int count = (int)SendMessage(lv, LVM_GETITEMCOUNT, IntPtr.Zero, IntPtr.Zero);
            int lvSize = Marshal.SizeOf(typeof(LVITEMW));
            int textBytes = 520;
            int ptSize = Marshal.SizeOf(typeof(POINT));

            IntPtr mem = VirtualAllocEx(hProc, IntPtr.Zero, (uint)(lvSize + textBytes + ptSize), MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
            if (mem == IntPtr.Zero) { CloseHandle(hProc); return "Allocazione memoria fallita"; }

            bool movedPc = false;
            bool movedBin = false;
            try {
                IntPtr textPtr = IntPtr.Add(mem, lvSize);
                IntPtr ptPtr   = IntPtr.Add(mem, lvSize + textBytes);
                IntPtr rw;

                for (int i = 0; i < count; i++) {
                    LVITEMW lvi = new LVITEMW();
                    lvi.mask = 0x0001;
                    lvi.iItem = i;
                    lvi.iSubItem = 0;
                    lvi.pszText = textPtr;
                    lvi.cchTextMax = 260;

                    byte[] lviBuf = new byte[lvSize];
                    IntPtr tmp = Marshal.AllocHGlobal(lvSize);
                    Marshal.StructureToPtr(lvi, tmp, false);
                    Marshal.Copy(tmp, lviBuf, 0, lvSize);
                    Marshal.FreeHGlobal(tmp);

                    WriteProcessMemory(hProc, mem, lviBuf, (uint)lvSize, out rw);
                    SendMessage(lv, LVM_GETITEMTEXTW, (IntPtr)i, mem);

                    byte[] strBuf = new byte[textBytes];
                    ReadProcessMemory(hProc, textPtr, strBuf, (uint)textBytes, out rw);
                    string name = Encoding.Unicode.GetString(strBuf).Split('\0')[0].Trim();
                    string low = name.ToLowerInvariant();

                    if (low == "questo pc" || low == "this pc" || low == "computer") {
                        SetItemPos(lv, hProc, ptPtr, i, topLeftX, topLeftY);
                        movedPc = true;
                    }
                    else if (low == "cestino" || low == "recycle bin") {
                        SetItemPos(lv, hProc, ptPtr, i, botRightX, botRightY);
                        movedBin = true;
                    }
                }
            }
            finally {
                VirtualFreeEx(hProc, mem, 0, MEM_RELEASE);
                CloseHandle(hProc);
            }
            return string.Format("QuestoPC={0}, Cestino={1} (icone={2})", movedPc, movedBin, count);
        }

        private static void SetItemPos(IntPtr lv, IntPtr hProc, IntPtr ptPtr, int index, int x, int y) {
            POINT pt = new POINT { X = x, Y = y };
            int ptSize = Marshal.SizeOf(typeof(POINT));
            byte[] buf = new byte[ptSize];
            IntPtr tmp = Marshal.AllocHGlobal(ptSize);
            Marshal.StructureToPtr(pt, tmp, false);
            Marshal.Copy(tmp, buf, 0, ptSize);
            Marshal.FreeHGlobal(tmp);
            IntPtr rw;
            WriteProcessMemory(hProc, ptPtr, buf, (uint)ptSize, out rw);
            SendMessage(lv, LVM_SETITEMPOSITION32, (IntPtr)index, ptPtr);
        }
    }
}
"@
        Add-Type -TypeDefinition $iconCode -Language CSharp
    }

    Start-Sleep -Milliseconds 1800
    return [DesktopIconLayout.IconMover]::PositionIcons()
}
'@

# Carica Icona (locale prima, fallback GitHub)
try {
    $localIcon = Join-Path $scriptDir "_Ricona_.ico"
    $iconPath = if (Test-Path $localIcon) {
        $localIcon
    }
    else {
        $tempIcon = "$env:TEMP\_Ricona_.ico"
        if (-not (Test-Path $tempIcon)) {
            Get-RepoAsset -FileName "_Ricona_.ico" -Destination $tempIcon | Out-Null
        }
        $tempIcon
    }
    if (Test-Path $iconPath) {
        $window.Icon = [System.Windows.Media.Imaging.BitmapFrame]::Create([System.Uri]$iconPath)
    }
}
catch {}

# Motore predefinito: Chocolatey (Winget selezionabile dal menu)
$hasWinget = [bool](Get-Command winget.exe -ErrorAction SilentlyContinue)
$hasChoco  = [bool](Get-Command choco.exe -ErrorAction SilentlyContinue)
$cmbBackend.SelectedIndex = 0

# --- 7. Costruzione Lista Pacchetti con Categorie, Ricerca e Badge ---
$panel = Get-Ctrl "PackageListPanel"
$packageEntries = @{}    # id -> @{ Pkg = ...; CheckBox = ...; Row = ...; Badge = ... }
$categoryHeaders = @{}   # category -> TextBlock

$categories = @($catalog.packages | ForEach-Object { $_.category } | Select-Object -Unique)
$cmbCategory.Items.Add("Tutte le categorie") | Out-Null
foreach ($cat in $categories) {
    $cmbCategory.Items.Add($cat) | Out-Null
}
$cmbCategory.SelectedIndex = 0

foreach ($cat in $categories) {
    $hdr = New-Object System.Windows.Controls.TextBlock
    $hdr.Text = $cat.ToUpper()
    $hdr.Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#4CC9F0")
    $hdr.FontSize = 10.5
    $hdr.FontWeight = "Bold"
    $hdr.Margin = New-Object System.Windows.Thickness(6, 5, 6, 1)
    $panel.AddChild($hdr)
    $categoryHeaders[$cat] = $hdr

    foreach ($pkg in ($catalog.packages | Where-Object { $_.category -eq $cat })) {
        $row = New-Object System.Windows.Controls.DockPanel
        $row.Margin = New-Object System.Windows.Thickness(2, 0, 4, 0)

        $badge = New-Object System.Windows.Controls.TextBlock
        $badge.Text = "[Installato]"
        $badge.Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#00E676")
        $badge.FontSize = 11
        $badge.FontWeight = "SemiBold"
        $badge.VerticalAlignment = "Center"
        $badge.Margin = New-Object System.Windows.Thickness(4, 0, 2, 0)
        $badge.Visibility = "Collapsed"
        [System.Windows.Controls.DockPanel]::SetDock($badge, "Right")

        $chk = New-Object System.Windows.Controls.CheckBox
        $chk.Content = $pkg.name
        $chk.Tag = $pkg.id
        if ($pkg.PSObject.Properties['directUrl'] -and $pkg.directUrl) {
            $chk.ToolTip = "ID: $($pkg.id)`nInstaller diretto: $($pkg.directUrl)"
        }
        else {
            $wgInfo = if ($pkg.winget) { $pkg.winget } else { "solo Choco" }
            $chk.ToolTip = "ID: $($pkg.id)`nWinget: $wgInfo`nChoco: $($pkg.choco)"
        }

        $row.Children.Add($badge) | Out-Null
        $row.Children.Add($chk) | Out-Null
        $panel.AddChild($row)

        $packageEntries[$pkg.id] = @{
            Pkg      = $pkg
            CheckBox = $chk
            Row      = $row
            Badge    = $badge
        }
    }
}

function Update-PackageFilter {
    $query = $txtSearch.Text.Trim().ToLower()
    $selCat = [string]$cmbCategory.SelectedItem
    $txtSearchPh.Visibility = if ([string]::IsNullOrEmpty($txtSearch.Text)) { "Visible" } else { "Collapsed" }

    foreach ($cat in $categories) {
        $anyVisible = $false
        foreach ($entry in ($packageEntries.Values | Where-Object { $_.Pkg.category -eq $cat })) {
            $matchCat = ($selCat -eq "Tutte le categorie") -or ($entry.Pkg.category -eq $selCat)
            $matchTxt = [string]::IsNullOrEmpty($query) -or
                        ($entry.Pkg.name.ToLower().Contains($query)) -or
                        ($entry.Pkg.id.ToLower().Contains($query)) -or
                        ($entry.Pkg.category.ToLower().Contains($query))

            if ($matchCat -and $matchTxt) {
                $entry.Row.Visibility = "Visible"
                $anyVisible = $true
            }
            else {
                $entry.Row.Visibility = "Collapsed"
            }
        }
        $categoryHeaders[$cat].Visibility = if ($anyVisible) { "Visible" } else { "Collapsed" }
    }
}

$txtSearch.Add_TextChanged({ Update-PackageFilter })
$cmbCategory.Add_SelectionChanged({ Update-PackageFilter })

# Funzione riutilizzabile: verifica pacchetti installati in background (Winget + Choco + Registro Uninstall)
function Start-InstalledCheck {
    $pkgSnapshot = @($catalog.packages | ForEach-Object {
        $dUrl = if ($_.PSObject.Properties['directUrl']) { $_.directUrl } else { $null }
        [PSCustomObject]@{ id = $_.id; winget = $_.winget; choco = $_.choco; name = $_.name; directUrl = $dUrl }
    })

    $sb = [scriptblock]::Create(@'
param($Sync, $Packages)
Write-AsyncLog $Sync "Scansione pacchetti installati in corso..."
$Sync.Status = "Verifica pacchetti installati..."
$combined = ""

if (Get-Command winget.exe -ErrorAction SilentlyContinue) {
    $res = Invoke-StreamedProcess -Sync $Sync -FileName "winget.exe" -Arguments "list --accept-source-agreements" -CollectOutput
    $combined += ($res.Output -join "`n") + "`n"
}
if (Get-Command choco.exe -ErrorAction SilentlyContinue) {
    $resC = Invoke-StreamedProcess -Sync $Sync -FileName "choco.exe" -Arguments "list" -CollectOutput
    $combined += ($resC.Output -join "`n") + "`n"
}

# Rileva anche app installate manualmente o tramite directUrl dal Registro Uninstall di Windows
$regApps = @()
foreach ($uPath in @(
    "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
    "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*",
    "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*"
)) {
    try {
        $regApps += @(Get-ItemProperty -Path $uPath -Name "DisplayName" -ErrorAction SilentlyContinue |
                      Where-Object { $_.DisplayName } |
                      ForEach-Object { [string]$_.DisplayName })
    } catch {}
}
$regJoined = ($regApps -join "`n")

$installedIds = @()
foreach ($p in $Packages) {
    $found = $false
    if ($p.winget -and $combined -match [regex]::Escape($p.winget)) { $found = $true }
    elseif ($p.choco -and $combined -match ("(?im)^" + [regex]::Escape($p.choco) + "\b")) { $found = $true }
    elseif ($p.name -and $regJoined -match [regex]::Escape($p.name)) { $found = $true }
    elseif ($p.id -eq "quickheal-av" -and $regJoined -match '(?i)Quick\s*Heal') { $found = $true }
    if ($found) { $installedIds += $p.id }
}

$Sync["ResultData"] = $installedIds
$Sync.Status = "Trovati $($installedIds.Count)/$($Packages.Count) pacchetti installati."
Write-AsyncLog $Sync "Scansione completata: $($installedIds.Count) pacchetti del catalogo gia installati."
'@)

    Start-AsyncTask -ScriptBlock $sb -Parameters @{ Packages = $pkgSnapshot } -InitialStatus "Verifica pacchetti installati..." -Indeterminate $true -OnComplete {
        param($s)
        $found = @($s["ResultData"])
        foreach ($kv in $packageEntries.GetEnumerator()) {
            $kv.Value.Badge.Visibility = if ($found -contains $kv.Key) { "Visible" } else { "Collapsed" }
        }
    }
}

function New-PkgSnapshot ($p) {
    $getProp = { param($obj, $n) if ($obj.PSObject.Properties[$n]) { $obj.$n } else { $null } }
    return [PSCustomObject]@{
        id              = $p.id
        name            = $p.name
        winget          = (& $getProp $p 'winget')
        choco           = (& $getProp $p 'choco')
        directUrl       = (& $getProp $p 'directUrl')
        fallbackUrl     = (& $getProp $p 'fallbackUrl')
        fallbackFile    = (& $getProp $p 'fallbackFile')
        fallbackArgs    = (& $getProp $p 'fallbackArgs')
        fallbackGithub  = (& $getProp $p 'fallbackGithub')
        fallbackPattern = (& $getProp $p 'fallbackPattern')
        fallbackPage    = (& $getProp $p 'fallbackPage')
    }
}

# --- 8. Event Handler ---

function Test-HasNvidiaGpu {
    try {
        $gpus = Get-CimInstance -ClassName Win32_VideoController -ErrorAction Stop
        foreach ($gpu in $gpus) {
            if (($gpu.Name -match 'NVIDIA') -or ($gpu.AdapterCompatibility -match 'NVIDIA') -or ($gpu.PNPDeviceID -match 'VEN_10DE')) {
                return [PSCustomObject]@{ Detected = $true; Name = $gpu.Name }
            }
        }
    }
    catch {}
    return [PSCustomObject]@{ Detected = $false; Name = $null }
}

function Test-HasAmdRyzenCpu {
    try {
        $cpus = Get-CimInstance -ClassName Win32_Processor -ErrorAction Stop
        foreach ($cpu in $cpus) {
            if (($cpu.Name -match 'Ryzen') -and (($cpu.Manufacturer -match 'AMD') -or ($cpu.Name -match 'AMD'))) {
                return [PSCustomObject]@{ Detected = $true; Name = ($cpu.Name -replace '\s+', ' ').Trim() }
            }
        }
    }
    catch {}
    return [PSCustomObject]@{ Detected = $false; Name = $null }
}

# Barra Info Sistema: pulsante aggiorna
(Get-Ctrl "BtnRefreshSysInfo").Add_Click({
        Update-SystemInfo
        Update-TweakButtonStates
        Write-Log "Informazioni di sistema e stato pulsanti aggiornati."
    })

# Profilo 1-Click: Setup Nuovo PC
(Get-Ctrl "BtnNewPcSetup").Add_Click({
        $backend = Get-SelectedBackend
        $setupIds = New-Object System.Collections.Generic.List[string]
        foreach ($id in @($catalog.presets.lite.include)) {
            [void]$setupIds.Add($id)
        }

        # Rilevamento automatico hardware (GPU NVIDIA via PCI VEN_10DE + CPU AMD Ryzen)
        $nvidiaInfo = Test-HasNvidiaGpu
        $amdInfo    = Test-HasAmdRyzenCpu
        $hwLines    = ""

        if ($nvidiaInfo.Detected -and $packageEntries.ContainsKey("geforce-game-ready-driver")) {
            if (-not $setupIds.Contains("geforce-game-ready-driver")) {
                [void]$setupIds.Add("geforce-game-ready-driver")
            }
            $hwLines += "`n   -> GPU NVIDIA rilevata ($($nvidiaInfo.Name)): incluso Driver GeForce Game Ready!"
        }

        if ($amdInfo.Detected -and $packageEntries.ContainsKey("amd-ryzen-chipset")) {
            if (-not $setupIds.Contains("amd-ryzen-chipset")) {
                [void]$setupIds.Add("amd-ryzen-chipset")
            }
            $hwLines += "`n   -> CPU AMD Ryzen rilevata ($($amdInfo.Name)): incluso Driver AMD Ryzen Chipset!"
        }

        $setupPkgs = @($catalog.packages | Where-Object { $setupIds.Contains($_.id) } | ForEach-Object {
            New-PkgSnapshot $_
        })

        $confirmMsg = "Avviare 'Setup Nuovo PC' (1-Click)?`n`n" +
                      "Verra eseguito in sequenza:`n" +
                      "1. Installazione $($setupPkgs.Count) pacchetti preset Lite (motore: $backend)$hwLines`n" +
                      "2. Applicazione Info OEM Elettronet`n" +
                      "3. Privacy & No Ads (stop pubblicita Start, Bing e telemetria)`n" +
                      "4. Barra Windows 11 a sinistra + disattiva Widget nella barra`n" +
                      "5. Icona 'Questo PC' (in alto a sinistra) e 'Cestino' (in basso a destra)`n" +
                      "6. Menu contestuale classico Windows 11`n" +
                      "7. Mostra estensioni file e file nascosti`n" +
                      "8. Sfondo desktop su 'Immagine' (disattiva Contenuti in evidenza / Spotlight)`n" +
                      "9. Piano energetico Prestazioni Elevate`n" +
                      "10. Disattivazione BitLocker (se attivo sui dischi)`n`n" +
                      "Continuare?"

        if ((Show-Msg $confirmMsg "Setup Nuovo PC (1-Click)" "Question" "YesNo") -ne [System.Windows.MessageBoxResult]::Yes) {
            return
        }

        # Evidenzia le spunte Lite (+ driver hardware rilevati) nella lista
        foreach ($kv in $packageEntries.GetEnumerator()) {
            $kv.Value.CheckBox.IsChecked = $setupIds.Contains($kv.Key)
        }
        if ($nvidiaInfo.Detected) {
            Write-Log "GPU NVIDIA rilevata ($($nvidiaInfo.Name)): driver GeForce aggiunto automaticamente al Setup."
        }
        if ($amdInfo.Detected) {
            Write-Log "CPU AMD Ryzen rilevata ($($amdInfo.Name)): driver Chipset AMD aggiunto automaticamente al Setup."
        }

        $sb = [scriptblock]::Create(@'
param($Sync, $Packages, $Backend, $ScriptDir)

function Set-RegAsync ($Path, $Name, $Value, $Type = "DWord") {
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    New-ItemProperty -Path $Path -Name $Name -Value $Value -PropertyType $Type -Force | Out-Null
}

$totalSteps = $Packages.Count + 5
$Sync.ProgressMax = $totalSteps
$Sync.ProgressCurrent = 0
$failed = @()
$step = 0

Write-AsyncLog $Sync "=========================================="
Write-AsyncLog $Sync "   AVVIO SETUP NUOVO PC (1-CLICK)"
Write-AsyncLog $Sync "=========================================="

# 1. Installazione Pacchetti Lite
foreach ($pkg in $Packages) {
    if ($Sync.CancelRequested) { Write-AsyncLog $Sync "Setup annullato dall'utente."; return }
    $step++
    $Sync.Status = "Setup [$step/$totalSteps]: Installazione $($pkg.name)..."
    Write-AsyncLog $Sync "[$step/$totalSteps] Installazione $($pkg.name)..."

    $errMsg = Install-PackageWithFallback -Sync $Sync -Pkg $pkg -Backend $Backend
    if ($errMsg) { $failed += $errMsg }
    $Sync.ProgressCurrent = $step
}

if ($Sync.CancelRequested) { $Sync.Status = "Setup annullato."; return }

# 2. Info OEM Elettronet
$step++
$Sync.Status = "Setup [$step/$totalSteps]: Info OEM Elettronet..."
Write-AsyncLog $Sync "[$step/$totalSteps] Applicazione Info OEM Elettronet..."
try {
    $oemPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\OEMInformation"
    Set-RegAsync $oemPath "Manufacturer" "ELETTRONET Shop Trieste" "String"
    Set-RegAsync $oemPath "Model"        "Pc Elettronet" "String"
    Set-RegAsync $oemPath "SupportURL"   "http://www.elettronetshop.it" "String"
    Set-RegAsync $oemPath "SupportHours" "Via San Cilino 77 - 34128 Trieste" "String"
    Set-RegAsync $oemPath "SupportPhone" "+39 040.5708544 / +39 040.9896435" "String"
    $localLogo = Join-Path $ScriptDir "oemlogo.bmp"
    $sysLogo = "C:\Windows\System32\oemlogo.bmp"
    if (Test-Path $localLogo) { Copy-Item -Path $localLogo -Destination $sysLogo -Force }
    if (Test-Path $sysLogo) { Set-RegAsync $oemPath "Logo" $sysLogo "String" }
    Write-AsyncLog $Sync "Info OEM applicate."
}
catch {
    $failed += "Info OEM ($_)"
    Write-AsyncLog $Sync "Errore Info OEM: $_"
}
$Sync.ProgressCurrent = $step

# 4. Privacy & No Ads (applicato prima del riavvio Explorer cosi Bing/Start prendono subito effetto)
$step++
$Sync.Status = "Setup [$step/$totalSteps]: Privacy & No Ads..."
Write-AsyncLog $Sync "[$step/$totalSteps] Applicazione tweak Privacy & No Ads..."
try {
    $cdmPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
    foreach ($k in @(
        "SilentInstalledAppsEnabled",
        "SystemPaneSuggestionsEnabled",
        "SoftLandingEnabled",
        "RotatingLockScreenOverlayEnabled",
        "SubscribedContent-338388Enabled",
        "SubscribedContent-338389Enabled",
        "SubscribedContent-353694Enabled",
        "SubscribedContent-353696Enabled",
        "SubscribedContent-310093Enabled"
    )) {
        Set-RegAsync $cdmPath $k 0 "DWord"
    }
    Set-RegAsync "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "ShowSyncProviderNotifications" 0 "DWord"
    Set-RegAsync "HKCU:\Software\Policies\Microsoft\Windows\Explorer" "DisableSearchBoxSuggestions" 1 "DWord"
    Set-RegAsync "HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo" "Enabled" 0 "DWord"
    Set-RegAsync "HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy" "TailoredExperiencesWithDiagnosticDataEnabled" 0 "DWord"
    Set-RegAsync "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" "AllowTelemetry" 0 "DWord"
    Write-AsyncLog $Sync "Tweak Privacy & No Ads applicati."
}
catch {
    $failed += "Privacy & No Ads ($_)"
    Write-AsyncLog $Sync "Errore Privacy & No Ads: $_"
}
$Sync.ProgressCurrent = $step

# 5. Barra Win11 a sinistra + Icona Questo PC + Menu Classico Win11 + Estensioni & File Nascosti
$step++
$Sync.Status = "Setup [$step/$totalSteps]: Personalizzazione Esplora File..."
Write-AsyncLog $Sync "[$step/$totalSteps] Configurazione Taskbar Sx, Questo PC, Menu classico Win11 ed Estensioni/File nascosti..."
try {
    $advPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
    Set-RegAsync $advPath "TaskbarAl" 0 "DWord"
    Set-RegAsync $advPath "TaskbarDa" 0 "DWord"
    Set-RegAsync "HKLM:\SOFTWARE\Policies\Microsoft\Dsh" "AllowNewsAndInterests" 0 "DWord"
    Set-RegAsync $advPath "HideFileExt" 0 "DWord"
    Set-RegAsync $advPath "Hidden" 1 "DWord"
    Set-RegAsync "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel" "{20D04FE0-3AEA-1069-A2D8-08002B30309D}" 0 "DWord"
    foreach ($clsid in @("{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}", "{51668040-5e31-4023-bbe3-149163bd80f1}")) {
        $ctxKey = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey("Software\Classes\CLSID\$clsid\InprocServer32")
        $ctxKey.SetValue("", "", [Microsoft.Win32.RegistryValueKind]::String)
        $ctxKey.Close()
    }
    # Sfondo desktop: passa da Contenuti in evidenza (Spotlight) a Immagine standard Windows
    Set-RegAsync "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Wallpapers" "BackgroundType" 0 "DWord"
    Set-RegAsync "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel" "{2cc5ca98-6485-489a-920e-b3e88a6ccce3}" 1 "DWord"
    $defaultWall = "C:\Windows\Web\Wallpaper\Windows\img0.jpg"
    if (Test-Path $defaultWall) {
        Set-RegAsync "HKCU:\Control Panel\Desktop" "Wallpaper" $defaultWall "String"
        Set-RegAsync "HKCU:\Control Panel\Desktop" "WallpaperStyle" "10" "String"
        Set-RegAsync "HKCU:\Control Panel\Desktop" "TileWallpaper" "0" "String"
        if (-not ("Wallpaper.WinAPI" -as [type])) {
            $wCode = '[DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Auto)] public static extern bool SystemParametersInfo(int uAction, int uParam, string lpvParam, int fuWinIni);'
            Add-Type -MemberDefinition $wCode -Name WinAPI -Namespace Wallpaper
        }
        [Wallpaper.WinAPI]::SystemParametersInfo(20, 0, $defaultWall, 3) | Out-Null
    }
    # Disabilita Disponi icone automaticamente prima del riavvio Explorer cosi le posizioni restano fisse
    try {
        $bagPath = "HKCU:\Software\Microsoft\Windows\Shell\Bags\1\Desktop"
        if (Test-Path $bagPath) {
            $ff = (Get-ItemProperty -Path $bagPath -Name "FFlags" -ErrorAction SilentlyContinue).FFlags
            if ($null -ne $ff -and (($ff -band 1) -ne 0)) {
                Set-RegAsync $bagPath "FFlags" ($ff -band (-bnot 1)) "DWord"
            }
        }
    } catch {}
    Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 700
    if (-not (Get-Process -Name explorer -ErrorAction SilentlyContinue)) { Start-Process "explorer.exe" }
    $iconRes = Set-DesktopIconsPosition
    Write-AsyncLog $Sync "Personalizzazione Esplora File, sfondo su Immagine e posizionamento icone applicati ($iconRes)."
}
catch {
    $failed += "Personalizzazione Explorer ($_)"
    Write-AsyncLog $Sync "Errore Explorer: $_"
}
$Sync.ProgressCurrent = $step

# 6. Power Plan Prestazioni Elevate
$step++
$Sync.Status = "Setup [$step/$totalSteps]: Piano Energetico..."
Write-AsyncLog $Sync "[$step/$totalSteps] Attivazione Prestazioni Elevate..."
$highPerfGuid = "8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c"
& powercfg /s $highPerfGuid 2>$null
if ($LASTEXITCODE -eq 0) {
    Write-AsyncLog $Sync "Piano energetico 'Prestazioni Elevate' attivato."
}
else {
    $dupOutput = (& powercfg -duplicatescheme $highPerfGuid 2>&1) -join " "
    if ($LASTEXITCODE -eq 0 -and $dupOutput -match '([0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12})') {
        & powercfg /s $Matches[1] 2>$null
        Write-AsyncLog $Sync "Piano energetico 'Prestazioni Elevate' creato e attivato."
    }
    else {
        Write-AsyncLog $Sync "Avviso: Prestazioni Elevate non supportato (Modern Standby S0)."
    }
}
$Sync.ProgressCurrent = $step

# 7. Disattivazione BitLocker (se attivo)
$step++
$Sync.Status = "Setup [$step/$totalSteps]: Controllo BitLocker..."
Write-AsyncLog $Sync "[$step/$totalSteps] Verifica stato BitLocker sui dischi..."
try {
    $disabledDrives = @()
    if (Get-Command Get-BitLockerVolume -ErrorAction SilentlyContinue) {
        $vols = Get-BitLockerVolume -ErrorAction SilentlyContinue
        foreach ($v in $vols) {
            if ($v.ProtectionStatus -ne "Off" -or $v.VolumeStatus -in @("FullyEncrypted", "EncryptionInProgress")) {
                Write-AsyncLog $Sync "BitLocker attivo su $($v.MountPoint) ($($v.VolumeStatus)): avvio decrittografia..."
                Disable-BitLocker -MountPoint $v.MountPoint -ErrorAction Stop | Out-Null
                $disabledDrives += $v.MountPoint
            }
        }
    }
    elseif (Get-Command manage-bde.exe -ErrorAction SilentlyContinue) {
        $fixedDrives = [System.IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady }
        foreach ($d in $fixedDrives) {
            $letter = $d.Name.TrimEnd('\')
            $st = (& manage-bde.exe -status $letter 2>&1) -join "`n"
            if ($st -match '(?i)(Protection On|Protezione attiva|Encryption in Progress|Crittografia in corso|Fully Encrypted|Completamente crittografato|Used Space Only Encrypted)') {
                Write-AsyncLog $Sync "BitLocker rilevato su ${letter}: avvio decrittografia via manage-bde..."
                & manage-bde.exe -off $letter 2>&1 | Out-Null
                $disabledDrives += $letter
            }
        }
    }

    if ($disabledDrives.Count -gt 0) {
        Write-AsyncLog $Sync "Decrittografia BitLocker avviata in background su: $($disabledDrives -join ', ')."
    }
    else {
        Write-AsyncLog $Sync "BitLocker non risulta attivo su nessun disco."
    }
}
catch {
    $failed += "BitLocker ($_)"
    Write-AsyncLog $Sync "Errore controllo/disattivazione BitLocker: $_"
}
$Sync.ProgressCurrent = $totalSteps

$Sync.ResultData = $failed
if ($failed.Count -eq 0) {
    $Sync.Status = "Setup Nuovo PC completato!"
    Write-AsyncLog $Sync "=== SETUP NUOVO PC COMPLETATO CON SUCCESSO ==="
}
else {
    $Sync.Status = "Setup completato con $($failed.Count) avvisi/errori."
    Write-AsyncLog $Sync "=== SETUP COMPLETATO CON ERRORI: $($failed -join ', ') ==="
}
'@)

        Start-AsyncTask -ScriptBlock $sb -Parameters @{
            Packages  = $setupPkgs
            Backend   = $backend
            ScriptDir = $scriptDir
        } -InitialStatus "Avvio Setup Nuovo PC..." -OnComplete {
            param($s)
            Update-SystemInfo
            Update-TweakButtonStates
            if ($s.CancelRequested) {
                Show-Msg "Setup Nuovo PC annullato." "Annullato" "Warning"
            }
            elseif (@($s.ResultData).Count -eq 0) {
                Show-Msg "Setup Nuovo PC completato con successo!" "Setup Completato"
                Start-InstalledCheck
            }
            else {
                Show-Msg ("Setup Nuovo PC terminato con alcuni errori:`n- " + (@($s.ResultData) -join "`n- ")) "Setup Completato con Avvisi" "Warning"
                Start-InstalledCheck
            }
        }
    })

function Show-PackagePickerDialog {
    param(
        [Parameter(Mandatory)][string]$Query,
        [Parameter(Mandatory)][string]$Backend,
        [Parameter(Mandatory)][array]$Results
    )

    [xml]$pickerXaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Risultati ricerca ($Backend) - $Query" Height="420" Width="560"
        WindowStartupLocation="CenterOwner" ResizeMode="CanResize"
        Background="#1E1E1E" Foreground="White">
    <Grid Margin="12">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>
        <TextBlock Grid.Row="0" Text="Seleziona il pacchetto da installare (doppio click o clicca Installa):"
                   Foreground="#4CC9F0" FontSize="13.5" FontWeight="SemiBold" Margin="0,0,0,8"/>
        <ListBox Name="LstResults" Grid.Row="1" Background="#252526" Foreground="White"
                 BorderBrush="#3E3E42" BorderThickness="1" FontFamily="Consolas" FontSize="12.5" Padding="4"/>
        <StackPanel Grid.Row="2" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,10,0,0">
            <Button Name="BtnPickCancel" Content="Annulla" Width="95" Height="32" Margin="0,0,8,0"
                    Background="#333333" Foreground="White" BorderThickness="0" Cursor="Hand"/>
            <Button Name="BtnPickInstall" Content="&#x2B07; Installa" Width="125" Height="32"
                    Background="#2E7D32" Foreground="White" FontWeight="Bold" BorderThickness="0" Cursor="Hand"/>
        </StackPanel>
    </Grid>
</Window>
"@
    $pReader = New-Object System.Xml.XmlNodeReader $pickerXaml
    $dlg = [Windows.Markup.XamlReader]::Load($pReader)
    $dlg.Owner = $window

    $lst = $dlg.FindName("LstResults")
    foreach ($r in $Results) {
        $item = New-Object System.Windows.Controls.ListBoxItem
        $verPart = if ($r.Version) { "  [v$($r.Version)]" } else { "" }
        $namePart = if ($r.Name -and $r.Name -ne $r.Id) { "$($r.Name)  ->  $($r.Id)$verPart" } else { "$($r.Id)$verPart" }
        $item.Content = $namePart
        $item.Tag = $r
        $item.Foreground = [System.Windows.Media.Brushes]::White
        $item.Padding = New-Object System.Windows.Thickness(6, 4, 6, 4)
        $lst.Items.Add($item) | Out-Null
    }
    if ($lst.Items.Count -gt 0) { $lst.SelectedIndex = 0 }

    $script:pickedPkg = $null
    $confirmPick = {
        if ($null -ne $lst.SelectedItem) {
            $script:pickedPkg = $lst.SelectedItem.Tag
            $dlg.DialogResult = $true
            $dlg.Close()
        }
    }

    $dlg.FindName("BtnPickInstall").Add_Click($confirmPick)
    $lst.Add_MouseDoubleClick($confirmPick)
    $dlg.FindName("BtnPickCancel").Add_Click({ $dlg.DialogResult = $false; $dlg.Close() })

    $null = $dlg.ShowDialog()
    return $script:pickedPkg
}

function Start-QuickPackageSearch {
    $query = $txtQuickPkg.Text.Trim()
    if ([string]::IsNullOrWhiteSpace($query)) {
        Show-Msg "Scrivi il nome di un programma da cercare (es. vlc, anydesk, rustdesk)." "Ricerca Rapida" "Information"
        return
    }

    $backend = Get-SelectedBackend
    $sb = [scriptblock]::Create(@'
param($Sync, $Query, $Backend)
Write-AsyncLog $Sync "Ricerca pacchetto '$Query' su $Backend..."
$Sync.Status = "Ricerca '$Query' su $Backend..."
$found = New-Object System.Collections.Generic.List[object]

if ($Backend -eq "winget" -and (Get-Command winget.exe -ErrorAction SilentlyContinue)) {
    $res = Invoke-StreamedProcess -Sync $Sync -FileName "winget.exe" -Arguments "search `"$Query`" --accept-source-agreements" -CollectOutput
    $started = $false
    foreach ($line in $res.Output) {
        if ($line -match '^-{5,}') { $started = $true; continue }
        if (-not $started) { continue }
        $cols = @($line.Trim() -split '\s{2,}')
        if ($cols.Count -ge 2) {
            $name = $cols[0].Trim()
            $id   = $cols[1].Trim()
            $ver  = if ($cols.Count -ge 3) { $cols[2].Trim() } else { "" }
            if ($id -and $id -notmatch '\s') {
                $found.Add(@{ Id = $id; Name = $name; Version = $ver; Backend = "winget" })
            }
        }
        if ($found.Count -ge 20) { break }
    }
}
else {
    if (Ensure-ChocoAsync $Sync) {
        $seen = @{}
        $addChocoLines = {
            param($lines)
            foreach ($line in $lines) {
                if ($line -match '^([^|\s]+)\|(.+)$') {
                    $id  = $Matches[1].Trim()
                    $ver = $Matches[2].Trim()
                    $key = $id.ToLower()
                    if (-not $seen.ContainsKey($key)) {
                        $seen[$key] = $true
                        $found.Add(@{ Id = $id; Name = $id; Version = $ver; Backend = "choco" })
                    }
                }
            }
        }

        # 1. Cerca pacchetti il cui ID inizia con la query (es. vlc, vlc.install, anydesk, rustdesk)
        $res1 = Invoke-StreamedProcess -Sync $Sync -FileName "choco.exe" -Arguments "search `"$Query`" --id-starts-with -r --page=0 --page-size=20" -CollectOutput
        & $addChocoLines $res1.Output

        # 2. Integra con i piu popolari (utile es. cercando 'chrome' per trovare 'googlechrome')
        $res2 = Invoke-StreamedProcess -Sync $Sync -FileName "choco.exe" -Arguments "search `"$Query`" --order-by=Popularity -r --page=0 --page-size=20" -CollectOutput
        if ($res2.ExitCode -ne 0 -or $res2.Output.Count -eq 0) {
            $res2 = Invoke-StreamedProcess -Sync $Sync -FileName "choco.exe" -Arguments "search `"$Query`" -r --page=0 --page-size=20" -CollectOutput
        }
        & $addChocoLines $res2.Output
    }
}

# Ordina per rilevanza: 0 = match esatto, 1 = ID inizia con query, 2 = ID contiene query, 3 = altro
$qLower = $Query.ToLower()
$sorted = @($found | Sort-Object -Property @(
    @{ Expression = {
        $idL = $_.Id.ToLower()
        $nmL = $_.Name.ToLower()
        if ($idL -eq $qLower -or $nmL -eq $qLower) { 0 }
        elseif ($idL.StartsWith("$qLower.") -or $idL.StartsWith("$qLower-") -or $idL.StartsWith($qLower) -or $nmL.StartsWith($qLower)) { 1 }
        elseif ($idL.Contains($qLower) -or $nmL.Contains($qLower)) { 2 }
        else { 3 }
    } },
    @{ Expression = { $_.Id.Length } },
    @{ Expression = { $_.Id } }
) | Select-Object -First 25)

$Sync["ResultData"] = @{
    Query   = $Query
    Backend = $Backend
    Results = $sorted
}
$Sync.Status = "Trovati $($sorted.Count) risultati per '$Query'."
Write-AsyncLog $Sync "Ricerca completata: trovati $($sorted.Count) pacchetti per '$Query'."
'@)

    Start-AsyncTask -ScriptBlock $sb -Parameters @{ Query = $query; Backend = $backend } -InitialStatus "Ricerca '$query'..." -Indeterminate $true -OnComplete {
        param($s)
        if ($s.CancelRequested -or $null -eq $s["ResultData"]) { return }
        $resObj  = $s["ResultData"]
        $qText   = [string]$resObj["Query"]
        $qBack   = [string]$resObj["Backend"]
        $results = @($resObj["Results"])
        if ([string]::IsNullOrWhiteSpace($qText) -or $results.Count -eq 0) {
            Show-Msg "Nessun pacchetto trovato per '$qText' su $qBack." "Nessun risultato" "Warning"
            return
        }

        $chosen = Show-PackagePickerDialog -Query $qText -Backend $qBack -Results $results
        if ($null -eq $chosen) { return }

        # Avvia installazione asincrona del pacchetto scelto
        $installSb = [scriptblock]::Create(@'
param($Sync, $Pkg)
Write-AsyncLog $Sync "=== Installazione al volo: $($Pkg.Id) ($($Pkg.Backend)) ==="
$Sync.Status = "Installazione al volo: $($Pkg.Id)..."
if ($Pkg.Backend -eq "winget") {
    $res = Invoke-StreamedProcess -Sync $Sync -FileName "winget.exe" -Arguments "install --id $($Pkg.Id) -e --accept-package-agreements --accept-source-agreements --disable-interactivity"
}
else {
    $res = Invoke-StreamedProcess -Sync $Sync -FileName "choco.exe" -Arguments "install $($Pkg.Id) -y"
}
$Sync["ResultData"] = @{
    Id       = $Pkg.Id
    ExitCode = $res.ExitCode
}
if ($res.ExitCode -eq 0 -or $res.ExitCode -eq -1978335189) {
    $Sync.Status = "Installazione '$($Pkg.Id)' completata!"
    Write-AsyncLog $Sync "=== '$($Pkg.Id)' installato con successo ==="
}
else {
    $Sync.Status = "Errore installazione '$($Pkg.Id)' (exit $($res.ExitCode))."
    Write-AsyncLog $Sync "=== Errore installazione '$($Pkg.Id)' (exit $($res.ExitCode)) ==="
}
'@)

        Start-AsyncTask -ScriptBlock $installSb -Parameters @{ Pkg = $chosen } -InitialStatus "Installazione $($chosen.Id)..." -Indeterminate $true -OnComplete {
            param($s2)
            if (-not $s2.CancelRequested -and $null -ne $s2["ResultData"]) {
                $pkgId = $s2["ResultData"]["Id"]
                $code  = $s2["ResultData"]["ExitCode"]
                if ($code -eq 0 -or $code -eq -1978335189) {
                    $txtQuickPkg.Clear()
                    Show-Msg "Pacchetto '$pkgId' installato con successo!" "Installazione Completata"
                }
                else {
                    Show-Msg "Installazione di '$pkgId' terminata con codice errore $code. Controlla la console." "Attenzione" "Warning"
                }
            }
        }
    }
}

$txtQuickPkg.Add_TextChanged({
    $txtQuickPh.Visibility = if ([string]::IsNullOrEmpty($txtQuickPkg.Text)) { "Visible" } else { "Collapsed" }
})
$txtQuickPkg.Add_KeyDown({
    param($sender, $e)
    if ($e.Key -eq [System.Windows.Input.Key]::Return -and -not $sync.IsRunning) {
        Start-QuickPackageSearch
    }
})
(Get-Ctrl "BtnQuickPkgSearch").Add_Click({ Start-QuickPackageSearch })

# Selezione Rapida
(Get-Ctrl "BtnSelectAll").Add_Click({
        $exclude = @($catalog.presets.all.exclude)
        foreach ($kv in $packageEntries.GetEnumerator()) {
            $kv.Value.CheckBox.IsChecked = ($exclude -notcontains $kv.Key)
        }
    })

(Get-Ctrl "BtnSelectLite").Add_Click({
        $include = @($catalog.presets.lite.include)
        foreach ($kv in $packageEntries.GetEnumerator()) {
            $kv.Value.CheckBox.IsChecked = ($include -contains $kv.Key)
        }
    })

(Get-Ctrl "BtnDeselectAll").Add_Click({
        foreach ($kv in $packageEntries.GetEnumerator()) {
            $kv.Value.CheckBox.IsChecked = $false
        }
    })

(Get-Ctrl "BtnRefreshInstalled").Add_Click({
        Start-InstalledCheck
    })

# Installazione Asincrona
(Get-Ctrl "BtnInstall").Add_Click({
        $selectedPkgs = @($packageEntries.Values | Where-Object { $_.CheckBox.IsChecked } | ForEach-Object {
            New-PkgSnapshot $_.Pkg
        })

        if ($selectedPkgs.Count -eq 0) {
            Show-Msg "Seleziona almeno un pacchetto." "Attenzione" "Warning"
            return
        }

        $backend = Get-SelectedBackend
        $sb = [scriptblock]::Create(@'
param($Sync, $Packages, $Backend)
$Sync.ProgressMax = $Packages.Count
$Sync.ProgressCurrent = 0
$failed = @()
$i = 0

foreach ($pkg in $Packages) {
    if ($Sync.CancelRequested) {
        Write-AsyncLog $Sync "Installazione annullata dall'utente."
        break
    }

    $i++
    $Sync.Status = "Installazione: $($pkg.name) ($i/$($Packages.Count))"
    Write-AsyncLog $Sync "=== [$i/$($Packages.Count)] Installazione $($pkg.name) ==="

    $errMsg = Install-PackageWithFallback -Sync $Sync -Pkg $pkg -Backend $Backend
    if ($errMsg) { $failed += $errMsg }

    $Sync.ProgressCurrent = $i
}

$Sync.ResultData = $failed
if ($Sync.CancelRequested) {
    $Sync.Status = "Operazione annullata."
}
elseif ($failed.Count -eq 0) {
    $Sync.Status = "Installazione completata!"
    Write-AsyncLog $Sync "=== Tutte le installazioni completate con successo ==="
}
else {
    $Sync.Status = "Completata con $($failed.Count) errori."
    Write-AsyncLog $Sync "=== Completata con errori su: $($failed -join ', ') ==="
}
'@)

        Start-AsyncTask -ScriptBlock $sb -Parameters @{ Packages = $selectedPkgs; Backend = $backend } -InitialStatus "Avvio installazione..." -OnComplete {
            param($s)
            if ($s.CancelRequested) {
                Show-Msg "Installazione annullata." "Annullato" "Warning"
            }
            elseif (@($s.ResultData).Count -eq 0) {
                Show-Msg "Installazione completata!" "Fatto"
                Start-InstalledCheck
            }
            else {
                Show-Msg ("Installazione terminata con errori su:`n- " + (@($s.ResultData) -join "`n- ")) "Attenzione" "Warning"
                Start-InstalledCheck
            }
        }
    })

# Aggiorna Tutti Asincrono
(Get-Ctrl "BtnUpgradeAll").Add_Click({
        $backend = Get-SelectedBackend
        $sb = [scriptblock]::Create(@'
param($Sync, $Backend)
Write-AsyncLog $Sync "=== Avvio aggiornamento di tutti i pacchetti ($Backend) ==="
$Sync.Status = "Aggiornamento pacchetti ($Backend)..."
if ($Backend -eq "winget" -and (Get-Command winget.exe -ErrorAction SilentlyContinue)) {
    $res = Invoke-StreamedProcess -Sync $Sync -FileName "winget.exe" -Arguments "upgrade --all --accept-package-agreements --accept-source-agreements --disable-interactivity"
    Write-AsyncLog $Sync "Aggiornamento Winget terminato (exit $($res.ExitCode))."
}
elseif (Ensure-ChocoAsync $Sync) {
    $res = Invoke-StreamedProcess -Sync $Sync -FileName "choco.exe" -Arguments "upgrade all -y"
    Write-AsyncLog $Sync "Aggiornamento Chocolatey terminato (exit $($res.ExitCode))."
}
else {
    Write-AsyncLog $Sync "Nessun gestore pacchetti disponibile."
}
$Sync.Status = "Aggiornamento completato."
'@)
        Start-AsyncTask -ScriptBlock $sb -Parameters @{ Backend = $backend } -InitialStatus "Aggiornamento in corso..." -Indeterminate $true -OnComplete {
            param($s)
            if (-not $s.CancelRequested) {
                Show-Msg "Aggiornamento pacchetti completato! Controlla il log per i dettagli." "Aggiornamento"
            }
        }
    })

# Disinstallazione Asincrona
(Get-Ctrl "BtnUninstall").Add_Click({
        $selectedPkgs = @($packageEntries.Values | Where-Object { $_.CheckBox.IsChecked } | ForEach-Object {
            [PSCustomObject]@{ id = $_.Pkg.id; name = $_.Pkg.name; winget = $_.Pkg.winget; choco = $_.Pkg.choco }
        })

        if ($selectedPkgs.Count -eq 0) {
            Show-Msg "Nessun pacchetto selezionato." "Attenzione" "Warning"
            return
        }

        if ((Show-Msg "Sei sicuro di voler DISINSTALLARE i $($selectedPkgs.Count) pacchetti selezionati?" "Conferma" "Warning" "YesNo") -ne [System.Windows.MessageBoxResult]::Yes) {
            return
        }

        $backend = Get-SelectedBackend
        $sb = [scriptblock]::Create(@'
param($Sync, $Packages, $Backend)
$Sync.ProgressMax = $Packages.Count
$Sync.ProgressCurrent = 0
$failed = @()
$i = 0

foreach ($pkg in $Packages) {
    if ($Sync.CancelRequested) {
        Write-AsyncLog $Sync "Disinstallazione annullata dall'utente."
        break
    }

    $i++
    $Sync.Status = "Disinstallazione: $($pkg.name) ($i/$($Packages.Count))"
    Write-AsyncLog $Sync "=== [$i/$($Packages.Count)] Disinstallazione $($pkg.name) ==="

    $useWinget = ($Backend -eq "winget") -and (-not [string]::IsNullOrWhiteSpace($pkg.winget)) -and (Get-Command winget.exe -ErrorAction SilentlyContinue)
    if ($useWinget) {
        $res = Invoke-StreamedProcess -Sync $Sync -FileName "winget.exe" -Arguments "uninstall --id $($pkg.winget) -e --accept-source-agreements --disable-interactivity"
        if ($res.ExitCode -ne 0) { $failed += "$($pkg.name) (winget exit $($res.ExitCode))" }
    }
    elseif (-not [string]::IsNullOrWhiteSpace($pkg.choco) -and (Get-Command choco.exe -ErrorAction SilentlyContinue)) {
        $res = Invoke-StreamedProcess -Sync $Sync -FileName "choco.exe" -Arguments "uninstall $($pkg.choco) -y"
        if ($res.ExitCode -ne 0) { $failed += "$($pkg.name) (choco exit $($res.ExitCode))" }
    }
    else {
        Write-AsyncLog $Sync "$($pkg.name) e un installer diretto: rimuovilo da Impostazioni -> App."
        $failed += "$($pkg.name) (disinstallazione manuale da App)"
    }

    $Sync.ProgressCurrent = $i
}

$Sync.ResultData = $failed
$Sync.Status = if ($failed.Count -eq 0) { "Disinstallazione completata." } else { "Disinstallazione con $($failed.Count) errori." }
'@)

        Start-AsyncTask -ScriptBlock $sb -Parameters @{ Packages = $selectedPkgs; Backend = $backend } -InitialStatus "Avvio disinstallazione..." -OnComplete {
            param($s)
            if (-not $s.CancelRequested) {
                if (@($s.ResultData).Count -eq 0) {
                    Show-Msg "Disinstallazione completata!" "Fatto"
                }
                else {
                    Show-Msg ("Disinstallazione terminata con errori su:`n- " + (@($s.ResultData) -join "`n- ")) "Attenzione" "Warning"
                }
                Start-InstalledCheck
            }
        }
    })

# Annulla Operazione
$btnCancel.Add_Click({
        if ($sync.IsRunning) {
            $sync.CancelRequested = $true
            $sync.Status = "Annullamento in corso..."
            Write-Log "Richiesta annullamento operazione..."
            try {
                if ($null -ne $sync.CurrentProcess -and -not $sync.CurrentProcess.HasExited) {
                    $sync.CurrentProcess.Kill()
                }
            }
            catch {}
        }
    })

# Rende disponibile Set-DesktopIconsPosition anche nel thread principale
Invoke-Expression $runspaceHelpers

# Utility: Icona Questo PC (mostra e posiziona Questo PC in alto a sinistra + Cestino in basso a destra)
(Get-Ctrl "BtnMyPcIcon").Add_Click({
        try {
            Set-RegistryValue -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel" `
                              -Name "{20D04FE0-3AEA-1069-A2D8-08002B30309D}" -Value 0 -Type "DWord"
            try {
                $bagPath = "HKCU:\Software\Microsoft\Windows\Shell\Bags\1\Desktop"
                if (Test-Path $bagPath) {
                    $ff = (Get-ItemProperty -Path $bagPath -Name "FFlags" -ErrorAction SilentlyContinue).FFlags
                    if ($null -ne $ff -and (($ff -band 1) -ne 0)) {
                        Set-RegistryValue -Path $bagPath -Name "FFlags" -Value ($ff -band (-bnot 1)) -Type "DWord"
                    }
                }
            } catch {}
            Restart-Explorer
            $posRes = Set-DesktopIconsPosition
            Update-TweakButtonStates
            Write-Log "Icona 'Questo PC' attivata e icone posizionate ($posRes)."
            Show-Msg "Icona 'Questo PC' attivata in alto a sinistra e 'Cestino' spostato in basso a destra!"
        }
        catch {
            Write-Log "Errore Icona Questo PC: $_"
            Show-Msg "Errore durante il ripristino dell'icona: $_" "Errore" "Error"
        }
    })

# Utility: Pulizia Avanzata
(Get-Ctrl "BtnCleanDisk").Add_Click({
        try {
            $volumeCachesPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches"
            if (Test-Path $volumeCachesPath) {
                Get-ChildItem -Path $volumeCachesPath | Where-Object { $_.PSChildName -ne "DownloadsFolder" } | ForEach-Object {
                    Set-RegistryValue -Path $_.PSPath -Name "StateFlags65535" -Value 2 -Type "DWord"
                }
            }

            Start-Process "cleanmgr.exe" -ArgumentList "/sagerun:65535"
            Remove-Item "$env:TEMP\*" -Recurse -Force -ErrorAction SilentlyContinue
            Remove-Item "C:\Windows\Temp\*" -Recurse -Force -ErrorAction SilentlyContinue
            Write-Log "Pulizia disco avviata (esclusa DownloadsFolder) e cartelle Temp svuotate."
            Show-Msg "Pulizia disco avviata (senza toccare la cartella Download) e Temp svuotati."
        }
        catch {
            Write-Log "Errore pulizia: $_"
            Show-Msg "Errore durante la pulizia: $_" "Errore" "Error"
        }
    })

# Utility: Scan & Repair Asincrono nella console integrata
(Get-Ctrl "BtnSysScan").Add_Click({
        $sb = [scriptblock]::Create(@'
param($Sync)
$Sync.ProgressMax = 3
$Sync.ProgressCurrent = 0

Write-AsyncLog $Sync "=== [1/3] Avvio CHKDSK /scan /perf ==="
$Sync.Status = "Scan & Repair: CHKDSK (1/3)..."
$null = Invoke-StreamedProcess -Sync $Sync -FileName "chkdsk.exe" -Arguments "/scan /perf"
$Sync.ProgressCurrent = 1
if ($Sync.CancelRequested) { $Sync.Status = "Scan annullato."; return }

Write-AsyncLog $Sync "=== [2/3] Avvio DISM /Online /Cleanup-Image /RestoreHealth ==="
$Sync.Status = "Scan & Repair: DISM RestoreHealth (2/3)..."
$null = Invoke-StreamedProcess -Sync $Sync -FileName "DISM.exe" -Arguments "/Online /Cleanup-Image /RestoreHealth"
$Sync.ProgressCurrent = 2
if ($Sync.CancelRequested) { $Sync.Status = "Scan annullato."; return }

Write-AsyncLog $Sync "=== [3/3] Avvio SFC /scannow ==="
$Sync.Status = "Scan & Repair: SFC /scannow (3/3)..."
$null = Invoke-StreamedProcess -Sync $Sync -FileName "sfc.exe" -Arguments "/scannow"
$Sync.ProgressCurrent = 3
$Sync.Status = "Scan & Repair completato!"
Write-AsyncLog $Sync "=== Scan & Repair completato ==="
'@)
        Start-AsyncTask -ScriptBlock $sb -InitialStatus "Avvio Scan & Repair..." -OnComplete {
            param($s)
            if (-not $s.CancelRequested) {
                Show-Msg "Scan & Repair completato! Controlla la console per il riepilogo." "Scan & Repair"
            }
        }
    })

# Utility: Power Plan Prestazioni Elevate
(Get-Ctrl "BtnPowerPlan").Add_Click({
        $highPerfGuid = "8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c"
        & powercfg /s $highPerfGuid 2>$null
        if ($LASTEXITCODE -eq 0) {
            Update-TweakButtonStates
            Write-Log "Power Plan: Prestazioni Elevate attivato."
            Show-Msg "Piano energetico 'Prestazioni Elevate' attivato."
            return
        }

        $dupOutput = (& powercfg -duplicatescheme $highPerfGuid 2>&1) -join " "
        if ($LASTEXITCODE -eq 0 -and $dupOutput -match '([0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12})') {
            $newGuid = $Matches[1]
            & powercfg /s $newGuid 2>$null
            if ($LASTEXITCODE -eq 0) {
                Update-TweakButtonStates
                Write-Log "Power Plan: Prestazioni Elevate creato e attivato ($newGuid)."
                Show-Msg "Piano energetico 'Prestazioni Elevate' creato e attivato."
                return
            }
        }

        Write-Log "Power Plan: Prestazioni Elevate non supportato (probabile Modern Standby S0)."
        Show-Msg "Il sistema non consente il piano 'Prestazioni Elevate' (tipico dei portatili con Modern Standby S0). Imposta la modalita prestazioni dalle Impostazioni di Windows." "Avviso" "Warning"
    })

# Utility: Disabilita App in Background
(Get-Ctrl "BtnDisableBgApps").Add_Click({
        try {
            Set-RegistryValue -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications" `
                              -Name "GlobalUserDisabled" -Value 1 -Type "DWord"
            Update-TweakButtonStates
            Write-Log "App in background disabilitate per l'utente corrente."
            Show-Msg "App in background disabilitate per l'utente corrente."
        }
        catch {
            Write-Log "Errore disabilitazione app background: $_"
            Show-Msg "Errore durante la disabilitazione: $_" "Errore" "Error"
        }
    })

# Utility: Debloat App UWP Safe (asincrono)
(Get-Ctrl "BtnDebloatApps").Add_Click({
        $confirmMsg = "Rimuovere le app bloatware/sponsorizzate UWP preinstallate?`n`n" +
                      "Verra rimosso (utente + provisioning):`n" +
                      "- App Microsoft superflue (News, Meteo, Solitaire, Clipchamp, Suggerimenti, Feedback Hub, To Do, Power Automate, Cortana, Dev Home, Teams Consumer)`n" +
                      "- App sponsorizzate (Candy Crush, TikTok, Instagram, Facebook, Disney+, Prime Video, Spotify Store)`n`n" +
                      "NON verranno toccati: Microsoft Store, Foto, Calcolatrice, Blocco Note, Paint, Edge, Sicurezza Windows e Xbox.`n`n" +
                      "Continuare?"

        if ((Show-Msg $confirmMsg "Debloat App UWP (Safe)" "Question" "YesNo") -ne [System.Windows.MessageBoxResult]::Yes) {
            return
        }

        $sb = [scriptblock]::Create(@'
param($Sync)
$bloatPatterns = @(
    "*BingNews*",
    "*BingWeather*",
    "*BingFinance*",
    "*BingSports*",
    "*BingSearch*",
    "*MicrosoftSolitaireCollection*",
    "*Clipchamp*",
    "*Getstarted*",
    "*WindowsFeedbackHub*",
    "*Todos*",
    "*PowerAutomateDesktop*",
    "*549981C3F5F10*",
    "*Windows.DevHome*",
    "*MicrosoftTeams*",
    "*People*",
    "*CandyCrush*",
    "*BubbleWitch*",
    "*TikTok*",
    "*Instagram*",
    "*Facebook*",
    "*Disney*",
    "*PrimeVideo*",
    "*SpotifyAB.SpotifyMusic*"
)

$Sync.ProgressMax = $bloatPatterns.Count
$Sync.ProgressCurrent = 0
$removedCount = 0
$i = 0

Write-AsyncLog $Sync "=== Avvio Debloat App UWP (modalita Safe) ==="

foreach ($pattern in $bloatPatterns) {
    if ($Sync.CancelRequested) {
        Write-AsyncLog $Sync "Debloat annullato dall'utente."
        break
    }
    $i++
    $Sync.Status = "Debloat UWP ($i/$($bloatPatterns.Count)): $pattern"

    try {
        $pkgs = Get-AppxPackage -AllUsers -Name $pattern -ErrorAction SilentlyContinue
        foreach ($p in $pkgs) {
            Write-AsyncLog $Sync "Rimozione app: $($p.Name)"
            Remove-AppxPackage -Package $p.PackageFullName -AllUsers -ErrorAction SilentlyContinue
            $removedCount++
        }

        $prov = Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like $pattern }
        foreach ($pr in $prov) {
            Write-AsyncLog $Sync "Rimozione provisioning: $($pr.DisplayName)"
            Remove-AppxProvisionedPackage -Online -PackageName $pr.PackageName -ErrorAction SilentlyContinue | Out-Null
        }
    }
    catch {
        Write-AsyncLog $Sync "Avviso su ${pattern}: $_"
    }

    $Sync.ProgressCurrent = $i
}

$Sync.ResultData = $removedCount
if ($Sync.CancelRequested) {
    $Sync.Status = "Debloat annullato."
}
else {
    $Sync.Status = "Debloat completato ($removedCount app rimosse)."
    Write-AsyncLog $Sync "=== Debloat UWP completato: $removedCount pacchetti rimossi ==="
}
'@)

        Start-AsyncTask -ScriptBlock $sb -InitialStatus "Avvio Debloat App UWP..." -OnComplete {
            param($s)
            if (-not $s.CancelRequested) {
                Show-Msg "Debloat UWP completato! Pacchetti rimossi: $($s.ResultData)." "Debloat Completato"
            }
        }
    })

# Utility: Privacy, Riduzione Telemetria & Stop Pubblicita Start (chiavi di registro sicure)
(Get-Ctrl "BtnPrivacyTweaks").Add_Click({
        $confirmMsg = "Applicare i tweak Privacy & No Ads?`n`n" +
                      "- Stop app sponsorizzate e installazioni silenziose nel menu Start`n" +
                      "- Stop suggerimenti/pubblicita in Esplora File`n" +
                      "- Disabilita risultati web Bing nella ricerca del menu Start`n" +
                      "- Disabilita ID pubblicitario ed esperienze personalizzate`n" +
                      "- Imposta telemetria diagnostica al livello minimo`n`n" +
                      "Nessun servizio critico (Windows Update / Defender / Store) verra disattivato. Continuare?"

        if ((Show-Msg $confirmMsg "Privacy & No Ads" "Question" "YesNo") -ne [System.Windows.MessageBoxResult]::Yes) {
            return
        }

        try {
            $cdmPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
            $cdmKeys = @(
                "SilentInstalledAppsEnabled",
                "SystemPaneSuggestionsEnabled",
                "SoftLandingEnabled",
                "RotatingLockScreenOverlayEnabled",
                "SubscribedContent-338388Enabled",
                "SubscribedContent-338389Enabled",
                "SubscribedContent-353694Enabled",
                "SubscribedContent-353696Enabled",
                "SubscribedContent-310093Enabled"
            )
            foreach ($k in $cdmKeys) {
                Set-RegistryValue -Path $cdmPath -Name $k -Value 0 -Type "DWord"
            }

            # Stop banner/suggerimenti in Esplora File
            Set-RegistryValue -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" `
                              -Name "ShowSyncProviderNotifications" -Value 0 -Type "DWord"

            # Disabilita ricerca Bing nel menu Start
            Set-RegistryValue -Path "HKCU:\Software\Policies\Microsoft\Windows\Explorer" `
                              -Name "DisableSearchBoxSuggestions" -Value 1 -Type "DWord"

            # Disabilita ID pubblicitario ed esperienze personalizzate
            Set-RegistryValue -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo" `
                              -Name "Enabled" -Value 0 -Type "DWord"
            Set-RegistryValue -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy" `
                              -Name "TailoredExperiencesWithDiagnosticDataEnabled" -Value 0 -Type "DWord"

            # Telemetria diagnostica al livello minimo consentito
            Set-RegistryValue -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" `
                              -Name "AllowTelemetry" -Value 0 -Type "DWord"

            Update-TweakButtonStates
            Write-Log "Tweak Privacy & No Ads applicati (Start Ads, Esplora File, Bing Search, Advertising ID, Telemetria)."
            Show-Msg "Tweak Privacy & No Ads applicati con successo!`n(Per la ricerca Bing in Start puo servire riavviare Explorer o la sessione.)" "Privacy & No Ads"
        }
        catch {
            Write-Log "Errore Privacy & No Ads: $_"
            Show-Msg "Errore durante l'applicazione dei tweak Privacy: $_" "Errore" "Error"
        }
    })

# Utility: Report Batteria (powercfg /batteryreport + apertura browser)
(Get-Ctrl "BtnBatteryReport").Add_Click({
        try {
            $battery = Get-CimInstance -ClassName Win32_Battery -ErrorAction SilentlyContinue
            if (-not $battery) {
                Write-Log "Report Batteria: nessuna batteria rilevata (PC fisso)."
                Show-Msg "Nessuna batteria rilevata su questo PC (probabile PC fisso)." "Report Batteria" "Information"
                return
            }

            $reportPath = Join-Path $env:TEMP "battery-report.html"
            Write-Log "Generazione report batteria in corso..."
            $out = (& powercfg /batteryreport /output "$reportPath" 2>&1) -join " "

            if (Test-Path $reportPath) {
                Write-Log "Report batteria generato: $reportPath (apertura nel browser...)"
                Start-Process $reportPath
            }
            else {
                Write-Log "Impossibile generare report batteria: $out"
                Show-Msg "Impossibile generare il report batteria:`n$out" "Errore" "Error"
            }
        }
        catch {
            Write-Log "Errore Report Batteria: $_"
            Show-Msg "Errore durante la generazione del report batteria: $_" "Errore" "Error"
        }
    })

# Utility: Stato Salute Dischi / SMART (Get-PhysicalDisk + StorageReliabilityCounter)
(Get-Ctrl "BtnDiskHealth").Add_Click({
        try {
            Write-Log "=== Controllo Stato Salute Dischi / SMART ==="
            $summaryLines = New-Object System.Collections.Generic.List[string]

            if (Get-Command Get-PhysicalDisk -ErrorAction SilentlyContinue) {
                $disks = Get-PhysicalDisk -ErrorAction Stop
                foreach ($d in $disks) {
                    $sizeGb = [math]::Round($d.Size / 1GB, 0)
                    $extra = ""
                    try {
                        $rel = $d | Get-StorageReliabilityCounter -ErrorAction SilentlyContinue
                        if ($rel) {
                            $parts = @()
                            if ($null -ne $rel.Temperature -and $rel.Temperature -gt 0) { $parts += "Temp: $($rel.Temperature)C" }
                            if ($null -ne $rel.Wear) { $parts += "Usura: $($rel.Wear)%" }
                            if ($null -ne $rel.PowerOnHours -and $rel.PowerOnHours -gt 0) { $parts += "Ore: $($rel.PowerOnHours)h" }
                            if ($null -ne $rel.ReadErrorsTotal -and $rel.ReadErrorsTotal -gt 0) { $parts += "ErrLettura: $($rel.ReadErrorsTotal)" }
                            if ($null -ne $rel.WriteErrorsTotal -and $rel.WriteErrorsTotal -gt 0) { $parts += "ErrScrittura: $($rel.WriteErrorsTotal)" }
                            if ($parts.Count -gt 0) { $extra = " | " + ($parts -join ", ") }
                        }
                    }
                    catch {}

                    $line = "$($d.FriendlyName) [$($d.MediaType)/$($d.BusType), ${sizeGb} GB] -> Stato: $($d.HealthStatus) ($($d.OperationalStatus))$extra"
                    Write-Log $line
                    [void]$summaryLines.Add($line)
                }
            }
            else {
                $drives = Get-CimInstance -ClassName Win32_DiskDrive -ErrorAction Stop
                foreach ($dr in $drives) {
                    $sizeGb = [math]::Round($dr.Size / 1GB, 0)
                    $line = "$($dr.Model) [${sizeGb} GB] -> Stato: $($dr.Status)"
                    Write-Log $line
                    [void]$summaryLines.Add($line)
                }
            }

            if ($summaryLines.Count -gt 0) {
                Show-Msg ($summaryLines -join "`n`n") "Salute Dischi / SMART"
            }
            else {
                Show-Msg "Nessun disco fisico rilevato." "Salute Dischi" "Warning"
            }
        }
        catch {
            Write-Log "Errore controllo dischi: $_"
            Show-Msg "Errore durante il controllo dei dischi: $_" "Errore" "Error"
        }
    })

# Utility: Monitor Temperature & Sensori Live (WPF Dark)
function Show-TemperatureMonitorDialog {
    [xml]$tempXaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Monitor Temperature &amp; Sensori (Live) - RiccardoTool" Height="520" Width="620"
        WindowStartupLocation="CenterOwner" ResizeMode="CanResize" MinHeight="420" MinWidth="520"
        Background="#1E1E1E" Foreground="White">
    <Window.Resources>
        <Style TargetType="Button">
            <Setter Property="Background" Value="#2D2D30"/>
            <Setter Property="Foreground" Value="White"/>
            <Setter Property="FontSize" Value="12.5"/>
            <Setter Property="Padding" Value="10,6"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="BorderBrush" Value="#3E3E42"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="6" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#3E3E42"/>
                                <Setter TargetName="bd" Property="BorderBrush" Value="#4CC9F0"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
    </Window.Resources>

    <Grid Margin="16">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <!-- Header -->
        <DockPanel Grid.Row="0" Margin="0,0,0,10">
            <TextBlock Text="&#x1F321; Temperature &amp; Sensori (Live)" FontSize="19" FontWeight="Bold" Foreground="#4CC9F0" VerticalAlignment="Center"/>
            <TextBlock Name="TxtTempUpdated" Text="Aggiornamento..." FontSize="11.5" Foreground="#888888" HorizontalAlignment="Right" VerticalAlignment="Center"/>
        </DockPanel>

        <!-- Barra Carico CPU & RAM -->
        <Border Grid.Row="1" Background="#252526" BorderBrush="#3E3E42" BorderThickness="1" CornerRadius="8" Padding="12,8" Margin="0,0,0,10">
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="*"/>
                </Grid.ColumnDefinitions>
                <StackPanel Grid.Column="0" Margin="0,0,10,0">
                    <TextBlock Name="TxtCpuLoad" Text="CPU Load: --%" FontSize="12.5" FontWeight="SemiBold" Foreground="#E0E0E0"/>
                    <ProgressBar Name="BarCpuLoad" Height="7" Margin="0,4,0,0" Background="#141414" Foreground="#4CC9F0" Maximum="100" Value="0"/>
                </StackPanel>
                <StackPanel Grid.Column="1" Margin="10,0,0,0">
                    <TextBlock Name="TxtRamLoad" Text="RAM: --" FontSize="12.5" FontWeight="SemiBold" Foreground="#E0E0E0"/>
                    <ProgressBar Name="BarRamLoad" Height="7" Margin="0,4,0,0" Background="#141414" Foreground="#00E676" Maximum="100" Value="0"/>
                </StackPanel>
            </Grid>
        </Border>

        <!-- Lista Sensori Temperatura -->
        <Border Grid.Row="2" Background="#141414" BorderBrush="#3E3E42" BorderThickness="1" CornerRadius="8" Padding="10">
            <ScrollViewer VerticalScrollBarVisibility="Auto">
                <StackPanel Name="TempSensorsPanel"/>
            </ScrollViewer>
        </Border>

        <!-- Azioni -->
        <DockPanel Grid.Row="3" Margin="0,12,0,0">
            <Button Name="BtnLaunchHwInfo" Content="&#x1F4CA; Avvia HWiNFO64 Portable (Sensori CPU/GPU completi)" Background="#1565C0" BorderBrush="#1565C0" FontWeight="SemiBold"
                    ToolTip="Scarica ed esegue in %TEMP% HWiNFO64 Portable (zero installazione, zero .NET richiesto) in modalita solo sensori"/>
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
                <Button Name="BtnTempRefreshNow" Content="&#x1F504; Aggiorna" Margin="0,0,6,0"/>
                <Button Name="BtnTempClose" Content="Chiudi" Width="80"/>
            </StackPanel>
        </DockPanel>
    </Grid>
</Window>
"@

    $tReader = New-Object System.Xml.XmlNodeReader $tempXaml
    $dlg = [Windows.Markup.XamlReader]::Load($tReader)
    $dlg.Owner = $window
    if ($null -ne $window.Icon) { $dlg.Icon = $window.Icon }

    $panelSensors = $dlg.FindName("TempSensorsPanel")
    $txtUpdated   = $dlg.FindName("TxtTempUpdated")
    $txtCpuLoad   = $dlg.FindName("TxtCpuLoad")
    $barCpuLoad   = $dlg.FindName("BarCpuLoad")
    $txtRamLoad   = $dlg.FindName("TxtRamLoad")
    $barRamLoad   = $dlg.FindName("BarRamLoad")

    $bc = [System.Windows.Media.BrushConverter]::new()
    $brGreen  = $bc.ConvertFromString("#00E676")
    $brYellow = $bc.ConvertFromString("#FFB300")
    $brRed    = $bc.ConvertFromString("#FF5252")
    $brCyan   = $bc.ConvertFromString("#4CC9F0")
    $brGray   = $bc.ConvertFromString("#AAAAAA")
    $brCard   = $bc.ConvertFromString("#252526")
    $brBorder = $bc.ConvertFromString("#3E3E42")

    $addHeader = {
        param([string]$Title)
        $tb = New-Object System.Windows.Controls.TextBlock
        $tb.Text = $Title
        $tb.Foreground = $brCyan
        $tb.FontSize = 11.5
        $tb.FontWeight = "Bold"
        $tb.Margin = New-Object System.Windows.Thickness(2, 8, 2, 4)
        $panelSensors.Children.Add($tb) | Out-Null
    }

    $addSensorRow = {
        param([string]$Name, [double]$TempC, [string]$Extra = "")
        $border = New-Object System.Windows.Controls.Border
        $border.Background = $brCard
        $border.BorderBrush = $brBorder
        $border.BorderThickness = New-Object System.Windows.Thickness(1)
        $border.CornerRadius = New-Object System.Windows.CornerRadius(6)
        $border.Padding = New-Object System.Windows.Thickness(10, 6, 10, 6)
        $border.Margin = New-Object System.Windows.Thickness(0, 2, 0, 3)

        $dp = New-Object System.Windows.Controls.DockPanel
        $tempTb = New-Object System.Windows.Controls.TextBlock
        $tempTb.Text = "$([math]::Round($TempC, 1)) °C"
        $tempTb.FontFamily = New-Object System.Windows.Media.FontFamily("Consolas")
        $tempTb.FontSize = 15
        $tempTb.FontWeight = "Bold"
        $tempTb.VerticalAlignment = "Center"
        $tempTb.Foreground = if ($TempC -ge 80) { $brRed } elseif ($TempC -ge 60) { $brYellow } else { $brGreen }
        [System.Windows.Controls.DockPanel]::SetDock($tempTb, "Right")

        $infoSp = New-Object System.Windows.Controls.StackPanel
        $nameTb = New-Object System.Windows.Controls.TextBlock
        $nameTb.Text = $Name
        $nameTb.Foreground = [System.Windows.Media.Brushes]::White
        $nameTb.FontSize = 13
        $nameTb.FontWeight = "SemiBold"
        $infoSp.Children.Add($nameTb) | Out-Null

        if (-not [string]::IsNullOrWhiteSpace($Extra)) {
            $extTb = New-Object System.Windows.Controls.TextBlock
            $extTb.Text = $Extra
            $extTb.Foreground = $brGray
            $extTb.FontSize = 11.5
            $infoSp.Children.Add($extTb) | Out-Null
        }

        $dp.Children.Add($tempTb) | Out-Null
        $dp.Children.Add($infoSp) | Out-Null
        $border.Child = $dp
        $panelSensors.Children.Add($border) | Out-Null
    }

    $addInfoNote = {
        param([string]$Text)
        $tb = New-Object System.Windows.Controls.TextBlock
        $tb.Text = $Text
        $tb.Foreground = $brGray
        $tb.FontSize = 12
        $tb.TextWrapping = "Wrap"
        $tb.Margin = New-Object System.Windows.Thickness(4, 2, 4, 6)
        $panelSensors.Children.Add($tb) | Out-Null
    }

    $refreshTemps = {
        $panelSensors.Children.Clear()
        $txtUpdated.Text = "Aggiornato alle $((Get-Date).ToString('HH:mm:ss'))"

        # Carico CPU & RAM
        try {
            $cpuPct = [int]((Get-CimInstance Win32_Processor -ErrorAction Stop | Measure-Object -Property LoadPercentage -Average).Average)
            $txtCpuLoad.Text = "CPU Load: $cpuPct%"
            $barCpuLoad.Value = [math]::Min(100, [math]::Max(0, $cpuPct))
        } catch {}

        try {
            $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
            $totGb  = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
            $freeGb = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
            $usedGb = [math]::Round($totGb - $freeGb, 1)
            $ramPct = if ($totGb -gt 0) { [int][math]::Round(($usedGb / $totGb) * 100) } else { 0 }
            $txtRamLoad.Text = "RAM: $usedGb / $totGb GB ($ramPct%)"
            $barRamLoad.Value = $ramPct
        } catch {}

        # 1. GPU NVIDIA (via nvidia-smi)
        $nvSmi = Get-Command nvidia-smi.exe -ErrorAction SilentlyContinue
        if (-not $nvSmi -and (Test-Path "C:\Windows\System32\nvidia-smi.exe")) { $nvSmi = "C:\Windows\System32\nvidia-smi.exe" }
        if ($nvSmi) {
            try {
                $nvOut = & nvidia-smi.exe --query-gpu=name,temperature.gpu,fan.speed,utilization.gpu,memory.used,memory.total --format=csv,noheader,nounits 2>$null
                if ($nvOut) {
                    & $addHeader "GPU NVIDIA"
                    foreach ($line in @($nvOut)) {
                        $p = $line -split ','
                        if ($p.Count -ge 2 -and ($p[1].Trim() -match '^\d+(\.\d+)?$')) {
                            $gName = $p[0].Trim()
                            $gTemp = [double]$p[1].Trim()
                            $gFan  = if ($p.Count -ge 3 -and $p[2].Trim() -match '^\d+') { "Ventola: $($p[2].Trim())%" } else { "" }
                            $gLoad = if ($p.Count -ge 4 -and $p[3].Trim() -match '^\d+') { "Carico: $($p[3].Trim())%" } else { "" }
                            $gVram = if ($p.Count -ge 6 -and $p[4].Trim() -match '^\d+') { "VRAM: $($p[4].Trim())/$($p[5].Trim()) MB" } else { "" }
                            $ext   = (@($gLoad, $gFan, $gVram) | Where-Object { $_ }) -join "  |  "
                            & $addSensorRow $gName $gTemp $ext
                        }
                    }
                }
            } catch {}
        }

        # 2. Dischi SSD / NVMe / HDD (SMART nativo Windows)
        if (Get-Command Get-PhysicalDisk -ErrorAction SilentlyContinue) {
            $diskItems = @()
            try {
                foreach ($d in (Get-PhysicalDisk -ErrorAction SilentlyContinue)) {
                    $rel = $d | Get-StorageReliabilityCounter -ErrorAction SilentlyContinue
                    if ($rel -and $null -ne $rel.Temperature -and $rel.Temperature -gt 0 -and $rel.Temperature -lt 150) {
                        $extParts = @("$($d.MediaType)/$($d.BusType)", "Salute: $($d.HealthStatus)")
                        if ($null -ne $rel.TemperatureMax -and $rel.TemperatureMax -gt 0) { $extParts += "Max: $($rel.TemperatureMax) °C" }
                        if ($null -ne $rel.Wear) { $extParts += "Usura: $($rel.Wear)%" }
                        $diskItems += [PSCustomObject]@{ Name = $d.FriendlyName; Temp = [double]$rel.Temperature; Extra = ($extParts -join "  |  ") }
                    }
                }
            } catch {}
            if ($diskItems.Count -gt 0) {
                & $addHeader "DISCHI (NVMe / SSD / HDD)"
                foreach ($di in $diskItems) { & $addSensorRow $di.Name $di.Temp $di.Extra }
            }
        }

        # 3. Zone Termiche ACPI / CPU (esposte dal BIOS su portatili e molte schede madri)
        $acpiItems = @()
        try {
            $zones = Get-CimInstance -Namespace "root\WMI" -ClassName "MSAcpi_ThermalZoneTemperature" -ErrorAction Stop
            $idx = 0
            foreach ($z in @($zones)) {
                if ($z.CurrentTemperature -gt 2732) {
                    $idx++
                    $c = [math]::Round(($z.CurrentTemperature / 10.0) - 273.15, 1)
                    if ($c -gt 5 -and $c -lt 130) {
                        $zName = if ($z.InstanceName) { "Zona Termica ACPI #$idx ($($z.InstanceName -replace '_0$',''))" } else { "Zona Termica ACPI #$idx" }
                        $acpiItems += [PSCustomObject]@{ Name = $zName; Temp = $c }
                    }
                }
            }
        } catch {}

        & $addHeader "CPU / ZONE TERMICHE SISTEMA (ACPI)"
        if ($acpiItems.Count -gt 0) {
            foreach ($a in $acpiItems) { & $addSensorRow $a.Name $a.Temp "Sensore BIOS/ACPI nativo" }
        }
        else {
            & $addInfoNote "Questa scheda madre non espone i sensori CPU tramite Windows ACPI/WMI (comune su molti PC fissi Ryzen/Intel). Per temperature CPU per-core usa HWiNFO64 Portable qui sotto (zero installazione, zero .NET)."
        }
    }

    & $refreshTemps

    $tempTimer = New-Object System.Windows.Threading.DispatcherTimer
    $tempTimer.Interval = [TimeSpan]::FromSeconds(2)
    $tempTimer.Add_Tick({ & $refreshTemps })
    $tempTimer.Start()

    $dlg.FindName("BtnTempRefreshNow").Add_Click({ & $refreshTemps })
    $dlg.FindName("BtnTempClose").Add_Click({ $dlg.Close() })
    $dlg.FindName("BtnLaunchHwInfo").Add_Click({
        $hwDir = Join-Path $env:TEMP "HWiNFO64_Portable"
        $existingExe = $null
        if (Test-Path $hwDir) {
            $existingExe = (Get-ChildItem -Path $hwDir -Filter "HWiNFO64.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1).FullName
        }
        if (-not $existingExe) {
            $existingExe = @("C:\Program Files\HWiNFO64\HWiNFO64.exe", "C:\Program Files (x86)\HWiNFO64\HWiNFO64.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
        }
        if ($existingExe) {
            Start-Process $existingExe
            Write-Log "HWiNFO64 Portable avviato: $existingExe"
            return
        }

        $dlg.Close()
        $hwSb = [scriptblock]::Create(@'
param($Sync, $DestDir)
Write-AsyncLog $Sync "Download HWiNFO64 Portable (zero installazione, zero .NET)..."
$Sync.Status = "Download HWiNFO64 Portable..."
try {
    [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
    $headers = @{ "User-Agent" = "Mozilla/5.0 (Windows NT 10.0; Win64; x64)" }

    # Recupera l'URL aggiornato del pacchetto Portable ZIP (manifest Scoop Extras) con fallback diretto sac.sk
    $zipUrl = $null
    try {
        $manifest = Invoke-RestMethod -Uri "https://raw.githubusercontent.com/ScoopInstaller/Extras/master/bucket/hwinfo.json" -Headers $headers -TimeoutSec 10 -ErrorAction Stop
        if ($manifest.url) {
            $zipUrl = if ($manifest.url -is [array]) { $manifest.url[0] } else { [string]$manifest.url }
        }
        elseif ($manifest.architecture -and $manifest.architecture.'64bit' -and $manifest.architecture.'64bit'.url) {
            $u = $manifest.architecture.'64bit'.url
            $zipUrl = if ($u -is [array]) { $u[0] } else { [string]$u }
        }
    }
    catch {}

    if ([string]::IsNullOrWhiteSpace($zipUrl)) {
        $zipUrl = "https://www.sac.sk/download/utildiag/hwi_860.zip"
    }
    # Rimuove eventuali suffissi #/dl.zip di Scoop
    $zipUrl = ($zipUrl -split '#')[0]

    if (-not (Test-Path $DestDir)) { New-Item -Path $DestDir -ItemType Directory -Force | Out-Null }
    $zipPath = Join-Path $DestDir "hwinfo_portable.zip"
    Write-AsyncLog $Sync "Scaricamento da: $zipUrl"
    Invoke-WebRequest -Uri $zipUrl -OutFile $zipPath -Headers $headers -UseBasicParsing -ErrorAction Stop

    Write-AsyncLog $Sync "Estrazione in $DestDir..."
    Expand-Archive -Path $zipPath -DestinationPath $DestDir -Force
    Remove-Item -Path $zipPath -Force -ErrorAction SilentlyContinue

    $exe = Get-ChildItem -Path $DestDir -Filter "HWiNFO64.exe" -Recurse | Select-Object -First 1
    if (-not $exe) { throw "HWiNFO64.exe non trovato nell'archivio estratto." }

    $Sync["ResultData"] = @{ Exe = $exe.FullName; Err = $null }
    $Sync.Status = "HWiNFO64 Portable pronto!"
    Write-AsyncLog $Sync "HWiNFO64 Portable estratto: $($exe.FullName)"
}
catch {
    $Sync["ResultData"] = @{ Exe = $null; Err = $_.Exception.Message }
    $Sync.Status = "Errore download HWiNFO64 Portable."
    Write-AsyncLog $Sync "Errore HWiNFO64 Portable: $_"
}
'@)
        Start-AsyncTask -ScriptBlock $hwSb -Parameters @{ DestDir = $hwDir } -InitialStatus "Download HWiNFO64 Portable..." -Indeterminate $true -OnComplete {
            param($s)
            if (-not $s.CancelRequested -and $null -ne $s["ResultData"]) {
                if ($s["ResultData"]["Exe"] -and (Test-Path $s["ResultData"]["Exe"])) {
                    Start-Process $s["ResultData"]["Exe"]
                    Write-Log "HWiNFO64 Portable avviato (zero installazione)."
                }
                elseif ($s["ResultData"]["Err"]) {
                    Show-Msg "Impossibile scaricare HWiNFO64 Portable:`n$($s['ResultData']['Err'])" "Errore" "Error"
                }
            }
        }
    })

    $dlg.Add_Closed({ $tempTimer.Stop() })
    $null = $dlg.ShowDialog()
}

(Get-Ctrl "BtnTemperatures").Add_Click({ Show-TemperatureMonitorDialog })

# Utility: Reset Rete Completo (asincrono)
(Get-Ctrl "BtnNetReset").Add_Click({
        $confirmMsg = "Eseguire il Reset Rete completo?`n`n" +
                      "Comandi eseguiti:`n" +
                      "- ipconfig /flushdns`n" +
                      "- ipconfig /release & /renew`n" +
                      "- netsh winsock reset`n" +
                      "- netsh int ip reset`n`n" +
                      "La connessione potrebbe interrompersi per qualche secondo. Per completare il reset di Winsock/TCP-IP e consigliato un riavvio. Continuare?"

        if ((Show-Msg $confirmMsg "Reset Rete" "Question" "YesNo") -ne [System.Windows.MessageBoxResult]::Yes) {
            return
        }

        $sb = [scriptblock]::Create(@'
param($Sync)
$cmds = @(
    @{ Label = "Flush DNS";     File = "ipconfig.exe"; Args = "/flushdns" },
    @{ Label = "Release IP";    File = "ipconfig.exe"; Args = "/release" },
    @{ Label = "Renew IP";      File = "ipconfig.exe"; Args = "/renew" },
    @{ Label = "Reset Winsock"; File = "netsh.exe";    Args = "winsock reset" },
    @{ Label = "Reset TCP/IP";  File = "netsh.exe";    Args = "int ip reset" }
)
$Sync.ProgressMax = $cmds.Count
$Sync.ProgressCurrent = 0
$i = 0

Write-AsyncLog $Sync "=== Avvio Reset Rete Completo ==="
foreach ($c in $cmds) {
    if ($Sync.CancelRequested) { Write-AsyncLog $Sync "Reset Rete annullato."; break }
    $i++
    $Sync.Status = "Reset Rete ($i/$($cmds.Count)): $($c.Label)..."
    Write-AsyncLog $Sync "[$i/$($cmds.Count)] $($c.Label)..."
    $null = Invoke-StreamedProcess -Sync $Sync -FileName $c.File -Arguments $c.Args
    $Sync.ProgressCurrent = $i
}

$Sync.Status = if ($Sync.CancelRequested) { "Reset Rete annullato." } else { "Reset Rete completato (riavvio consigliato)." }
Write-AsyncLog $Sync "=== Reset Rete terminato ==="
'@)

        Start-AsyncTask -ScriptBlock $sb -InitialStatus "Avvio Reset Rete..." -OnComplete {
            param($s)
            Update-SystemInfo
            if (-not $s.CancelRequested) {
                Show-Msg "Reset Rete completato! Riavvia il PC per rendere effettivo il reset di Winsock e TCP/IP." "Reset Rete"
            }
        }
    })

# Utility: Esporta Scheda Tecnica PC in HTML sul Desktop
(Get-Ctrl "BtnExportPcReport").Add_Click({
        try {
            Write-Log "Generazione Scheda Tecnica PC in corso..."
            $nowStr = (Get-Date).ToString("dd/MM/yyyy HH:mm")
            $fileStamp = (Get-Date).ToString("yyyyMMdd_HHmm")
            $desktop = [Environment]::GetFolderPath("Desktop")
            $outPath = Join-Path $desktop "SchedaPC_$($env:COMPUTERNAME)_$fileStamp.html"

            $os   = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
            $cs   = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
            $bios = Get-CimInstance Win32_BIOS -ErrorAction SilentlyContinue
            $bb   = Get-CimInstance Win32_BaseBoard -ErrorAction SilentlyContinue
            $cpus = @(Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue)
            $gpus = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue)
            $mems = @(Get-CimInstance Win32_PhysicalMemory -ErrorAction SilentlyContinue)
            $dispVer = (Get-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion" -Name "DisplayVersion" -ErrorAction SilentlyContinue).DisplayVersion

            $esc = { param($s) [System.Net.WebUtility]::HtmlEncode([string]$s) }

            $osName = if ($os) { "$($os.Caption) $(if ($dispVer){"($dispVer)"}) - Build $($os.BuildNumber) ($($os.OSArchitecture))" } else { "N/D" }
            $installDate = if ($os -and $os.InstallDate) { $os.InstallDate.ToString("dd/MM/yyyy") } else { "N/D" }
            $ramTotalGb = if ($cs) { "$([math]::Round($cs.TotalPhysicalMemory / 1GB, 1)) GB" } else { "N/D" }
            $cpuRows = ($cpus | ForEach-Object { "<li>$(& $esc $_.Name) ($($_.NumberOfCores) Core / $($_.NumberOfLogicalProcessors) Thread)</li>" }) -join ""
            $gpuRows = ($gpus | ForEach-Object { "<li>$(& $esc $_.Name) (Driver: $(& $esc $_.DriverVersion))</li>" }) -join ""
            $ramRows = ($mems | ForEach-Object {
                $gb = [math]::Round($_.Capacity / 1GB, 0)
                "<li>Slot $(& $esc $_.DeviceLocator): ${gb} GB @ $($_.Speed) MHz ($(& $esc $_.Manufacturer))</li>"
            }) -join ""

            # Dischi fisici
            $diskRows = ""
            if (Get-Command Get-PhysicalDisk -ErrorAction SilentlyContinue) {
                $diskRows = (Get-PhysicalDisk -ErrorAction SilentlyContinue | ForEach-Object {
                    $gb = [math]::Round($_.Size / 1GB, 0)
                    $badgeColor = if ($_.HealthStatus -eq "Healthy") { "#2e7d32" } else { "#c62828" }
                    "<tr><td>$(& $esc $_.FriendlyName)</td><td>$($_.MediaType) / $($_.BusType)</td><td>${gb} GB</td><td style='color:$badgeColor;font-weight:bold'>$($_.HealthStatus)</td></tr>"
                }) -join ""
            }

            # Volumi
            $volRows = ([System.IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady } | ForEach-Object {
                $free = [math]::Round($_.AvailableFreeSpace / 1GB, 1)
                $tot  = [math]::Round($_.TotalSize / 1GB, 1)
                "<tr><td>$($_.Name) $(& $esc $_.VolumeLabel)</td><td>$($_.DriveFormat)</td><td>$free GB liberi / $tot GB</td></tr>"
            }) -join ""

            # Rete
            $netRows = (Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' } | ForEach-Object {
                $ip = (Get-NetIPAddress -InterfaceIndex $_.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty IPAddress)
                "<tr><td>$(& $esc $_.Name)</td><td>$(& $esc $_.InterfaceDescription)</td><td>$(& $esc $ip)</td><td>$(& $esc $_.MacAddress)</td></tr>"
            }) -join ""

            # BitLocker
            $blText = "Non rilevato"
            if (Get-Command Get-BitLockerVolume -ErrorAction SilentlyContinue) {
                $blText = (Get-BitLockerVolume -ErrorAction SilentlyContinue | ForEach-Object { "$($_.MountPoint) $($_.ProtectionStatus) ($($_.VolumeStatus))" }) -join " | "
            }

            $html = @"
<!DOCTYPE html>
<html lang="it">
<head>
<meta charset="UTF-8">
<title>Scheda Tecnica PC - $(& $esc $env:COMPUTERNAME)</title>
<style>
  body { font-family: 'Segoe UI', Arial, sans-serif; color: #222; background: #f5f6f8; margin: 24px; }
  .card { max-width: 900px; margin: auto; background: #fff; padding: 28px 34px; border-radius: 10px; box-shadow: 0 2px 12px rgba(0,0,0,0.08); }
  h1 { margin: 0 0 4px 0; color: #0d47a1; font-size: 24px; }
  .sub { color: #666; font-size: 13px; margin-bottom: 20px; border-bottom: 2px solid #0d47a1; padding-bottom: 10px; }
  h2 { font-size: 15px; color: #0d47a1; margin: 18px 0 8px 0; text-transform: uppercase; letter-spacing: 0.5px; }
  table { width: 100%; border-collapse: collapse; font-size: 13.5px; margin-bottom: 10px; }
  th, td { text-align: left; padding: 7px 10px; border-bottom: 1px solid #e0e0e0; }
  th { background: #f0f4fa; color: #333; width: 220px; }
  ul { margin: 4px 0 10px 18px; padding: 0; font-size: 13.5px; }
  .footer { margin-top: 22px; font-size: 12px; color: #777; text-align: center; border-top: 1px solid #e0e0e0; padding-top: 10px; }
</style>
</head>
<body>
<div class="card">
  <h1>Scheda Tecnica PC — $(& $esc $env:COMPUTERNAME)</h1>
  <div class="sub">Generata il $nowStr con RiccardoTool V3.2 | ELETTRONET Shop Trieste</div>

  <h2>Sistema &amp; Hardware</h2>
  <table>
    <tr><th>Sistema Operativo</th><td>$(& $esc $osName)</td></tr>
    <tr><th>Data Installazione OS</th><td>$installDate</td></tr>
    <tr><th>Produttore / Modello</th><td>$(& $esc "$($cs.Manufacturer) $($cs.Model)")</td></tr>
    <tr><th>Scheda Madre</th><td>$(& $esc "$($bb.Manufacturer) $($bb.Product)")</td></tr>
    <tr><th>Seriale BIOS / Versione</th><td>$(& $esc "$($bios.SerialNumber) | $($bios.SMBIOSBIOSVersion)")</td></tr>
    <tr><th>RAM Totale</th><td>$ramTotalGb</td></tr>
    <tr><th>Stato BitLocker</th><td>$(& $esc $blText)</td></tr>
  </table>

  <h2>Processore (CPU)</h2><ul>$cpuRows</ul>
  <h2>Scheda Video (GPU)</h2><ul>$gpuRows</ul>
  <h2>Moduli RAM</h2><ul>$ramRows</ul>

  <h2>Dischi Fisici &amp; Salute</h2>
  <table><tr><th>Modello</th><th>Tipo / Bus</th><th>Capacita</th><th>Salute</th></tr>$diskRows</table>

  <h2>Partizioni / Spazio Libero</h2>
  <table><tr><th>Unita</th><th>File System</th><th>Spazio</th></tr>$volRows</table>

  <h2>Schede di Rete Attive</h2>
  <table><tr><th>Nome</th><th>Adattatore</th><th>IPv4</th><th>MAC</th></tr>$netRows</table>

  <div class="footer">ELETTRONET Shop Trieste — Via San Cilino 77, 34128 Trieste — Tel. +39 040.5708544 / +39 040.9896435</div>
</div>
</body>
</html>
"@
            [System.IO.File]::WriteAllText($outPath, $html, [System.Text.Encoding]::UTF8)
            Write-Log "Scheda Tecnica PC esportata: $outPath"
            Start-Process $outPath
        }
        catch {
            Write-Log "Errore esportazione Scheda PC: $_"
            Show-Msg "Errore durante l'esportazione della Scheda PC: $_" "Errore" "Error"
        }
    })

# Utility: Attiva Windows
(Get-Ctrl "BtnActivateWin").Add_Click({
        Write-Log "Avvio script Massgrave in nuova finestra PowerShell..."
        Start-Process powershell -ArgumentList "irm https://get.activated.win | iex"
    })

# Utility: Win11 Taskbar a Sinistra
(Get-Ctrl "BtnTaskbarLeft").Add_Click({
        try {
            Set-RegistryValue -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" `
                              -Name "TaskbarAl" -Value 0 -Type "DWord"
            Restart-Explorer
            Update-TweakButtonStates
            Write-Log "Barra delle applicazioni Win11 spostata a sinistra."
            Show-Msg "Barra delle applicazioni spostata a sinistra."
        }
        catch {
            Write-Log "Errore modifica barra: $_"
            Show-Msg "Errore durante la modifica della barra: $_" "Errore" "Error"
        }
    })

# Utility: Menu Contestuale Classico Windows 11 (tasto destro stile Windows 10, compatibile anche 25H2/26H2)
(Get-Ctrl "BtnClassicMenu").Add_Click({
        try {
            foreach ($clsid in @("{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}", "{51668040-5e31-4023-bbe3-149163bd80f1}")) {
                $ctxKey = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey("Software\Classes\CLSID\$clsid\InprocServer32")
                $ctxKey.SetValue("", "", [Microsoft.Win32.RegistryValueKind]::String)
                $ctxKey.Close()
            }
            Restart-Explorer
            Update-TweakButtonStates
            Write-Log "Menu contestuale classico stile Windows 10 abilitato (doppia chiave 24H2/25H2/26H2 + Explorer riavviato)."
            Show-Msg "Menu contestuale classico (stile Windows 10) abilitato!"
        }
        catch {
            Write-Log "Errore ripristino menu classico: $_"
            Show-Msg "Errore durante il ripristino del menu classico: $_" "Errore" "Error"
        }
    })

# Utility: Mostra Estensioni File e File Nascosti in Esplora File
(Get-Ctrl "BtnShowHiddenExt").Add_Click({
        try {
            $advPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
            Set-RegistryValue -Path $advPath -Name "HideFileExt" -Value 0 -Type "DWord"
            Set-RegistryValue -Path $advPath -Name "Hidden"      -Value 1 -Type "DWord"
            Restart-Explorer
            Update-TweakButtonStates
            Write-Log "Estensioni file e file nascosti abilitati in Esplora File (Explorer riavviato)."
            Show-Msg "Estensioni file e file nascosti attivati in Esplora File."
        }
        catch {
            Write-Log "Errore abilitazione estensioni/nascosti: $_"
            Show-Msg "Errore durante l'impostazione di Esplora File: $_" "Errore" "Error"
        }
    })

# Utility: Info OEM Elettronet
(Get-Ctrl "BtnInfoReg").Add_Click({
        try {
            $oemPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\OEMInformation"
            Set-RegistryValue -Path $oemPath -Name "Manufacturer" -Value "ELETTRONET Shop Trieste" -Type "String"
            Set-RegistryValue -Path $oemPath -Name "Model"        -Value "Pc Elettronet" -Type "String"
            Set-RegistryValue -Path $oemPath -Name "SupportURL"   -Value "http://www.elettronetshop.it" -Type "String"
            Set-RegistryValue -Path $oemPath -Name "SupportHours" -Value "Via San Cilino 77 - 34128 Trieste" -Type "String"
            Set-RegistryValue -Path $oemPath -Name "SupportPhone" -Value "+39 040.5708544 / +39 040.9896435" -Type "String"

            $localLogo = Join-Path $scriptDir "oemlogo.bmp"
            $sysLogo = "C:\Windows\System32\oemlogo.bmp"
            if (Test-Path $localLogo) {
                Copy-Item -Path $localLogo -Destination $sysLogo -Force
            }
            if (Test-Path $sysLogo) {
                Set-RegistryValue -Path $oemPath -Name "Logo" -Value $sysLogo -Type "String"
            }

            Update-TweakButtonStates
            Write-Log "Informazioni OEM Elettronet applicate nel registro."
            Show-Msg "Informazioni OEM Elettronet applicate nel registro."
        }
        catch {
            Write-Log "Errore OEM Info: $_"
            Show-Msg "Errore durante la scrittura OEM Info: $_" "Errore" "Error"
        }
    })

# Utility: DNS Panel Moderno Integrato (nativo PowerShell + WPF, niente .exe esterno)
function Show-DnsPanelDialog {
    [xml]$dnsXaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="DNS Panel Modern - RiccardoTool" Height="560" Width="560"
        WindowStartupLocation="CenterOwner" ResizeMode="NoResize"
        Background="#1E1E1E" Foreground="White">
    <Window.Resources>
        <Style TargetType="Button">
            <Setter Property="Background" Value="#2D2D30"/>
            <Setter Property="Foreground" Value="White"/>
            <Setter Property="FontSize" Value="13"/>
            <Setter Property="Padding" Value="10,8"/>
            <Setter Property="Margin" Value="4"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="BorderBrush" Value="#3E3E42"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="7" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#3A3A3E"/>
                                <Setter TargetName="bd" Property="BorderBrush" Value="#4CC9F0"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#007ACC"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style TargetType="ComboBox">
            <Setter Property="Foreground" Value="White"/>
            <Setter Property="Background" Value="#252526"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ComboBox">
                        <Grid>
                            <ToggleButton x:Name="ToggleButton" Focusable="False" ClickMode="Press"
                                          IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}">
                                <ToggleButton.Template>
                                    <ControlTemplate TargetType="ToggleButton">
                                        <Border x:Name="Border" Background="#252526" BorderBrush="#3E3E42" BorderThickness="1" CornerRadius="6">
                                            <Grid>
                                                <Grid.ColumnDefinitions>
                                                    <ColumnDefinition Width="*"/>
                                                    <ColumnDefinition Width="24"/>
                                                </Grid.ColumnDefinitions>
                                                <Path Grid.Column="1" Data="M 0 0 L 4 4 L 8 0 Z" Fill="#CCCCCC" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                                            </Grid>
                                        </Border>
                                        <ControlTemplate.Triggers>
                                            <Trigger Property="IsMouseOver" Value="True">
                                                <Setter TargetName="Border" Property="BorderBrush" Value="#4CC9F0"/>
                                            </Trigger>
                                        </ControlTemplate.Triggers>
                                    </ControlTemplate>
                                </ToggleButton.Template>
                            </ToggleButton>
                            <ContentPresenter IsHitTestVisible="False" Content="{TemplateBinding SelectionBoxItem}" Margin="9,2,26,2" VerticalAlignment="Center" HorizontalAlignment="Left"/>
                            <Popup Placement="Bottom" IsOpen="{TemplateBinding IsDropDownOpen}" AllowsTransparency="True" Focusable="False" PopupAnimation="Slide">
                                <Grid MinWidth="{TemplateBinding ActualWidth}" MaxHeight="200">
                                    <Border Background="#252526" BorderBrush="#4CC9F0" BorderThickness="1" CornerRadius="6" Margin="0,3,0,0" Padding="2">
                                        <ScrollViewer VerticalScrollBarVisibility="Auto">
                                            <StackPanel IsItemsHost="True"/>
                                        </ScrollViewer>
                                    </Border>
                                </Grid>
                            </Popup>
                        </Grid>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style TargetType="ComboBoxItem">
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Foreground" Value="#E0E0E0"/>
            <Setter Property="Padding" Value="8,5"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ComboBoxItem">
                        <Border x:Name="ib" Background="{TemplateBinding Background}" CornerRadius="4" Padding="{TemplateBinding Padding}" Margin="1">
                            <ContentPresenter VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsHighlighted" Value="True">
                                <Setter TargetName="ib" Property="Background" Value="#007ACC"/>
                                <Setter Property="Foreground" Value="White"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
    </Window.Resources>

    <Grid Margin="16">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <!-- Header -->
        <DockPanel Grid.Row="0" Margin="0,0,0,10">
            <TextBlock Text="&#x1F310; DNS Panel" FontSize="20" FontWeight="Bold" Foreground="#4CC9F0" VerticalAlignment="Center"/>
            <TextBlock Name="DnsFooterLink" Text="by Richy88_" FontSize="12.5" Foreground="#777777" Cursor="Hand"
                       HorizontalAlignment="Right" VerticalAlignment="Bottom" ToolTip="Apri profilo social">
                <TextBlock.Style>
                    <Style TargetType="TextBlock">
                        <Style.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Foreground" Value="#4CC9F0"/>
                                <Setter Property="TextDecorations" Value="Underline"/>
                            </Trigger>
                        </Style.Triggers>
                    </Style>
                </TextBlock.Style>
            </TextBlock>
        </DockPanel>

        <!-- Selezione Scheda di Rete -->
        <DockPanel Grid.Row="1" Margin="0,0,0,8">
            <TextBlock Text="Scheda:" Foreground="#AAAAAA" FontSize="13" VerticalAlignment="Center" Margin="0,0,8,0"/>
            <Button Name="BtnDnsRefresh" DockPanel.Dock="Right" Content="&#x1F504;" ToolTip="Aggiorna schede e DNS attuale" Padding="8,4" Margin="6,0,0,0"/>
            <ComboBox Name="CmbDnsAdapter" Height="30" FontSize="13"/>
        </DockPanel>

        <!-- Stato DNS Attuale -->
        <Border Grid.Row="2" Background="#252526" BorderBrush="#3E3E42" BorderThickness="1" CornerRadius="8" Padding="12,8" Margin="0,0,0,12">
            <StackPanel>
                <TextBlock Text="DNS ATTUALE (IPv4)" FontSize="10.5" FontWeight="Bold" Foreground="#4CC9F0"/>
                <TextBlock Name="TxtCurrentDns" Text="Rilevamento..." FontFamily="Consolas" FontSize="14" Foreground="#00E676" Margin="0,3,0,0" TextWrapping="Wrap"/>
            </StackPanel>
        </Border>

        <!-- Preset DNS -->
        <UniformGrid Grid.Row="3" Columns="2" Margin="0,0,0,10">
            <Button Name="BtnDnsGoogle">
                <StackPanel HorizontalAlignment="Center">
                    <TextBlock Text="&#x1F535; Google DNS" FontWeight="Bold" HorizontalAlignment="Center"/>
                    <TextBlock Text="8.8.8.8  |  8.8.4.4" FontSize="11" Foreground="#AAAAAA" HorizontalAlignment="Center"/>
                </StackPanel>
            </Button>
            <Button Name="BtnDnsCloudflare">
                <StackPanel HorizontalAlignment="Center">
                    <TextBlock Text="&#x26A1; Cloudflare" FontWeight="Bold" HorizontalAlignment="Center"/>
                    <TextBlock Text="1.1.1.1  |  1.0.0.1" FontSize="11" Foreground="#AAAAAA" HorizontalAlignment="Center"/>
                </StackPanel>
            </Button>
            <Button Name="BtnDnsMalware">
                <StackPanel HorizontalAlignment="Center">
                    <TextBlock Text="&#x1F6E1; Anti-Malware" FontWeight="Bold" HorizontalAlignment="Center"/>
                    <TextBlock Text="1.1.1.2  |  1.0.0.2 (CF Security)" FontSize="11" Foreground="#AAAAAA" HorizontalAlignment="Center"/>
                </StackPanel>
            </Button>
            <Button Name="BtnDnsFamily">
                <StackPanel HorizontalAlignment="Center">
                    <TextBlock Text="&#x1F51E; Blocco Siti 18+" FontWeight="Bold" HorizontalAlignment="Center"/>
                    <TextBlock Text="1.1.1.3  |  1.0.0.3 (CF Family)" FontSize="11" Foreground="#AAAAAA" HorizontalAlignment="Center"/>
                </StackPanel>
            </Button>
            <Button Name="BtnDnsAdGuard">
                <StackPanel HorizontalAlignment="Center">
                    <TextBlock Text="&#x1F6AB; AdGuard (No Ads)" FontWeight="Bold" HorizontalAlignment="Center"/>
                    <TextBlock Text="94.140.14.14  |  94.140.15.15" FontSize="11" Foreground="#AAAAAA" HorizontalAlignment="Center"/>
                </StackPanel>
            </Button>
            <Button Name="BtnDnsQuad9">
                <StackPanel HorizontalAlignment="Center">
                    <TextBlock Text="&#x1F512; Quad9 Security" FontWeight="Bold" HorizontalAlignment="Center"/>
                    <TextBlock Text="9.9.9.9  |  149.112.112.112" FontSize="11" Foreground="#AAAAAA" HorizontalAlignment="Center"/>
                </StackPanel>
            </Button>
        </UniformGrid>

        <!-- DNS Personalizzati -->
        <Border Grid.Row="4" Background="#252526" BorderBrush="#3E3E42" BorderThickness="1" CornerRadius="8" Padding="10,8" Margin="0,0,0,10">
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel Grid.Column="0" Margin="0,0,6,0">
                    <TextBlock Text="DNS Primario" FontSize="11" Foreground="#AAAAAA" Margin="2,0,0,2"/>
                    <TextBox Name="TxtCustomDns1" Height="26" Padding="6,3" Background="#1E1E1E" Foreground="White" CaretBrush="White" BorderBrush="#3E3E42" FontFamily="Consolas"/>
                </StackPanel>
                <StackPanel Grid.Column="1" Margin="0,0,6,0">
                    <TextBlock Text="DNS Secondario" FontSize="11" Foreground="#AAAAAA" Margin="2,0,0,2"/>
                    <TextBox Name="TxtCustomDns2" Height="26" Padding="6,3" Background="#1E1E1E" Foreground="White" CaretBrush="White" BorderBrush="#3E3E42" FontFamily="Consolas"/>
                </StackPanel>
                <Button Name="BtnDnsApplyCustom" Grid.Column="2" Content="Applica" VerticalAlignment="Bottom" Height="28" Padding="12,2" Margin="0" Background="#007ACC" BorderBrush="#007ACC" FontWeight="SemiBold"/>
            </Grid>
        </Border>

        <!-- Azioni Finali -->
        <Grid Grid.Row="5">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <Button Name="BtnDnsDefault" Grid.Column="0" Content="&#x21BA; Ripristina Predefinito (DHCP)" Background="#2E7D32" BorderBrush="#2E7D32" FontWeight="Bold" Margin="0,0,6,0"/>
            <Button Name="BtnDnsFlush" Grid.Column="1" Content="&#x1F9F9; Flush DNS" Margin="0,0,6,0"/>
            <Button Name="BtnDnsClose" Grid.Column="2" Content="Chiudi" Width="80" Margin="0"/>
        </Grid>
    </Grid>
</Window>
"@

    $dReader = New-Object System.Xml.XmlNodeReader $dnsXaml
    $dlg = [Windows.Markup.XamlReader]::Load($dReader)
    $dlg.Owner = $window
    if ($null -ne $window.Icon) { $dlg.Icon = $window.Icon }
    $dlg.FindName("DnsFooterLink").Add_MouseLeftButtonDown({ Start-Process "https://e-z.bio/richy88" })

    $cmbAdap = $dlg.FindName("CmbDnsAdapter")
    $txtCur  = $dlg.FindName("TxtCurrentDns")
    $txtC1   = $dlg.FindName("TxtCustomDns1")
    $txtC2   = $dlg.FindName("TxtCustomDns2")

    $loadAdapters = {
        $cmbAdap.Items.Clear()
        $adapters = @(Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' -and $_.InterfaceDescription -notmatch 'Loopback' })
        if ($adapters.Count -gt 1) {
            $allItem = New-Object System.Windows.Controls.ComboBoxItem
            $allItem.Content = "Tutte le schede attive ($($adapters.Count))"
            $allItem.Tag = "__ALL__"
            $cmbAdap.Items.Add($allItem) | Out-Null
        }
        foreach ($a in $adapters) {
            $item = New-Object System.Windows.Controls.ComboBoxItem
            $item.Content = "$($a.Name)  ($($a.InterfaceDescription))"
            $item.Tag = $a.Name
            $cmbAdap.Items.Add($item) | Out-Null
        }
        if ($cmbAdap.Items.Count -gt 0) {
            $cmbAdap.SelectedIndex = if ($adapters.Count -gt 1) { 1 } else { 0 }
        }
    }

    $refreshCurrentDns = {
        if ($null -eq $cmbAdap.SelectedItem) {
            $txtCur.Text = "Nessuna scheda di rete attiva rilevata."
            return
        }
        $selTag = [string]$cmbAdap.SelectedItem.Tag
        $targetNames = if ($selTag -eq "__ALL__") {
            @(Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' -and $_.InterfaceDescription -notmatch 'Loopback' } | ForEach-Object { $_.Name })
        }
        else { @($selTag) }

        $lines = @()
        foreach ($name in $targetNames) {
            $dns = Get-DnsClientServerAddress -InterfaceAlias $name -AddressFamily IPv4 -ErrorAction SilentlyContinue
            $addrs = @($dns.ServerAddresses)
            $val = if ($addrs.Count -gt 0) { $addrs -join ", " } else { "Automatico (DHCP)" }
            $lines += if ($targetNames.Count -gt 1) { "${name}: $val" } else { $val }
        }
        $txtCur.Text = if ($lines.Count -gt 0) { $lines -join "  |  " } else { "Automatico (DHCP)" }
    }

    $applyDns = {
        param([string]$Label, [string[]]$Servers, [switch]$Reset)
        if ($null -eq $cmbAdap.SelectedItem) {
            Show-Msg "Nessuna scheda di rete attiva selezionata." "Errore" "Error"
            return
        }
        $selTag = [string]$cmbAdap.SelectedItem.Tag
        $targetNames = if ($selTag -eq "__ALL__") {
            @(Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' -and $_.InterfaceDescription -notmatch 'Loopback' } | ForEach-Object { $_.Name })
        }
        else { @($selTag) }

        try {
            foreach ($name in $targetNames) {
                if ($Reset) {
                    Set-DnsClientServerAddress -InterfaceAlias $name -ResetServerAddresses -ErrorAction Stop
                }
                else {
                    Set-DnsClientServerAddress -InterfaceAlias $name -ServerAddresses $Servers -ErrorAction Stop
                }
            }
            Clear-DnsClientCache -ErrorAction SilentlyContinue
            & $refreshCurrentDns
            $desc = if ($Reset) { "Predefinito (DHCP)" } else { "$Label ($($Servers -join ', '))" }
            Write-Log "DNS Panel -> Impostato $desc su: $($targetNames -join ', ') + Flush DNS."
        }
        catch {
            Write-Log "Errore DNS Panel: $_"
            Show-Msg "Errore durante l'impostazione DNS: $_" "Errore" "Error"
        }
    }

    & $loadAdapters
    & $refreshCurrentDns

    $cmbAdap.Add_SelectionChanged({ & $refreshCurrentDns })
    $dlg.FindName("BtnDnsRefresh").Add_Click({ & $loadAdapters; & $refreshCurrentDns })
    $dlg.FindName("BtnDnsGoogle").Add_Click({ & $applyDns "Google DNS" @("8.8.8.8", "8.8.4.4") })
    $dlg.FindName("BtnDnsCloudflare").Add_Click({ & $applyDns "Cloudflare" @("1.1.1.1", "1.0.0.1") })
    $dlg.FindName("BtnDnsMalware").Add_Click({ & $applyDns "Cloudflare Anti-Malware" @("1.1.1.2", "1.0.0.2") })
    $dlg.FindName("BtnDnsFamily").Add_Click({ & $applyDns "Cloudflare Blocco 18+" @("1.1.1.3", "1.0.0.3") })
    $dlg.FindName("BtnDnsAdGuard").Add_Click({ & $applyDns "AdGuard No Ads" @("94.140.14.14", "94.140.15.15") })
    $dlg.FindName("BtnDnsQuad9").Add_Click({ & $applyDns "Quad9 Security" @("9.9.9.9", "149.112.112.112") })
    $dlg.FindName("BtnDnsDefault").Add_Click({ & $applyDns "Predefinito" @() -Reset })
    $dlg.FindName("BtnDnsFlush").Add_Click({
        Clear-DnsClientCache -ErrorAction SilentlyContinue
        Write-Log "DNS Panel -> Cache DNS svuotata (Flush DNS)."
        Show-Msg "Cache DNS svuotata!" "Flush DNS"
    })
    $dlg.FindName("BtnDnsApplyCustom").Add_Click({
        $d1 = $txtC1.Text.Trim()
        $d2 = $txtC2.Text.Trim()
        $ipObj = $null
        if (-not [System.Net.IPAddress]::TryParse($d1, [ref]$ipObj)) {
            Show-Msg "Inserisci un indirizzo IPv4 valido per il DNS Primario (es. 1.1.1.1)." "IP non valido" "Warning"
            return
        }
        $list = @($d1)
        if (-not [string]::IsNullOrWhiteSpace($d2)) {
            if (-not [System.Net.IPAddress]::TryParse($d2, [ref]$ipObj)) {
                Show-Msg "Indirizzo IPv4 non valido per il DNS Secondario." "IP non valido" "Warning"
                return
            }
            $list += $d2
        }
        & $applyDns "Custom" $list
    })
    $dlg.FindName("BtnDnsClose").Add_Click({ $dlg.Close() })

    $null = $dlg.ShowDialog()
}

(Get-Ctrl "BtnDnsPanel").Add_Click({ Show-DnsPanelDialog })

# Utility: Disattiva BitLocker (se attivo sui dischi fissi)
(Get-Ctrl "BtnDisableBitLocker").Add_Click({
        try {
            $disabledDrives = @()
            $alreadyDecrypting = @()

            if (Get-Command Get-BitLockerVolume -ErrorAction SilentlyContinue) {
                $vols = Get-BitLockerVolume -ErrorAction Stop
                foreach ($v in $vols) {
                    if ($v.VolumeStatus -eq "DecryptionInProgress") {
                        $alreadyDecrypting += "$($v.MountPoint) ($($v.EncryptionPercentage)%)"
                    }
                    elseif ($v.ProtectionStatus -ne "Off" -or $v.VolumeStatus -in @("FullyEncrypted", "EncryptionInProgress")) {
                        Write-Log "BitLocker attivo su $($v.MountPoint) ($($v.VolumeStatus)): avvio decrittografia..."
                        Disable-BitLocker -MountPoint $v.MountPoint -ErrorAction Stop | Out-Null
                        $disabledDrives += $v.MountPoint
                    }
                }
            }
            elseif (Get-Command manage-bde.exe -ErrorAction SilentlyContinue) {
                $fixedDrives = [System.IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady }
                foreach ($d in $fixedDrives) {
                    $letter = $d.Name.TrimEnd('\')
                    $st = (& manage-bde.exe -status $letter 2>&1) -join "`n"
                    if ($st -match '(?i)(Decryption in Progress|Decrittografia in corso)') {
                        $alreadyDecrypting += $letter
                    }
                    elseif ($st -match '(?i)(Protection On|Protezione attiva|Encryption in Progress|Crittografia in corso|Fully Encrypted|Completamente crittografato|Used Space Only Encrypted)') {
                        Write-Log "BitLocker rilevato su ${letter}: avvio decrittografia via manage-bde..."
                        & manage-bde.exe -off $letter 2>&1 | Out-Null
                        $disabledDrives += $letter
                    }
                }
            }
            else {
                Show-Msg "Strumenti BitLocker non disponibili su questa edizione di Windows." "Avviso" "Warning"
                return
            }

            Update-TweakButtonStates
            if ($disabledDrives.Count -gt 0) {
                $msg = "Decrittografia BitLocker avviata su: $($disabledDrives -join ', ').`nL'operazione prosegue in background su Windows."
                Write-Log $msg
                Show-Msg $msg "BitLocker Disattivato"
            }
            elseif ($alreadyDecrypting.Count -gt 0) {
                $msg = "Decrittografia BitLocker gia in corso su: $($alreadyDecrypting -join ', ')."
                Write-Log $msg
                Show-Msg $msg "BitLocker"
            }
            else {
                Write-Log "BitLocker non risulta attivo su nessun disco fisso."
                Show-Msg "BitLocker non e attivo su nessun disco." "BitLocker"
            }
        }
        catch {
            Write-Log "Errore controllo/disattivazione BitLocker: $_"
            Show-Msg "Errore durante la disattivazione di BitLocker: $_" "Errore" "Error"
        }
    })

(Get-Ctrl "BtnNetplwiz").Add_Click({ Start-Process "netplwiz" })
(Get-Ctrl "BtnOpenCmd").Add_Click({ Start-Process "cmd.exe" })

$clearLogsAction = {
    $logConsole.Clear()
    Clear-Host
    Write-Log "Console pulita."
}
(Get-Ctrl "BtnClearConsole").Add_Click($clearLogsAction)
(Get-Ctrl "BtnClearLog").Add_Click($clearLogsAction)

(Get-Ctrl "BtnSaveLog").Add_Click({
        if ([string]::IsNullOrWhiteSpace($logConsole.Text)) {
            Show-Msg "La console e vuota, niente da salvare." "Salva Log" "Information"
            return
        }
        try {
            $stamp = (Get-Date).ToString("yyyyMMdd_HHmmss")
            $desktop = [Environment]::GetFolderPath("Desktop")
            $logPath = Join-Path $desktop "RiccardoTool_Log_$stamp.txt"
            [System.IO.File]::WriteAllText($logPath, $logConsole.Text, [System.Text.Encoding]::UTF8)
            Write-Log "Log salvato in: $logPath"
            Show-Msg "Log salvato sul Desktop:`n$logPath" "Log Salvato"
        }
        catch {
            Show-Msg "Errore durante il salvataggio del log: $_" "Errore" "Error"
        }
    })

# Controllo silenzioso aggiornamenti su GitHub (non bloccante, Runspace separato)
function Start-UpdateCheckAsync {
    try {
        $updRs = [runspacefactory]::CreateRunspace()
        $updRs.ApartmentState = "MTA"
        $updRs.Open()
        $updPs = [powershell]::Create()
        $updPs.Runspace = $updRs
        [void]$updPs.AddScript({
            param($Sync, $CurrentVersion, $RepoBaseUrl)
            try {
                [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
                $resp = Invoke-WebRequest -Uri "$RepoBaseUrl/RiccardoTool.ps1?r=$(Get-Random)" -UseBasicParsing -TimeoutSec 4 -ErrorAction Stop
                $head = $resp.Content.Substring(0, [math]::Min(600, $resp.Content.Length))
                $remoteVer = $null
                if ($head -match '\$appVersion\s*=\s*"(\d+\.\d+)"') {
                    $remoteVer = $Matches[1]
                }
                elseif ($head -match 'RiccardoTool Modern V(\d+\.\d+)') {
                    $remoteVer = $Matches[1]
                }
                if ($remoteVer -and ([version]$remoteVer -gt [version]$CurrentVersion)) {
                    $ts = (Get-Date).ToString("HH:mm:ss")
                    $Sync.LogQueue.Enqueue("[$ts] [UPDATE] Nuova versione disponibile su GitHub: V$remoteVer (attuale: V$CurrentVersion)! Scaricala da github.com/RC8Dev/WinTools.")
                }
            }
            catch {}
        })
        [void]$updPs.AddParameter("Sync", $sync)
        [void]$updPs.AddParameter("CurrentVersion", $appVersion)
        [void]$updPs.AddParameter("RepoBaseUrl", $repoBaseUrl)
        $script:updCheckHandle = $updPs.BeginInvoke()
        $script:updCheckPs = $updPs
        $script:updCheckRs = $updRs
    }
    catch {}
}

# Spegnimento
(Get-Ctrl "BtnExit").Add_Click({ $window.Close() })
(Get-Ctrl "BtnRestart").Add_Click({
        if ((Show-Msg "Riavviare ora?" "Conferma" "Question" "YesNo") -eq [System.Windows.MessageBoxResult]::Yes) {
            Restart-Computer -Force
        }
    })
(Get-Ctrl "BtnShutdown").Add_Click({
        if ((Show-Msg "Spegnere ora?" "Conferma" "Question" "YesNo") -eq [System.Windows.MessageBoxResult]::Yes) {
            Stop-Computer -Force
        }
    })

# Footer
(Get-Ctrl "FooterLink").Add_MouseLeftButtonDown({
        Start-Process "https://e-z.bio/richy88"
    })

# Popola barra info sistema, stato pulsanti verdi, messaggio di benvenuto e avvia check aggiornamenti silenzioso
Update-SystemInfo
Update-TweakButtonStates
Write-Log "RiccardoTool V$appVersion pronto. Catalogo caricato: $($catalog.packages.Count) pacchetti (v$($catalog.version))."
Write-Log "Motori rilevati -> Chocolatey: $(if ($hasChoco) {'OK'} else {'Installazione su richiesta'}) | Winget: $(if ($hasWinget) {'OK'} else {'Non trovato'})."
Start-UpdateCheckAsync

# Chiusura pulita
$window.Add_Closed({
    $uiTimer.Stop()
    $sync.CancelRequested = $true
    try {
        if ($null -ne $sync.CurrentProcess -and -not $sync.CurrentProcess.HasExited) {
            $sync.CurrentProcess.Kill()
        }
    }
    catch {}
    try {
        if ($null -ne $script:updCheckPs) { $script:updCheckPs.Dispose() }
        if ($null -ne $script:updCheckRs) { $script:updCheckRs.Close(); $script:updCheckRs.Dispose() }
    }
    catch {}
    [System.Windows.Threading.Dispatcher]::CurrentDispatcher.InvokeShutdown()
})

# --- 9. Adattamento automatico allo schermo & Avvio ---
$workArea = [System.Windows.SystemParameters]::WorkArea
if ($window.Width -gt ($workArea.Width - 20)) {
    $window.Width = [math]::Max($window.MinWidth, $workArea.Width - 20)
}
if ($window.Height -gt ($workArea.Height - 20)) {
    $window.Height = [math]::Max($window.MinHeight, $workArea.Height - 20)
}

$window.Show()
[System.Windows.Threading.Dispatcher]::Run()
