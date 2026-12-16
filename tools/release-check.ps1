<#
.SYNOPSIS
  Pre-release load check: loads the mod under every optional-dependency combination that
  matters, headless, and reports which ones fail. See docs/release_checklist.md.

.DESCRIPTION
  Uses your real mods folder, mod list and mod settings, without changing them: the mods
  are linked into a scratch folder and every run gets its own mod-list.json there. Works
  while the game is open.

  For each optional dependency in info.json that is enabled in your mod list, it runs:
    only-X     X on, every other optional dependency off
    without-X  X off, every other optional dependency on
  plus "none" (all optional dependencies off) and "full" (your mod list as is).

  Turning a mod off also turns off every mod that requires it, and every library it
  required that nothing still enabled needs: the setup of a player who never installed it.

  Each configuration is loaded with --create (data stage, control.lua main chunk, event
  registration, on_init), then run for -Ticks ticks with --benchmark (on_tick handlers).
  A benchmark has no player: code that runs only for a player is not covered.

.PARAMETER Source
  head (default): what build.sh would ship, from git HEAD. Commit first.
  worktree: the working tree as it is, uncommitted changes included.
  Or a path to a built mod zip (e.g. dist\armor-adventure_0.5.1.zip).

.PARAMETER Quick
  Only the "none" and "full" configurations.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools\release-check.ps1
  powershell -ExecutionPolicy Bypass -File tools\release-check.ps1 -Source worktree -Quick
#>
param(
  [string]$Source      = "head",
  [switch]$Quick,
  [int]   $Ticks       = 600,
  [string]$FactorioExe = "C:\Program Files (x86)\Steam\steamapps\common\Factorio\bin\x64\factorio.exe",
  [string]$UserMods    = "$env:APPDATA\Factorio\mods",
  [string]$Luacheck    = "$env:USERPROFILE\tools\luacheck.exe",
  [string]$WorkDir     = "$env:TEMP\armor-adventure-release-check"
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression.FileSystem
$Repo    = Split-Path -Parent $PSScriptRoot
$ModName = "armor-adventure"
$Base    = @("base", "core", "space-age", "quality", "elevated-rails", "recycler")
$Started = Get-Date

function Write-Step($msg) { Write-Host "`n== $msg" -ForegroundColor Cyan }

if (-not (Test-Path $FactorioExe)) { throw "Factorio not found at $FactorioExe (pass -FactorioExe)." }
if (-not (Test-Path "$UserMods\mod-list.json")) { throw "No mod-list.json in $UserMods (pass -UserMods)." }

# ─── Scratch folder ─────────────────────────────────────────────────────────────
if (Test-Path $WorkDir) {
  # Remove junctions first so deleting the folder never follows them into real folders.
  Get-ChildItem "$WorkDir\mods" -Directory -ErrorAction SilentlyContinue |
    Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint } |
    ForEach-Object { cmd /c rmdir "$($_.FullName)" | Out-Null }
  Remove-Item -Recurse -Force $WorkDir
}
$Mods = "$WorkDir\mods"; $Out = "$WorkDir\out"; $Logs = "$WorkDir\logs"
New-Item -ItemType Directory -Force $Mods, $Out, $Logs | Out-Null
"[path]`r`nread-data=__PATH__executable__/../../data`r`nwrite-data=$Out" |
  Out-File -Encoding ascii "$WorkDir\config.ini"

# ─── Mod under test ─────────────────────────────────────────────────────────────
Write-Step "Mod under test: $Source"
$TestDir = "$Mods\$ModName"
switch ($Source) {
  "head" {
    $dirty = git -C $Repo status --porcelain --untracked-files=no
    if ($dirty) { Write-Host "Note: uncommitted changes are NOT tested (testing HEAD). Use -Source worktree for them." -ForegroundColor Yellow }
    git -C $Repo archive --format=zip --prefix="$ModName/" HEAD -o "$WorkDir\head.zip"
    if ($LASTEXITCODE -ne 0) { throw "git archive failed" }
    [IO.Compression.ZipFile]::ExtractToDirectory("$WorkDir\head.zip", $Mods)
  }
  "worktree" { cmd /c mklink /J "$TestDir" "$Repo" | Out-Null }
  default {
    if (-not (Test-Path $Source)) { throw "No such zip: $Source" }
    $tmp = "$WorkDir\unzip"
    [IO.Compression.ZipFile]::ExtractToDirectory((Resolve-Path $Source), $tmp)
    Move-Item (Get-ChildItem $tmp -Directory | Select-Object -First 1).FullName $TestDir
  }
}
$TestInfo = Get-Content "$TestDir\info.json" -Raw | ConvertFrom-Json
Write-Host "$ModName $($TestInfo.version)"

