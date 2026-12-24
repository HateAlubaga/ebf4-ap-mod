param(
  [ValidateSet('mod','vanilla','status')]
  [string]$Mode = 'status',
  [string]$GameDir = ''
)
# Switches Epic Battle Fantasy 4 3.0.6 between the AP mod and the original SWF, then starts the game.
#   -Mode mod      : install EBF4-AP-Mod.swf as the game SWF and run it
#   -Mode vanilla  : restore the untouched 3.0.6 backup SWF and run it
#   -Mode status   : print which SWF is installed right now (check hashes)
#   -GameDir <dir> : game folder (defaults to $env:EBF4_GAME_DIR, then <project>\game_dir.txt,
#                    then <project>\game)
# The original backup (Epic Battle Fantasy 4.swf.pre-ap-mod-20261220.bak) is never overwritten:
# on the first "mod" run it is created from the currently installed SWF if that is not the mod yet.

$ErrorActionPreference = 'Stop'
$Project = Split-Path -Parent $PSScriptRoot
$ModSwf = Join-Path $Project 'EBF4-AP-Mod.swf'
$GameDirFile = Join-Path $Project 'game_dir.txt'
$BackupName = 'Epic Battle Fantasy 4.swf.pre-ap-mod-20261220.bak'
$SwfName = 'Epic Battle Fantasy 4.swf'
$ExeName = 'EBF4.exe'

if (-not $GameDir) {
  if ($env:EBF4_GAME_DIR) { $GameDir = $env:EBF4_GAME_DIR }
  elseif ((Test-Path -LiteralPath $GameDirFile) -and ((Get-Content -LiteralPath $GameDirFile -Raw).Trim() -ne '')) {
    $GameDir = (Get-Content -LiteralPath $GameDirFile -Raw).Trim()
  }
  else { $GameDir = Join-Path $Project 'game' }
}
$Game = $GameDir
$Dst = Join-Path $Game $SwfName
$Vanilla = Join-Path $Game $BackupName
$Exe = Join-Path $Game $ExeName

function Get-Sha([string]$p) {
  if (Test-Path -LiteralPath $p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash } else { '' }
}

$hMod = Get-Sha $ModSwf
$hVan = Get-Sha $Vanilla
$hDst = Get-Sha $Dst
$current = 'unknown'
if ($hDst -ne '' -and $hDst -eq $hMod) { $current = 'mod' }
elseif ($hDst -ne '' -and $hDst -eq $hVan) { $current = 'vanilla' }

if ($Mode -eq 'status') {
  Write-Output "current=$current"
  Write-Output "game_dir=$Game"
  Write-Output "installed=$Dst"
  Write-Output "installed_sha256=$hDst"
  Write-Output "mod_sha256=$hMod"
  Write-Output "vanilla_sha256=$hVan"
  $p = Get-Process -Name 'EBF4' -ErrorAction SilentlyContinue
  if ($p) { Write-Output "game_running=yes pid=$($p[0].Id)" } else { Write-Output 'game_running=no' }
  exit 0
}

if (-not (Test-Path -LiteralPath $Game)) { Write-Error "Game folder not found: $Game (pass -GameDir <path> or set EBF4_GAME_DIR)"; exit 1 }
if (-not (Test-Path -LiteralPath $Exe)) { Write-Error "Game exe not found: $Exe"; exit 1 }

if ($Mode -eq 'mod') {
  if ($hMod -eq '') { Write-Error "Mod SWF not found: $ModSwf"; exit 1 }
  if ($hVan -eq '') {
    # First run: keep the currently installed SWF as the original backup if it is not our mod.
    if ($hDst -eq '' -or $hDst -eq $hMod) { Write-Error "Original backup not found: $Vanilla (refusing to overwrite the only original)"; exit 1 }
    Copy-Item -LiteralPath $Dst -Destination $Vanilla -Force
    $hVan = Get-Sha $Vanilla
    Write-Output "backup_created=$Vanilla"
  }
  $src = $ModSwf
} else {
  if ($hVan -eq '') { Write-Error "Original backup not found: $Vanilla (run -Mode mod once to create it from an unmodified game)"; exit 1 }
  $src = $Vanilla
}

$running = Get-Process -Name 'EBF4' -ErrorAction SilentlyContinue
if ($running) {
  & taskkill /IM EBF4.exe /F | Out-Null
  Start-Sleep -Milliseconds 900
}

$srcHash = Get-Sha $src
if ((Get-Sha $Dst) -ne $srcHash) {
  Copy-Item -LiteralPath $src -Destination $Dst -Force
}
$after = Get-Sha $Dst
if ($after -ne $srcHash) { Write-Error "Copy verification failed for $Dst"; exit 1 }

Start-Process -FilePath $Exe -WorkingDirectory $Game | Out-Null
Write-Output "started mode=$Mode sha256=$after"
