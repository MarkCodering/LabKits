# LabKits installer for Windows PowerShell and PowerShell 7.
#
#   irm https://raw.githubusercontent.com/MarkCodering/LabKits/main/scripts/install.ps1 | iex
#   .\scripts\install.ps1 [-Only <skill,skill>] [-List] [-Uninstall]
#
# Run from a cloned checkout it installs the local files; piped from irm it
# downloads them from LABKITS_REPO_RAW. Under `irm | iex` there are no
# parameters, so use the environment instead: $env:LABKITS_SKILLS = "cothinking"
# to pick skills, $env:LABKITS_UNINSTALL = "1" to uninstall.
param(
  [string]$Only = $env:LABKITS_SKILLS,
  [switch]$List,
  [switch]$Uninstall
)

$ErrorActionPreference = "Stop"

function Get-EnvOrDefault {
  param([string]$Name, [string]$Default)
  $value = [Environment]::GetEnvironmentVariable($Name)
  if ([string]::IsNullOrEmpty($value)) { return $Default }
  return $value
}

$RepoRaw = Get-EnvOrDefault -Name "LABKITS_REPO_RAW" -Default "https://raw.githubusercontent.com/MarkCodering/LabKits/main"
$LabKitsHome = Get-EnvOrDefault -Name "LABKITS_HOME" -Default (Join-Path $HOME ".labkits")
if ($env:LABKITS_UNINSTALL -eq "1") { $Uninstall = $true }

$IndexRel = "skills/index.txt"
$HarnessRel = "agent-harness/LABKITS.md"
$MarkerName = ".labkits"

# Harness registry. Every harness here loads a plain Agent Skills directory (a
# folder holding SKILL.md), so supporting another one is a single new entry.
# The install flag is "1" (always install), "0" (never install), or "auto"
# (install only when the harness home directory already exists).
$HarnessRegistry = @(
  @{ Name = "claude"; HomeEnv = "CLAUDE_HOME"; DefaultHome = (Get-EnvOrDefault -Name "CLAUDE_CONFIG_DIR" -Default (Join-Path $HOME ".claude")); Subdir = "skills"; FlagEnv = "LABKITS_INSTALL_CLAUDE"; DefaultFlag = "auto" },
  @{ Name = "codex"; HomeEnv = "CODEX_HOME"; DefaultHome = (Join-Path $HOME ".codex"); Subdir = "skills"; FlagEnv = "LABKITS_INSTALL_CODEX"; DefaultFlag = "auto" },
  @{ Name = "gemini"; HomeEnv = "GEMINI_HOME"; DefaultHome = (Join-Path $HOME ".gemini"); Subdir = "skills"; FlagEnv = "LABKITS_INSTALL_GEMINI"; DefaultFlag = "auto" },
  @{ Name = "agents"; HomeEnv = "LABKITS_AGENTS_HOME"; DefaultHome = (Join-Path $HOME ".agents"); Subdir = "skills"; FlagEnv = "LABKITS_INSTALL_AGENTS"; DefaultFlag = "0" }
)

# Use local files only when this script is a real file inside a checkout.
$RepoRoot = $null
if ($PSScriptRoot) { $RepoRoot = Split-Path -Parent $PSScriptRoot }

# Copy a repo-relative file from the checkout, or download it.
function Get-LabKitsFile {
  param([string]$Rel, [string]$Destination)
  if ($RepoRoot) {
    $local = Join-Path $RepoRoot $Rel
    if (Test-Path $local -PathType Leaf) {
      Copy-Item $local $Destination -Force
      return
    }
  }
  Invoke-WebRequest -Uri "$RepoRaw/$Rel" -OutFile $Destination -UseBasicParsing
}

# Read metadata.version from a SKILL.md frontmatter block, or return 0.0.0.
function Get-SkillVersion {
  param([string]$SkillMdPath)
  $fences = 0
  foreach ($line in (Get-Content -Path $SkillMdPath)) {
    if ($line -match '^---\s*$') {
      $fences++
      if ($fences -ge 2) { break }
      continue
    }
    if ($fences -eq 1 -and $line -match '^\s+version:\s*(.+)$') {
      return ($Matches[1] -replace '["''\s]', '')
    }
  }
  return "0.0.0"
}

# Earlier LabKits builds installed each skill as a Gemini CLI extension that kept the whole
# SKILL.md in context for every session. Gemini CLI now loads Agent Skills
# natively, so remove that generated extension when we find one.
function Remove-LegacyGeminiExtension {
  param([string]$GeminiHome, [string]$SkillName)
  $legacy = Join-Path (Join-Path $GeminiHome "extensions") $SkillName
  $isLabKitsExtension = (Test-Path (Join-Path $legacy "gemini-extension.json")) -and
    (Test-Path (Join-Path $legacy "GEMINI.md")) -and
    (Test-Path (Join-Path $legacy "SKILL.md"))
  if ($isLabKitsExtension) {
    Remove-Item $legacy -Recurse -Force
    Write-Host "Removed the old LabKits Gemini extension at $legacy"
  }
}