# ─── luacheck ───────────────────────────────────────────────────────────────────
$LuacheckResult = "skipped (not found at $Luacheck)"
if (Test-Path $Luacheck) {
  Write-Step "luacheck"
  Push-Location $TestDir
  $ErrorActionPreference = "Continue"
  $lc = & $Luacheck . --formatter plain --codes --config "$Repo\.luacheckrc"
  $ErrorActionPreference = "Stop"
  Pop-Location
  # Only undefined-global warnings fail the check; unused-variable noise is reported, not fatal.
  $bad = @($lc | Where-Object { $_ -match "\(W11[13]\)" })
  $bad | ForEach-Object { Write-Host $_ -ForegroundColor Red }
  $LuacheckResult = if ($bad.Count) { "FAIL ($($bad.Count) undefined-global warnings)" } else { "ok ($(@($lc).Count) other warnings)" }
  Write-Host $LuacheckResult
}

# ─── Mirror the mods folder ─────────────────────────────────────────────────────
Write-Step "Linking mods from $UserMods"
$Info = @{}   # mod name -> required dependency names (newest installed version)
$Ver  = @{}
function Get-Required($deps) {
  $req = @()
  foreach ($d in @($deps)) {
    $d = "$d".Trim()
    if ($d -match '^(\?|\(\?\)|!)') { continue }       # optional, hidden optional, incompatible
    $d = $d -replace '^[~+]\s*', ''                     # load-order-free / other required forms
    if ($d -match '^(.+?)\s*(>=|<=|=|>|<)\s*\S+$') { $d = $Matches[1] }
    $req += $d.Trim()
  }
  return $req
}
function Add-Info($json) {
  $j = $json | ConvertFrom-Json
  $v = [version]($j.version)
  if ($Ver.ContainsKey($j.name) -and $Ver[$j.name] -ge $v) { return }
  $Ver[$j.name] = $v; $Info[$j.name] = Get-Required $j.dependencies
}
Get-ChildItem $UserMods | ForEach-Object {
  if ($_.Name -match "^$ModName(_[\d.]+)?(\.zip)?$") { return }   # the copy under test replaces it
  $t = Join-Path $Mods $_.Name
  if ($_.PSIsContainer) {
    cmd /c mklink /J "$t" "$($_.FullName)" | Out-Null
    if (Test-Path "$($_.FullName)\info.json") { Add-Info (Get-Content "$($_.FullName)\info.json" -Raw) }
  } elseif ($_.Extension -eq ".zip") {
    New-Item -ItemType HardLink -Path $t -Target $_.FullName | Out-Null
    $z = [IO.Compression.ZipFile]::OpenRead($_.FullName)
    try {
      $e = $z.Entries | Where-Object { $_.FullName -match '^[^/]+/info\.json$' } | Select-Object -First 1
      if ($e) { $r = New-Object IO.StreamReader($e.Open()); Add-Info $r.ReadToEnd(); $r.Close() }
    } finally { $z.Dispose() }
  }
}
Copy-Item "$UserMods\mod-settings.dat" $Mods -ErrorAction SilentlyContinue
$Info[$ModName] = Get-Required $TestInfo.dependencies

$RealList = (Get-Content "$UserMods\mod-list.json" -Raw | ConvertFrom-Json).mods
$Enabled  = @($RealList | Where-Object { $_.enabled } | ForEach-Object { $_.name })
$Pinned   = @{}   # mod name -> version pinned in the real mod list
foreach ($m in $RealList) { if ($m.version -and $m.name -ne $ModName) { $Pinned[$m.name] = $m.version } }
if ($Enabled -notcontains $ModName) { $Enabled += $ModName }

# ─── Configurations ─────────────────────────────────────────────────────────────
$Optional = @()
foreach ($d in @($TestInfo.dependencies)) {
  if ("$d".Trim() -match '^(\?|\(\?\))\s*(.+?)(\s*(>=|<=|=|>|<)\s*\S+)?$') { $Optional += $Matches[2].Trim() }
}
$Installed = @($Optional | Where-Object { $Enabled -contains $_ })
$Untested  = @($Optional | Where-Object { $Enabled -notcontains $_ })

# Enabled set with $off turned off: drop every mod that (transitively) requires one of
# them, then every library they pulled in that nothing still enabled requires.
function Get-Without([string[]]$set, [string[]]$off) {
  $on = [Collections.Generic.HashSet[string]]::new([string[]]$set)
  $removed = [Collections.Generic.HashSet[string]]::new()
  foreach ($m in $off) { if ($on.Remove($m)) { [void]$removed.Add($m) } }
  do {   # dependents
    $changed = $false
    foreach ($m in @($on)) {
      if (-not $Info.ContainsKey($m)) { continue }
      if (@($Info[$m] | Where-Object { $removed.Contains($_) }).Count) {
        [void]$on.Remove($m); [void]$removed.Add($m); $changed = $true
      }
    }
  } while ($changed)
  # Optional dependencies this configuration keeps on are never treated as libraries.
  $protect = @($Installed | Where-Object { $off -notcontains $_ })
  do {   # orphaned libraries
    $changed = $false
    $needed = [Collections.Generic.HashSet[string]]::new()
    foreach ($m in $on) { if ($Info.ContainsKey($m)) { foreach ($r in $Info[$m]) { [void]$needed.Add($r) } } }
    foreach ($r in @($removed)) {
      if (-not $Info.ContainsKey($r)) { continue }
      foreach ($lib in $Info[$r]) {
        if ($on.Contains($lib) -and -not $needed.Contains($lib) -and $Base -notcontains $lib -and $lib -ne $ModName -and $protect -notcontains $lib) {
          [void]$on.Remove($lib); [void]$removed.Add($lib); $changed = $true
        }
      }
    }
  } while ($changed)
  return @($on)
}
function Get-RequiredClosure([string]$m) {
  $seen = [Collections.Generic.HashSet[string]]::new(); $stack = @($m)
  while ($stack.Count) {
    $x = $stack[0]; $stack = @($stack | Select-Object -Skip 1)
    if (-not $seen.Add($x)) { continue }
    if ($Info.ContainsKey($x)) { $stack += $Info[$x] }
  }
  return @($seen)
}

