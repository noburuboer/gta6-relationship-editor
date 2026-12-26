<#
Easy Setup for a noburu GTA VI mod (No Relationship or Relationship Editor). setup.json beside this file names the mod.

What it does, in order:
  1. Finds your GTA VI runner (the 60+ runners VISE supports: VODKA, LarpCity / CNF-Larp, Larp-AMD, VIctory-Bogdy,
     GIMZZY, ReVive, DarlingLucia, Clancy, JustCity, ...), wherever your launcher keeps it (VODKA, AmericasLauncher,
     VIctory-Bogdy, Ignition, XSEmu, VILauncher, ViceLauncher, ...), or a VISE for Kelvaroq hook folder (Kelvaroq, Coroq), or lets you
     pick the folder.
  2. Installs or updates VISE, the mod loader (not for Kelvaroq, whose VISE hook has a bundle of its own). It reads the newest release's SHA256SUMS.txt from
     github.com/letilav0/VISE, downloads that release's Windows runner bundle, checks its SHA-256 against the list
     and runs VISE's own installer for the folder (Install-VISE.cmd /install "<folder>").
  3. Copies the mod's script into the folder's scripts\ (the newest release of the mod when setup.json names its
     repository and that release is newer than this one).

It changes nothing outside the chosen runner folder and %TEMP%, and needs no administrator rights.

  Install <Mod>.cmd                          asks which runner, then installs (drop a folder on it to skip asking)
  Uninstall <Mod>.cmd                        removes the mod; VISE stays
  setup.ps1 -List                            lists the runners it finds
  setup.ps1 -DryRun                          shows what it would do and changes nothing
  setup.ps1 -ViseBundle "<zip>"              uses a VISE runner bundle you downloaded yourself
  setup.ps1 "<folder or exe>" -Yes           no questions (for launchers)
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)][string]$Target = '',
    [string]$ViseBundle = '',
    [switch]$Uninstall,
    [switch]$List,
    [switch]$DryRun,
    [switch]$Yes
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }

$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
$Mod = Get-Content -LiteralPath (Join-Path $Here 'setup.json') -Raw | ConvertFrom-Json
$LogFile = Join-Path $Here 'setup.log'
$Work = Join-Path ([System.IO.Path]::GetTempPath()) 'noburu-gta6-mods-setup'
$ViseLatest = 'https://github.com/letilav0/VISE/releases/latest/download/'

# The runners VISE supports, by their exe names: the list of VISE 1.0.1's own installer (Install-VISE.cmd), without its
# legend*.exe (other games match it) and coroq*.exe (Coroq loads VISE as a script hook, see $KelvaroqHook).
$RunnerExes = @('larp*.exe', 'cnf-larp*.exe', 'aura*.exe', 'scarlett*.exe', 'thanos*.exe', 'kittygasm*.exe', 'dilih*.exe',
    'jaxe*.exe', 'sousa*.exe', 'vodka*.exe', 'gimzzy*.exe', 'gimmzy*.exe', 'minixs*.exe', 'minivi*.exe', 'darner*.exe',
    'victory*.exe', 'oceandrive*.exe', 'revictory*.exe', 'nvictory*.exe', 'bandaid.exe', 'clancy.exe', 'ctavi.exe',
    'darlinglucia.exe', 'fatality.exe', 'flint-vi*.exe', 'justcity.exe', 'kestrel-next.exe', 'kovak.exe', 'leila.exe',
    'leonida.exe', 'palmline.exe', 'pengvin*.exe', 'port.exe', 'ravana.exe', 'revive-runtime.exe', 'sixmoon.exe',
    'vivid.exe', 'xcl.exe', 'whiskey.exe', 'vice-tay.exe', 'vesper*.exe', 'foxhound.exe', 'ditto.exe', 'xmem.exe',
    'xmem-win.exe', 'vice.exe', 'cointosser*.exe', 'lmb*.exe', 'cnf*.exe', 'inevitable*.exe', 'fidelity-hustler*.exe',
    'hustler*.exe', 'vibox.exe', 'vibox-*.exe', 'yotikz.exe', 'yotikz-*.exe', 'dagorhir*.exe', 'off-record.exe',
    'ghostx-engine.exe', 'shadder-v10-engine.exe', 'vcrr*.exe', 'jhx.exe', 'legend-fac.exe', 'viking-engine.exe',
    'sludgemu.exe', 'jbox.exe', 'leonida larp city.exe')
# Exes beside a runner that are not one: launchers, installers, updaters, tools (VISE's list too, by name without .exe).
$NotRunner = @('*setup*', '*install*', 'unins*', '*crash*', '*updat*', '*launcher*', '*helper*', 'vc_redist*',
    'build-script-*', 'game_*', 'gta6', 'gtavi', 'ignition', 'xsemu', 'revive', 'larpgpufixer', 'dxc', 'cargo', 'rustc',
    'shadermaker*', 'packtool*', '*trainer*', 'probe', 'larp-pack', 'sixm-server*', 'buildengine*', 'play-series-*',
    'play-ps5-*', 'quicksilver*', 'coroq*')