function Remove-IfEmpty {
  param([string]$Path)
  if ((Test-Path $Path -PathType Container) -and -not (Get-ChildItem -Path $Path -Force | Select-Object -First 1)) {
    Remove-Item $Path -Force
  }
}

$TempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("labkits-" + [System.Guid]::NewGuid().ToString())
New-Item -ItemType Directory -Force -Path $TempDir | Out-Null

try {
  # --- Resolve the skill list -------------------------------------------------

  $IndexFile = Join-Path $TempDir "index.txt"
  $InstalledIndex = Join-Path $LabKitsHome $IndexRel
  if ($Uninstall -and (Test-Path $InstalledIndex -PathType Leaf)) {
    # Prefer the index recorded at install time: it names what was installed.
    Copy-Item $InstalledIndex $IndexFile -Force
  } else {
    Get-LabKitsFile -Rel $IndexRel -Destination $IndexFile
  }

  $SkillRels = @()
  foreach ($line in (Get-Content -Path $IndexFile)) {
    $entry = ($line -replace '#.*$', '').Trim()
    if (-not $entry) { continue }
    # The index may come from the network: accept only the expected path shape.
    if ($entry -cnotmatch '^skills/[a-z0-9][a-z0-9-]*/[a-z0-9][a-z0-9-]*\.skill$') {
      throw "Unexpected entry in ${IndexRel}: $entry"
    }
    $SkillRels += $entry
  }
  if ($SkillRels.Count -eq 0) { throw "No skills listed in $IndexRel" }

  if ($List) {
    Write-Host "Available LabKits skills:"
    foreach ($rel in $SkillRels) {
      $parts = $rel -split '/'
      Write-Host ("  {0,-34} {1}" -f ($parts[2] -replace '\.skill$', ''), $parts[1])
    }
    return
  }

  if ($Only) {
    $available = $SkillRels | ForEach-Object { ($_ -split '/')[2] -replace '\.skill$', '' }
    $wanted = @()
    foreach ($name in ($Only -split '[,\s]+' | Where-Object { $_ })) {
      $match = $SkillRels | Where-Object { (($_ -split '/')[2] -replace '\.skill$', '') -eq $name }
      if (-not $match) { throw "Unknown skill: $name (available: $($available -join ' '))" }
      $wanted += $match
    }
    if ($wanted.Count -eq 0) { throw "Only was given but named no skills" }
    $SkillRels = $wanted
  }

  # --- Resolve harnesses ------------------------------------------------------

  $GeminiHome = $null
  foreach ($h in $HarnessRegistry) {
    $h.Home = Get-EnvOrDefault -Name $h.HomeEnv -Default $h.DefaultHome
    $flag = Get-EnvOrDefault -Name $h.FlagEnv -Default $h.DefaultFlag
    if ($flag -eq "auto") {
      $flag = if (Test-Path $h.Home -PathType Container) { "1" } else { "0" }
    }
    $h.Enabled = ($flag -eq "1")
    $h.Dest = Join-Path $h.Home $h.Subdir
    if ($h.Name -eq "gemini") { $GeminiHome = $h.Home }
  }

  # --- Uninstall --------------------------------------------------------------

  if ($Uninstall) {
    $removed = 0
    foreach ($rel in $SkillRels) {
      $skillName = ($rel -split '/')[2] -replace '\.skill$', ''
      foreach ($h in $HarnessRegistry) {
        $target = Join-Path $h.Dest $skillName
        if (Test-Path (Join-Path $target $MarkerName) -PathType Leaf) {
          Remove-Item $target -Recurse -Force
          Write-Host "Removed $target"
          $removed++
        } elseif (Test-Path $target) {
          Write-Host "Skipped $target (no $MarkerName marker, so LabKits did not install it; delete it by hand if you want it gone)"
        }
      }
      Remove-LegacyGeminiExtension -GeminiHome $GeminiHome -SkillName $skillName
      $archive = Join-Path $LabKitsHome $rel
      if (Test-Path $archive -PathType Leaf) { Remove-Item $archive -Force }
    }

    if (-not $Only) {
      foreach ($file in @($InstalledIndex, (Join-Path $LabKitsHome $HarnessRel))) {
        if (Test-Path $file -PathType Leaf) { Remove-Item $file -Force }
      }
    }
    # Drop directories this installer created, but only once they are empty.
    $skillsRoot = Join-Path $LabKitsHome "skills"
    if (Test-Path $skillsRoot -PathType Container) {
      Get-ChildItem -Path $skillsRoot -Directory -Force | ForEach-Object { Remove-IfEmpty -Path $_.FullName }
    }
    Remove-IfEmpty -Path $skillsRoot
    Remove-IfEmpty -Path (Join-Path $LabKitsHome "agent-harness")
    Remove-IfEmpty -Path $LabKitsHome

    Write-Host "LabKits uninstalled ($removed skill folder(s) removed)."
    return
  }

  # --- Install ----------------------------------------------------------------

  Add-Type -AssemblyName System.IO.Compression.FileSystem

  $InstallHarnessDir = Join-Path $LabKitsHome "agent-harness"
  New-Item -ItemType Directory -Force -Path $InstallHarnessDir | Out-Null
  New-Item -ItemType Directory -Force -Path (Join-Path $LabKitsHome "skills") | Out-Null
  Get-LabKitsFile -Rel $HarnessRel -Destination (Join-Path $InstallHarnessDir "LABKITS.md")
  Copy-Item $IndexFile $InstalledIndex -Force

  $InstalledSkills = @()
  foreach ($rel in $SkillRels) {
    $skillName = ($rel -split '/')[2] -replace '\.skill$', ''
    $skillZip = Join-Path $TempDir "$skillName.skill"
    Get-LabKitsFile -Rel $rel -Destination $skillZip

    # Every entry must live under <skillName>/ so an archive cannot write elsewhere.
    $zip = [System.IO.Compression.ZipFile]::OpenRead($skillZip)
    try {
      foreach ($entry in $zip.Entries) {
        if (-not $entry.FullName.StartsWith("$skillName/")) {
          throw "Skill archive $rel contains entries outside $skillName/"
        }
      }
    } finally {
      $zip.Dispose()
    }

    $installPath = Join-Path $LabKitsHome $rel
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $installPath) | Out-Null
    Copy-Item $skillZip $installPath -Force

    $extractDir = Join-Path $TempDir "extract-$skillName"
    [System.IO.Compression.ZipFile]::ExtractToDirectory($skillZip, $extractDir)
    $skillSourceDir = Join-Path $extractDir $skillName
    $version = Get-SkillVersion -SkillMdPath (Join-Path $skillSourceDir "SKILL.md")
    Set-Content -Path (Join-Path $skillSourceDir $MarkerName) -Value @("skill=$skillName", "version=$version")

    foreach ($h in $HarnessRegistry) {
      if (-not $h.Enabled) { continue }
      New-Item -ItemType Directory -Force -Path $h.Dest | Out-Null
      $target = Join-Path $h.Dest $skillName
      if (Test-Path $target) { Remove-Item $target -Recurse -Force }
      Copy-Item $skillSourceDir $target -Recurse -Force
      if ($h.Name -eq "gemini") {
        Remove-LegacyGeminiExtension -GeminiHome $GeminiHome -SkillName $skillName
      }
    }

    $InstalledSkills += "$skillName $version"
  }

  Write-Host "LabKits installed."
  Write-Host ""
  Write-Host "Home: $LabKitsHome"
  Write-Host "Skills:"
  foreach ($skill in $InstalledSkills) { Write-Host "  - $skill" }
  Write-Host "Generic harness: $(Join-Path $InstallHarnessDir 'LABKITS.md')"
  Write-Host "Installed for:"
  $enabledHarnesses = @($HarnessRegistry | Where-Object { $_.Enabled })
  if ($enabledHarnesses.Count -eq 0) {
    Write-Host "  (none detected; set LABKITS_INSTALL_CLAUDE, LABKITS_INSTALL_CODEX, or"
    Write-Host "   LABKITS_INSTALL_GEMINI to 1 to install anyway, or use the generic harness file above)"
  }
  foreach ($h in $enabledHarnesses) { Write-Host "  - $($h.Name): $($h.Dest)" }
  Write-Host ""
  Write-Host "Start a new agent session, then try:"
  Write-Host "  Use LabKits Cothinking to walk me through this paper: https://arxiv.org/abs/..."
  Write-Host "  Use LabKits Math Knowledge Graph to unpack this equation at Ph.D level."
  Write-Host "  Use LabKits Agentic Solution Search to explore this solution space methodically."
  Write-Host "  Use LabKits Hypothesis Experiment Loop to test and revise this hypothesis."
  Write-Host "  Use LabKits Fine-Tune Hyperparameter Search to tune this model under a small GPU budget."
  Write-Host "  Use LabKits LaTeX Paper Writing to prepare this research for NeurIPS."
}
finally {
  if (Test-Path $TempDir) {
    Remove-Item $TempDir -Recurse -Force
  }
}