$Configs = [ordered]@{}
$Configs["none"] = Get-Without $Enabled $Installed
$Configs["full"] = $Enabled
if (-not $Quick) {
  foreach ($x in $Installed) {
    $keep = Get-RequiredClosure $x   # e.g. Panglia keeps Moshine on
    $Configs["only-$x"]    = Get-Without $Enabled @($Installed | Where-Object { $keep -notcontains $_ })
    $Configs["without-$x"] = Get-Without $Enabled @($x)
  }
}
# The same mod set under two names is loaded once.
$seenSets = @{}
foreach ($k in @($Configs.Keys)) {
  $sig = (@($Configs[$k]) | Sort-Object) -join ","
  if ($seenSets.ContainsKey($sig)) { $Configs.Remove($k); Write-Host "($k is the same mod set as $($seenSets[$sig]))" }
  else { $seenSets[$sig] = $k }
}
Write-Host "Optional dependencies tested: $($Installed -join ', ')"
if ($Untested.Count) { Write-Host "Not installed, NOT tested: $($Untested -join ', ')" -ForegroundColor Yellow }
Write-Host "$($Configs.Count) configurations"

# ─── Run ────────────────────────────────────────────────────────────────────────
$AllNames = @($RealList | ForEach-Object { $_.name }) + @($Info.Keys) | Sort-Object -Unique
function Invoke-Factorio([string]$name, [string]$phase, [string[]]$fargs) {
  & $FactorioExe --config "$WorkDir\config.ini" --mod-directory $Mods @fargs | Out-Null
  $code = $LASTEXITCODE
  $log = "$Logs\$name.$phase.log"
  Copy-Item "$Out\factorio-current.log" $log -Force
  $errs = @(Select-String -Path $log -CaseSensitive -Pattern '\bError\b|Failed to load mods' |
            ForEach-Object { $_.Line.Trim() })
  if ($code -ne 0 -or $errs.Count) {
    $detail = if ($errs.Count) { ($errs | Select-Object -First 2) -join " | " } else { "exit code $code" }
    return "FAIL ($phase): $detail"
  }
  return $null
}

$Results = [ordered]@{}
$i = 0
foreach ($name in $Configs.Keys) {
  $i++
  Write-Host ("[{0}/{1}] {2} ... " -f $i, $Configs.Count, $name) -NoNewline
  $on = $Configs[$name]
  # Keep version pins from the real mod list, or Factorio loads the newest installed zip.
  $list = @{ mods = @($AllNames | ForEach-Object {
    $entry = @{ name = $_; enabled = ($on -contains $_) }
    if ($Pinned.ContainsKey($_)) { $entry.version = $Pinned[$_] }
    $entry
  }) }
  [IO.File]::WriteAllText("$Mods\mod-list.json", ($list | ConvertTo-Json -Depth 4))
  $save = "$WorkDir\$name.zip"
  $r = Invoke-Factorio $name "create" @("--create", $save)
  if (-not $r) { $r = Invoke-Factorio $name "ticks" @("--benchmark", $save, "--benchmark-ticks", "$Ticks") }
  if ($r) { Write-Host $r -ForegroundColor Red } else { Write-Host "ok" -ForegroundColor Green }
  $Results[$name] = if ($r) { $r } else { "ok" }
}

# ─── Summary ────────────────────────────────────────────────────────────────────
$failed = @($Results.Keys | Where-Object { $Results[$_] -ne "ok" })
$lcFail = $LuacheckResult -like "FAIL*"
Write-Step "Summary ($ModName $($TestInfo.version), $([int]((Get-Date) - $Started).TotalMinutes) min)"
Write-Host "luacheck: $LuacheckResult"
foreach ($k in $Results.Keys) { Write-Host ("  {0,-34} {1}" -f $k, $Results[$k]) }
if ($Untested.Count) { Write-Host "Not tested (not installed): $($Untested -join ', ')" -ForegroundColor Yellow }
Write-Host "Logs: $Logs"
if ($failed.Count -or $lcFail) { Write-Host "RELEASE CHECK FAILED" -ForegroundColor Red; exit 1 }
Write-Host "RELEASE CHECK PASSED" -ForegroundColor Green; exit 0