# Where a runner sits inside its package or launcher folder.
$RunnerSubfolders = @('bin', 'engine', 'runtime', 'release', 'dist', 'fast', 'diag', 'app', 'game', 'larp\bin',
    'vodka\bin', 'target\release', 'target\dist', 'target\x86_64-pc-windows-msvc\release', 'runtime\target\release')
# VISE for Kelvaroq: Kelvaroq and its fork Coroq load VISE as a script hook kept in a folder of its own, not beside a
# runner.
$HookLaunchers = @('Kelvaroq', 'Coroq')
$KelvaroqHook = 'vise_kelvaroq_hook.dll'
# Folder names worth a deeper look: launchers keep their builds a few levels down.
$Hints = @('*larp*', '*vodka*', '*gimzzy*', '*gimmzy*', '*ignition*', '*americas*', '*cnf*', '*launcher*', '*runner*',
    '*gta*', '*vise*', '*victory*', '*kelvaroq*', '*xsemu*', '*leonida*', '*mods*', 'cgbj*', 'sandbar*', 'slaktarnvi*',
    'whiplash*', 'smoothlarp*', 'delusion*', 'project*', 'revive*', 'hitman-v7*', 'longroad*', 'kilo-nvidia*',
    'cool_fox*', 'oldwolf*', 'razda4a*', 'builds', 'runners', 'sources', 'versions', 'ports', 'target', 'bin', 'games',
    'modding', 'emulators', '*xmem*', '*jaxe*', 'mandy*', 'fidelity*', 'lmb*', 'vcrr*', 'jhx*', 'jbox*', '*coroq*') +
    @($RunnerExes | ForEach-Object { $_.Substring(0, $_.Length - 4).TrimEnd('*') } | Where-Object { $_.Length -ge 5 } | ForEach-Object { '*' + $_ + '*' })
# Folders that never hold a runner and take long to walk.
$Skip = @('Microsoft', 'Packages', 'Temp', 'Google', 'Mozilla', 'NVIDIA', 'NVIDIA Corporation', 'npm-cache', 'pip',
    'JetBrains', 'CrashDumps', 'D3DSCache', 'ConnectedDevicesPlatform', 'Comms', 'Windows', 'Program Files',
    'Program Files (x86)', 'ProgramData', '$Recycle.Bin', 'System Volume Information', 'node_modules', '.git',
    'Users', 'Windows.old', 'PerfLogs', 'Recovery', '$WinREAgent', 'WindowsApps', 'WpSystem', 'deps', 'incremental')

function Write-Log([string]$Text) {
    try { [System.IO.File]::AppendAllText($LogFile, ('{0:yyyy-MM-dd HH:mm:ss} {1}' -f (Get-Date), $Text) + [Environment]::NewLine) } catch { }
}
function Say([string]$Text, [string]$Color = 'Gray') { Write-Host $Text -ForegroundColor $Color; Write-Log $Text }
function Step([string]$Text) { Write-Host ''; Say ('== ' + $Text) 'Cyan' }
function Good([string]$Text) { Say ('   OK  ' + $Text) 'Green' }
function Note([string]$Text) { Say ('   !   ' + $Text) 'Yellow' }
function Bad([string]$Text) { Say ('   X   ' + $Text) 'Red' }

function Test-Like([string]$Name, [string[]]$Patterns) {
    foreach ($p in $Patterns) { if ($Name -like $p) { return $true } }
    return $false
}

function New-Web {
    $w = New-Object System.Net.WebClient
    $w.Headers.Add('User-Agent', 'noburu-gta6-mods-setup')
    return $w
}

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

# ---------------------------------------------------------------------------
# Runners

function Test-RunnerName([string]$Name) {
    if (Test-Like ([System.IO.Path]::GetFileNameWithoutExtension($Name)) $NotRunner) { return $false }
    return (Test-Like $Name $RunnerExes)
}

function Test-HasGameFiles([string]$Dir) {
    if ([System.IO.File]::Exists((Join-Path $Dir 'game_scarlett_master.exe'))) { return $true }
    try { foreach ($f in [System.IO.Directory]::EnumerateFiles($Dir, '*.rpf')) { return $true } } catch { }
    return $false
}

function Test-IsKelvaroqHook([string]$Dir) {
    return [System.IO.File]::Exists((Join-Path $Dir $KelvaroqHook))
}

# The runner exes in a folder: known names, or the one exe of a renamed runner that VISE is already installed beside.
function Get-RunnerExes([string]$Dir) {
    $known = New-Object System.Collections.Generic.List[string]
    $other = New-Object System.Collections.Generic.List[string]
    try {
        foreach ($f in [System.IO.Directory]::EnumerateFiles($Dir, '*.exe')) {
            $n = [System.IO.Path]::GetFileName($f)
            if (Test-RunnerName $n) { $known.Add($n) }
            elseif (-not (Test-Like ([System.IO.Path]::GetFileNameWithoutExtension($n)) $NotRunner)) { $other.Add($n) }
        }
    } catch { }
    if ($known.Count -gt 0) { return $known.ToArray() }
    if ($other.Count -eq 1 -and [System.IO.File]::Exists((Join-Path $Dir 'vise_core.dll')) -and -not (Test-HasGameFiles $Dir)) {
        return $other.ToArray()
    }
    return @()
}

function Test-IsTarget([string]$Dir) {
    return ((Test-IsKelvaroqHook $Dir) -or @(Get-RunnerExes $Dir).Count -gt 0)
}

# The folder to install into for a folder or an exe: the runner's folder (also inside a package or launcher folder:
# bin\, target\release\, ...), or a VISE for Kelvaroq hook folder.
function Resolve-Runner([string]$Path) {
    if ([string]::IsNullOrWhiteSpace($Path)) { return $null }
    try { $p = [System.IO.Path]::GetFullPath($Path.Trim().Trim('"')) } catch { return $null }
    if ([System.IO.File]::Exists($p)) { $p = [System.IO.Path]::GetDirectoryName($p) }
    if (-not [System.IO.Directory]::Exists($p)) { return $null }
    foreach ($sub in @('') + $RunnerSubfolders) {
        $d = if ($sub) { Join-Path $p $sub } else { $p }
        if ([System.IO.Directory]::Exists($d) -and (Test-IsTarget $d)) { return $d.TrimEnd('\') }
    }
    return $null
}

function Get-ViseVersion([string]$Dir) {
    if (-not [System.IO.File]::Exists((Join-Path $Dir 'vise_core.dll'))) { return '' }
    try { return [string](Get-Content -LiteralPath (Join-Path $Dir 'vise-bundle.json') -Raw | ConvertFrom-Json).version } catch { return '?' }
}

# The VISE for Kelvaroq hooks Kelvaroq's and Coroq's settings name (their Mods page > Script hooks).
function Get-KelvaroqHookDirs {
    $dirs = New-Object System.Collections.Generic.List[string]
    $files = @()
    foreach ($app in $HookLaunchers) {
        $settings = Join-Path $env:APPDATA ($app + '\settings')
        if ([System.IO.File]::Exists($settings)) { $files += $settings }
        elseif ([System.IO.Directory]::Exists($settings)) {
            try { $files += [System.IO.Directory]::GetFiles($settings, '*', [System.IO.SearchOption]::AllDirectories) } catch { }
        }
    }
    foreach ($f in $files) {
        $text = ''
        try { $text = [System.IO.File]::ReadAllText($f) } catch { continue }
        foreach ($m in [regex]::Matches($text, '[A-Za-z]:(?:\\\\|\\|/)[^"\r\n<>|]*?' + [regex]::Escape($KelvaroqHook))) {
            $path = $m.Value.Replace('\\', '\').Replace('/', '\')
            $dirs.Add([System.IO.Path]::GetDirectoryName($path))
        }
    }
    return $dirs.ToArray()
}

# Kelvaroq or Coroq when it is installed, else ''.
function Get-HookLauncher {
    foreach ($app in $HookLaunchers) {
        foreach ($root in @($env:APPDATA, $env:LOCALAPPDATA)) {
            if ($root -and [System.IO.Directory]::Exists((Join-Path $root $app))) { return $app }
        }
    }
    return ''
}

function Find-Runners {
    $found = New-Object System.Collections.ArrayList
    $seen = @{}
    $clock = [System.Diagnostics.Stopwatch]::StartNew()
    $add = {
        param([string]$Path, [string]$Where)
        $dir = Resolve-Runner $Path
        if ($null -eq $dir) { return }
        $key = $dir.ToLowerInvariant()
        if ($seen.ContainsKey($key)) { return }
        $seen[$key] = $true
        $kelvaroq = Test-IsKelvaroqHook $dir
        [void]$found.Add([pscustomobject]@{
                Dir    = $dir
                Exes   = $(if ($kelvaroq) { 'VISE for Kelvaroq' } else { @(Get-RunnerExes $dir) -join ', ' })
                Where  = $Where
                Vise   = (Get-ViseVersion $dir)
                HasMod = [System.IO.File]::Exists((Join-Path $dir ('scripts\' + $Mod.file)))
            })
    }
    # Every folder under $Root down to $Depth levels, and down to $Deep under folders whose names hint at a runner.
    $walk = {
        param([string]$Root, [int]$Depth, [int]$Deep, [string]$Where, [int]$UntilMs)
        if ([string]::IsNullOrWhiteSpace($Root) -or -not [System.IO.Directory]::Exists($Root)) { return }
        $queue = New-Object System.Collections.Queue
        $queue.Enqueue(@($Root, 0, $false))
        while ($queue.Count -gt 0 -and $clock.ElapsedMilliseconds -lt $UntilMs) {
            $item = $queue.Dequeue()
            $dir = [string]$item[0]
            $level = [int]$item[1]
            $hinted = [bool]$item[2]
            if (Test-IsTarget $dir) { & $add $dir $Where }
            $limit = if ($hinted) { $Deep } else { $Depth }
            if ($level -ge $limit) { continue }
            $subs = @()
            try { $subs = [System.IO.Directory]::GetDirectories($dir) } catch { continue }
            foreach ($s in $subs) {
                $name = [System.IO.Path]::GetFileName($s)
                if ($name.StartsWith('.') -or (Test-Like $name $Skip)) { continue }
                $queue.Enqueue(@($s, ($level + 1), ($hinted -or (Test-Like $name $Hints))))
            }
        }
    }

    # 1. A runner running now.
    foreach ($p in [System.Diagnostics.Process]::GetProcesses()) {
        if (-not (Test-RunnerName ($p.ProcessName + '.exe'))) { continue }
        try { & $add ([System.IO.Path]::GetDirectoryName($p.MainModule.FileName)) 'running now' } catch { }
    }
    # 2. Runners a launcher's settings name.
    $vodkaCfg = Join-Path $env:APPDATA 'app.skuza.vodka\launcher-config.json'
    if ([System.IO.File]::Exists($vodkaCfg)) {
        try { & $add ([string](Get-Content -LiteralPath $vodkaCfg -Raw | ConvertFrom-Json).paths.larpExe) 'VODKA launcher' } catch { }
    }
    foreach ($d in @(Get-KelvaroqHookDirs)) { & $add $d 'Kelvaroq' }
    $bogdy = Join-Path $env:LOCALAPPDATA 'VIctoryBogdy\launcher\versions'
    if ([System.IO.Directory]::Exists($bogdy)) {
        try { foreach ($v in [System.IO.Directory]::GetDirectories($bogdy)) { & $add $v 'VIctory-Bogdy Launcher' } } catch { }
    }
    $settingsDirs = @(
        @('AmericasLauncher\config.json', 'CustomRunnersDir', 'sources'),
        @('VILauncher\settings.json', 'install_dir', 'target'),
        @('ViceLauncher\settings.json', 'WorkspaceRoot', '')
    )
    foreach ($s in $settingsDirs) {
        foreach ($root in @($env:LOCALAPPDATA, $env:APPDATA)) {
            $cfg = Join-Path $root $s[0]
            if (-not [System.IO.File]::Exists($cfg)) { continue }
            try {
                $custom = [string](Get-Content -LiteralPath $cfg -Raw | ConvertFrom-Json).($s[1])
                if ($custom) { & $walk $(if ($s[2]) { Join-Path $custom $s[2] } else { $custom }) 3 5 ([System.IO.Path]::GetDirectoryName($s[0])) 3000 }
            } catch { }
        }
    }
    if ($env:XSEMU_RUNNERS_DIR) { & $walk $env:XSEMU_RUNNERS_DIR 3 5 'XSEmu' 3000 }
    # 3. Launchers' own folders under AppData, then your Desktop, Downloads and Documents.
    & $walk $env:LOCALAPPDATA 1 5 'AppData' 5000
    & $walk (Join-Path $env:LOCALAPPDATA 'Programs') 1 5 'AppData' 5500
    & $walk $env:APPDATA 1 5 'AppData' 6500
    foreach ($root in @([Environment]::GetFolderPath('Desktop'), (Join-Path $env:USERPROFILE 'Downloads'), [Environment]::GetFolderPath('MyDocuments'))) {
        & $walk $root 2 4 'your folders' 8000
    }
    & $walk $env:USERPROFILE 1 5 'your folders' 8500
    # 4. Your drives: first folders whose names hint at a runner (C:\Games\..., D:\GTA6\...), then every folder three
    #    levels down (D:\Stuff\GTA things\VODKA), a few seconds a drive.
    foreach ($drive in [System.IO.DriveInfo]::GetDrives()) {
        if ($drive.DriveType -ne [System.IO.DriveType]::Fixed -or -not $drive.IsReady) { continue }
        $where = 'drive ' + $drive.Name.TrimEnd('\')
        $until = $clock.ElapsedMilliseconds + 3000
        $subs = @()
        try { $subs = [System.IO.Directory]::GetDirectories($drive.RootDirectory.FullName) } catch { }
        foreach ($s in $subs) {
            $name = [System.IO.Path]::GetFileName($s)
            if ((Test-Like $name $Hints) -and -not (Test-Like $name $Skip)) { & $walk $s 4 4 $where $until }
        }
        & $walk $drive.RootDirectory.FullName 3 5 $where $until
    }
    Write-Log ('searched for {0} ms, found {1}' -f $clock.ElapsedMilliseconds, $found.Count)
    return $found.ToArray()
}

function Read-RunnerFolder {
    while ($true) {
        $picked = $null
        try {
            Add-Type -AssemblyName System.Windows.Forms
            $owner = New-Object System.Windows.Forms.Form
            $owner.TopMost = $true
            $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
            $dialog.Description = 'Pick the folder your runner is in (vodka.exe, larp.exe, ...)'
            $dialog.ShowNewFolderButton = $false
            if ($dialog.ShowDialog($owner) -ne [System.Windows.Forms.DialogResult]::OK) { return $null }
            $picked = $dialog.SelectedPath
        } catch {
            $picked = Read-Host '   Paste the folder your runner is in (empty to stop)'
            if ([string]::IsNullOrWhiteSpace($picked)) { return $null }
        }
        $dir = Resolve-Runner $picked
        if ($dir) { return $dir }
        Note (Get-NotRunnerText $picked)
    }
}

function Get-NotRunnerText([string]$Path) {
    if ([System.IO.Directory]::Exists($Path) -and (Test-HasGameFiles $Path)) {
        return "$Path holds the game's own files. Pick the folder of the runner that starts it (vodka.exe, larp.exe, victory.exe, ...)."
    }
    return "No GTA VI runner (vodka.exe, larp.exe, victory.exe, ...) or VISE for Kelvaroq in $Path. Pick the folder its exe is in."
}

function Select-Runners($Runners, [string]$Verb) {
    if ($Target) {
        $dir = Resolve-Runner $Target
        if (-not $dir) { Bad (Get-NotRunnerText $Target); return @() }
        return @($dir)
    }
    if ($Runners.Count -eq 0) {
        Note 'No runner found on its own. Pick its folder.'
        if ($Yes) { return @() }
        $dir = Read-RunnerFolder
        if ($dir) { return @($dir) }
        return @()
    }
    if ($Yes) { return @($Runners[0].Dir) }
    Write-Host ''
    for ($i = 0; $i -lt $Runners.Count; $i++) {
        $r = $Runners[$i]
        $extra = @()
        if ($r.Vise) { $extra += ('VISE ' + $r.Vise) }
        if ($r.HasMod) { $extra += ($Mod.name + ' installed') }
        $tail = if ($extra.Count -gt 0) { '; ' + ($extra -join ', ') } else { '' }
        Write-Host ('   [{0}] {1}' -f ($i + 1), $r.Dir) -ForegroundColor White
        Write-Host ('       {0}, found in {1}{2}' -f $r.Exes, $r.Where, $tail) -ForegroundColor DarkGray
    }
    if ($Runners.Count -gt 1) { Write-Host '   [A] All of them' -ForegroundColor White }
    Write-Host '   [B] Another folder' -ForegroundColor White
    Write-Host '   [Q] Stop' -ForegroundColor White
    while ($true) {
        $answer = (Read-Host ('   ' + $Verb + ' which one')).Trim()
        if ($answer -match '^[qQ]$') { return @() }
        if ($answer -match '^[aA]$' -and $Runners.Count -gt 1) { return @($Runners | ForEach-Object { $_.Dir }) }
        if ($answer -match '^[bB]$') {
            $dir = Read-RunnerFolder
            if ($dir) { return @($dir) }
            continue
        }
        if ($answer -eq '' -and $Runners.Count -eq 1) { return @($Runners[0].Dir) }
        $n = 0
        if ([int]::TryParse($answer, [ref]$n) -and $n -ge 1 -and $n -le $Runners.Count) { return @($Runners[$n - 1].Dir) }
    }
}

function Wait-Closed([string]$Dir) {
    while ($true) {
        $busy = @()
        foreach ($p in [System.Diagnostics.Process]::GetProcesses()) {
            if (-not (Test-RunnerName ($p.ProcessName + '.exe'))) { continue }
            $file = $null
            try { $file = $p.MainModule.FileName } catch { continue }
            if ($file -and $file.StartsWith($Dir + '\', [System.StringComparison]::OrdinalIgnoreCase)) { $busy += $p.ProcessName }
        }
        if ($busy.Count -eq 0) { return $true }
        Note ('The game runs from this folder now (' + ($busy -join ', ') + '). Close it first.')
        if ($Yes) { return $false }
        $answer = Read-Host '   Press Enter once it is closed, or Q to skip this folder'
        if ($answer -match '^[qQ]') { return $false }
    }
}

# ---------------------------------------------------------------------------
# VISE

$script:ViseRelease = $null
$script:ViseInstaller = $null
$script:ViseBundleVersion = ''

function Get-ViseRelease {
    if ($script:ViseRelease) { return $script:ViseRelease }
    $sums = (New-Web).DownloadString($ViseLatest + 'SHA256SUMS.txt')
    foreach ($line in ($sums -split "`r?`n")) {
        if ($line -match '^\s*([0-9a-fA-F]{64})\s+\*?(VISE-Runner-Bundle-(\d+(?:\.\d+)+)-windows-x64\.zip)\s*$') {
            $script:ViseRelease = [pscustomobject]@{ Version = $Matches[3]; File = $Matches[2]; Sha256 = $Matches[1].ToLowerInvariant() }
            return $script:ViseRelease
        }
    }
    throw "VISE's newest SHA256SUMS.txt names no Windows runner bundle."
}

# Install-VISE.cmd of the bundle to install: downloaded (or given), checked and unpacked once.
function Get-ViseInstaller {
    if ($script:ViseInstaller) { return $script:ViseInstaller }
    $release = $null
    try { $release = Get-ViseRelease } catch {
        if (-not $ViseBundle) { throw ("Could not reach VISE's releases on GitHub: " + $_.Exception.Message) }
        Note ("Could not read VISE's checksums (" + $_.Exception.Message + '): the bundle you gave is not checked.')
    }
    [void][System.IO.Directory]::CreateDirectory($Work)
    if ($ViseBundle) {
        $zip = (Resolve-Path -LiteralPath $ViseBundle).Path
        Good ('Using the VISE bundle you gave: ' + $zip)
        if ($release -and [System.IO.Path]::GetFileName($zip) -ne $release.File) {
            Note ('It is not the newest VISE (' + $release.File + '), so its checksum is not checked.')
            $release = $null
        }
    } else {
        $zip = Join-Path $Work $release.File
        if (-not [System.IO.File]::Exists($zip) -or (Get-Sha256 $zip) -ne $release.Sha256) {
            Say ('   Downloading VISE ' + $release.Version + ' from github.com/letilav0/VISE ...')
            (New-Web).DownloadFile($ViseLatest + $release.File, $zip)
        }
    }
    if ($release) {
        $hash = Get-Sha256 $zip
        if ($hash -ne $release.Sha256) {
            Remove-Item -LiteralPath $zip -Force -ErrorAction SilentlyContinue
            throw ('The VISE download does not match the SHA-256 VISE published (' + $hash + '). Nothing was installed; run the setup again.')
        }
        Good ('SHA-256 matches VISE''s SHA256SUMS.txt (' + $release.File + ')')
    }
    $out = Join-Path $Work ([System.IO.Path]::GetFileNameWithoutExtension($zip))
    if ([System.IO.Directory]::Exists($out)) { Remove-Item -LiteralPath $out -Recurse -Force }
    Expand-Archive -LiteralPath $zip -DestinationPath $out -Force
    $installer = Get-ChildItem -LiteralPath $out -Recurse -Filter 'Install-VISE.cmd' | Select-Object -First 1
    if (-not $installer) { throw 'The VISE bundle has no Install-VISE.cmd.' }
    $script:ViseInstaller = $installer.FullName
    try { $script:ViseBundleVersion = [string](Get-Content -LiteralPath (Join-Path $installer.DirectoryName 'vise-bundle.json') -Raw | ConvertFrom-Json).version } catch { $script:ViseBundleVersion = '?' }
    return $script:ViseInstaller
}

function Install-Vise([string]$Dir) {
    if (Test-IsKelvaroqHook $Dir) {
        # VISE's runner installer puts an xinput1_4.dll proxy beside a runner; Kelvaroq loads VISE as a script hook instead.
        Good ('VISE for Kelvaroq is here' + $(if (Get-ViseVersion $Dir) { ' (' + (Get-ViseVersion $Dir) + ')' } else { '' }) + '. Its updates come with its own bundle.')
        return $true
    }
    $have = Get-ViseVersion $Dir
    if (-not $ViseBundle -and $have) {
        $release = Get-ViseRelease
        if ($have -eq $release.Version) { Good ('VISE ' + $have + ' is installed and up to date.'); return $true }
    }
    $installer = Get-ViseInstaller
    if ($DryRun) { Say ('   (dry run) would run: "' + $installer + '" /install "' + $Dir + '"'); return $true }
    if ($have) { Say ('   Updating VISE ' + $have + ' to ' + $script:ViseBundleVersion + ' with its installer ...') }
    else { Say ('   Installing VISE ' + $script:ViseBundleVersion + ' with its installer ...') }
    & $installer '/install' $Dir
    $code = $LASTEXITCODE
    Write-Log ('Install-VISE.cmd exit code ' + $code)
    switch ($code) {
        0 { Good ('VISE ' + (Get-ViseVersion $Dir) + ' is installed in ' + $Dir); return $true }
        2 { Bad 'VISE''s installer is missing its DLLs: the download was incomplete. Run the setup again.' }
        3 { Bad 'VISE''s installer says the game still runs from this folder. Close it and run the setup again.' }
        default { Bad ('VISE''s installer stopped with code ' + $code + '.') }
    }
    return $false
}

# ---------------------------------------------------------------------------
# The mod

# The script to install: this setup's, or the newest release's when setup.json names the repository and it is newer.
function Get-ModScript {
    $bundled = Join-Path $Here ('scripts\' + $Mod.file)
    if ([string]::IsNullOrWhiteSpace([string]$Mod.repo)) { return $bundled }
    try {
        $base = 'https://github.com/' + $Mod.repo + '/releases/latest/download/'
        $sums = (New-Web).DownloadString($base + 'SHA256SUMS.txt')
        $pattern = '^\s*([0-9a-fA-F]{64})\s+\*?(' + [regex]::Escape([string]$Mod.zip) + '-(\d+(?:\.\d+)+)\.zip)\s*$'
        foreach ($line in ($sums -split "`r?`n")) {
            if ($line -notmatch $pattern) { continue }
            $sha = $Matches[1].ToLowerInvariant()
            $file = $Matches[2]
            $version = $Matches[3]
            if ([version]$version -le [version][string]$Mod.version) { Good ($Mod.name + ' ' + $Mod.version + ' is the newest.'); return $bundled }
            Say ('   Downloading ' + $Mod.name + ' ' + $version + ' ...')
            [void][System.IO.Directory]::CreateDirectory($Work)
            $zip = Join-Path $Work $file
            (New-Web).DownloadFile($base + $file, $zip)
            if ((Get-Sha256 $zip) -ne $sha) { throw ('the download does not match its SHA-256') }
            $out = Join-Path $Work ([System.IO.Path]::GetFileNameWithoutExtension($file))
            if ([System.IO.Directory]::Exists($out)) { Remove-Item -LiteralPath $out -Recurse -Force }
            Expand-Archive -LiteralPath $zip -DestinationPath $out -Force
            $newer = Join-Path $out ('scripts\' + $Mod.file)
            if (-not [System.IO.File]::Exists($newer)) { throw ($file + ' has no scripts\' + $Mod.file) }
            Good ($Mod.name + ' ' + $version + ' downloaded and checked')
            return $newer
        }
    } catch {
        # No release published yet (404): this setup's version is the one.
        if ($_.Exception.Message -notmatch '\(404\)') { Note ('Could not get a newer ' + $Mod.name + ' (' + $_.Exception.Message + '); installing ' + $Mod.version + '.') }
    }
    return $bundled
}

function Install-Mod([string]$Dir, [string]$Script) {
    $scripts = Join-Path $Dir 'scripts'
    $dest = Join-Path $scripts $Mod.file
    if ($DryRun) { Say ('   (dry run) would copy ' + $Script + ' to ' + $dest); return $true }
    [void][System.IO.Directory]::CreateDirectory($scripts)
    # A copy VISE's menu switched off (parked in .disabled\ or as .off) would stand beside this one.
    foreach ($parked in @((Join-Path $scripts ('.disabled\' + $Mod.file)), ($dest + '.off'))) {
        if ([System.IO.File]::Exists($parked)) { Remove-Item -LiteralPath $parked -Force }
    }
    Copy-Item -LiteralPath $Script -Destination $dest -Force
    Good ($Mod.name + ' is in ' + $dest)
    if (-not [System.IO.File]::Exists((Join-Path $scripts 'lib\menu_bridge.luau'))) {
        Note 'VISE''s menu library (scripts\lib\menu_bridge.luau) is missing here: the mod works, its menu does not.'
    }
    if ([System.IO.File]::Exists((Join-Path $scripts $Mod.other))) { Note $Mod.together }
    return $true
}

function Uninstall-Mod([string]$Dir) {
    $scripts = Join-Path $Dir 'scripts'
    $stem = [System.IO.Path]::GetFileNameWithoutExtension($Mod.file)
    $removed = 0
    foreach ($file in @((Join-Path $scripts $Mod.file), (Join-Path $scripts ('.disabled\' + $Mod.file)),
            (Join-Path $scripts ($Mod.file + '.off')), (Join-Path $scripts ('.data\' + $stem + '.json')))) {
        if (-not [System.IO.File]::Exists($file)) { continue }
        if ($DryRun) { Say ('   (dry run) would remove ' + $file) } else { Remove-Item -LiteralPath $file -Force }
        $removed++
    }
    if ($removed -gt 0) { Good ($Mod.name + ' is removed from ' + $Dir) } else { Note ($Mod.name + ' was not installed in ' + $Dir) }
    Say '   VISE stays. To remove it too, run Install-VISE.cmd from its bundle and pick Uninstall.'
}

# The game's own pop-up still comes while the mod holds the value. It is a switch in the game's settings, which this
# setup does not touch: show the player where it is (setup.json's "notice").
function Show-NoticeHelp {
    if (-not $Mod.PSObject.Properties['notice']) { return }
    $n = $Mod.notice
    $bar = '  ' + ([string][char]0x2550) * 70
    Write-Host ''
    Write-Host $bar -ForegroundColor Magenta
    Write-Host ('   ' + $n.title) -ForegroundColor White
    Write-Host ''
    foreach ($line in $n.text) { Write-Host ('   ' + $line) -ForegroundColor Gray }
    Write-Host ''
    Write-Host '   ' -NoNewline
    foreach ($part in @('Settings', 'UI', 'HUD Notifications')) {
        Write-Host $part -ForegroundColor Cyan -NoNewline
        Write-Host '  >  ' -ForegroundColor DarkGray -NoNewline
    }
    Write-Host $n.switch -ForegroundColor Yellow -NoNewline
    Write-Host '  >  ' -ForegroundColor DarkGray -NoNewline
    Write-Host 'OFF' -ForegroundColor Green
    Write-Host $bar -ForegroundColor Magenta
    Write-Log ('   To hide the pop-ups, in the game: Settings > UI > HUD Notifications > ' + $n.switch + ' > Off')
}

# ---------------------------------------------------------------------------

$exitCode = 0
try {
    Write-Log ('--- ' + $Mod.name + ' ' + $Mod.version + ' setup ' + ($(if ($Uninstall) { 'uninstall' } elseif ($List) { 'list' } else { 'install' })) + $(if ($DryRun) { ' (dry run)' } else { '' }))
    Write-Host ''
    Write-Host ('  ' + $Mod.name + ' ' + $Mod.version + ' - Easy Setup') -ForegroundColor Magenta
    Write-Host ('  ' + $Mod.tagline) -ForegroundColor DarkGray

    $runners = @()
    if (-not $Target -or $List) {
        Step 'Looking for your GTA VI runner'
        $runners = @(Find-Runners)
        if ($runners.Count -gt 0) { Good ('Found ' + $runners.Count + ' runner folder(s).') }
        $hookLauncher = Get-HookLauncher
        if ($hookLauncher -and -not @($runners | Where-Object { $_.Exes -eq 'VISE for Kelvaroq' }).Count) {
            Note ($hookLauncher + ' is installed. It loads VISE as a script hook: add VISE for Kelvaroq on its Mods page (Ctrl+3),')
            Note 'see github.com/letilav0/VISE/blob/main/docs/kelvaroq.md, then run this setup again or pick the hook''s folder.'
        }
    }
    if ($List) {
        foreach ($r in $runners) { Say ('   ' + $r.Dir + '  [' + $r.Exes + '; ' + $r.Where + $(if ($r.Vise) { '; VISE ' + $r.Vise } else { '' }) + $(if ($r.HasMod) { '; ' + $Mod.name + ' installed' } else { '' }) + ']') }
        exit 0
    }
    if ($Uninstall) {
        $runners = @($runners | Where-Object { $_.HasMod })
        $dirs = @(Select-Runners $runners 'Remove it from')
        if ($dirs.Count -eq 0) { Note 'Nothing chosen: nothing was changed.'; exit 1 }
        foreach ($d in $dirs) { Step ('Removing ' + $Mod.name + ' from ' + $d); Uninstall-Mod $d }
        exit 0
    }

    $dirs = @(Select-Runners $runners 'Install into')
    if ($dirs.Count -eq 0) { Note 'Nothing chosen: nothing was changed.'; exit 1 }
    $script = Get-ModScript
    foreach ($d in $dirs) {
        Step ('Installing into ' + $d)
        if (-not (Wait-Closed $d)) { Note 'Skipped: the game runs from this folder.'; $exitCode = 3; continue }
        if (-not (Install-Vise $d)) { $exitCode = 2; continue }
        if (-not (Install-Mod $d $script)) { $exitCode = 1; continue }
    }
    if ($exitCode -eq 0) {
        Step 'Done'
        Say ('   Start the game. A notice says ' + $Mod.name + ' is on. VISE Menu (Insert or F4) > Extensions & Custom Menus > ' + $Mod.name + ' has its switches.') 'White'
        Show-NoticeHelp
    }
} catch {
    Bad $_.Exception.Message
    Write-Log $_.ScriptStackTrace
    $exitCode = 1
}
exit $exitCode
