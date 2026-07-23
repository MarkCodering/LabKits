$ErrorActionPreference = "Stop"

$RepoRaw = if ($env:LABKITS_REPO_RAW) { $env:LABKITS_REPO_RAW } else { "https://raw.githubusercontent.com/mindify-ai/LabKits/main" }
$LabKitsHome = if ($env:LABKITS_HOME) { $env:LABKITS_HOME } else { Join-Path $HOME ".labkits" }

$SkillRels = @(
  "skills/paper-reading/cothinking.skill",
  "skills/math-understanding/math-knowledge-graph.skill",
  "skills/agentic-simulation/agentic-solution-search.skill",
  "skills/paper-writing/latex-paper-writing.skill",
  "skills/ml-training/fine-tune-hyperparameter-search.skill",
  "skills/experiment-design/hypothesis-experiment-loop.skill"
)
$HarnessRel = "agent-harness/LABKITS.md"

# Harness registry: to add a new native harness, append one entry here and
# implement its adapter in Install-HarnessSkill if "Copy" does not fit. No
# other part of this script needs to change.
$HarnessRegistry = @(
  @{ Name = "codex"; HomeEnv = "CODEX_HOME"; DefaultHome = (Join-Path $HOME ".codex"); Subdir = "skills"; Adapter = "Copy"; InstallFlagEnv = "LABKITS_INSTALL_CODEX" },
  @{ Name = "claude"; HomeEnv = "CLAUDE_HOME"; DefaultHome = (Join-Path $HOME ".claude"); Subdir = "skills"; Adapter = "Copy"; InstallFlagEnv = "LABKITS_INSTALL_CLAUDE" },
  @{ Name = "gemini"; HomeEnv = "GEMINI_HOME"; DefaultHome = (Join-Path $HOME ".gemini"); Subdir = "extensions"; Adapter = "GeminiExtension"; InstallFlagEnv = "LABKITS_INSTALL_GEMINI" }
)

function Get-EnvOrDefault {
  param([string]$Name, [string]$Default)
  $value = [Environment]::GetEnvironmentVariable($Name)
  if ([string]::IsNullOrEmpty($value)) { return $Default }
  return $value
}

# Strip a SKILL.md's leading YAML frontmatter and write the rest as GEMINI.md,
# the context file Gemini CLI extensions load.
function ConvertTo-GeminiContext {
  param([string]$SkillMdPath, [string]$OutPath)
  $lines = Get-Content -Path $SkillMdPath
  $result = @()
  $inFrontmatter = $false
  for ($i = 0; $i -lt $lines.Count; $i++) {
    $line = $lines[$i]
    if ($i -eq 0 -and $line -eq '---') { $inFrontmatter = $true; continue }
    if ($inFrontmatter -and $line -eq '---') { $inFrontmatter = $false; continue }
    if ($inFrontmatter) { continue }
    $result += $line
  }
  Set-Content -Path $OutPath -Value $result
}

# Install-HarnessSkill: expand $SkillZip into the given harness's native
# skill/extension layout.
function Install-HarnessSkill {
  param(
    [string]$Adapter,
    [string]$HomeDir,
    [string]$Subdir,
    [string]$SkillName,
    [string]$SkillZip,
    [string]$TempDir
  )

  $destRoot = Join-Path $HomeDir $Subdir

  switch ($Adapter) {
    "Copy" {
      $destSkillDir = Join-Path $destRoot $SkillName
      if (Test-Path $destSkillDir) { Remove-Item $destSkillDir -Recurse -Force }
      Expand-Archive -Path $SkillZip -DestinationPath $destRoot -Force
    }
    "GeminiExtension" {
      $extractDir = Join-Path $TempDir "gemini-$SkillName"
      if (Test-Path $extractDir) { Remove-Item $extractDir -Recurse -Force }
      New-Item -ItemType Directory -Force -Path $extractDir | Out-Null
      Expand-Archive -Path $SkillZip -DestinationPath $extractDir -Force

      $skillSourceDir = Join-Path $extractDir $SkillName
      $extDir = Join-Path $destRoot $SkillName
      if (Test-Path $extDir) { Remove-Item $extDir -Recurse -Force }
      New-Item -ItemType Directory -Force -Path $extDir | Out-Null
      Copy-Item (Join-Path $skillSourceDir "*") $extDir -Recurse -Force

      ConvertTo-GeminiContext -SkillMdPath (Join-Path $skillSourceDir "SKILL.md") -OutPath (Join-Path $extDir "GEMINI.md")

      $manifest = [ordered]@{
        name = $SkillName
        version = "1.0.0"
        contextFileName = "GEMINI.md"
      }
      $manifest | ConvertTo-Json | Set-Content -Path (Join-Path $extDir "gemini-extension.json")
    }
    default {
      throw "Unknown harness adapter: $Adapter"
    }
  }
}

$TempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("labkits-" + [System.Guid]::NewGuid().ToString())
New-Item -ItemType Directory -Force -Path $TempDir | Out-Null

try {
  $InstallHarnessDir = Join-Path $LabKitsHome "agent-harness"
  New-Item -ItemType Directory -Force -Path $InstallHarnessDir | Out-Null
  Invoke-RestMethod -Uri "$RepoRaw/$HarnessRel" -OutFile (Join-Path $InstallHarnessDir "LABKITS.md")

  # Resolve which harnesses are enabled and where each installs to.
  foreach ($h in $HarnessRegistry) {
    $h.Enabled = Get-EnvOrDefault -Name $h.InstallFlagEnv -Default "1"
    $h.Home = Get-EnvOrDefault -Name $h.HomeEnv -Default $h.DefaultHome
    if ($h.Enabled -eq "1") {
      New-Item -ItemType Directory -Force -Path (Join-Path $h.Home $h.Subdir) | Out-Null
    }
  }

  $InstalledSkills = @()
  foreach ($SkillRel in $SkillRels) {
    $SkillName = [System.IO.Path]::GetFileNameWithoutExtension($SkillRel)
    $SkillArchive = Join-Path $TempDir ([System.IO.Path]::GetFileName($SkillRel))
    $SkillZip = Join-Path $TempDir "$SkillName.zip"
    Invoke-RestMethod -Uri "$RepoRaw/$SkillRel" -OutFile $SkillArchive
    Copy-Item $SkillArchive $SkillZip -Force

    $InstallSkillPath = Join-Path $LabKitsHome $SkillRel
    $InstallSkillDir = Split-Path -Parent $InstallSkillPath
    New-Item -ItemType Directory -Force -Path $InstallSkillDir | Out-Null
    Copy-Item $SkillArchive $InstallSkillPath -Force
    $InstalledSkills += $SkillName

    foreach ($h in $HarnessRegistry) {
      if ($h.Enabled -eq "1") {
        Install-HarnessSkill -Adapter $h.Adapter -HomeDir $h.Home -Subdir $h.Subdir -SkillName $SkillName -SkillZip $SkillZip -TempDir $TempDir
      }
    }
  }

  Write-Host "LabKits installed."
  Write-Host ""
  Write-Host "Home: $LabKitsHome"
  Write-Host "Skills: $($InstalledSkills -join ', ')"
  Write-Host "Agent harness: $(Join-Path $InstallHarnessDir 'LABKITS.md')"
  Write-Host "Native harnesses:"
  foreach ($h in $HarnessRegistry) {
    if ($h.Enabled -eq "1") {
      Write-Host "  - $($h.Name): $(Join-Path $h.Home $h.Subdir)"
    }
  }
  Write-Host ""
  Write-Host "Try:"
  Write-Host "  Use LabKits Cothinking to walk me through this paper: https://arxiv.org/abs/..."
  Write-Host "  Use LabKits Math Knowledge Graph to unpack this equation at Ph.D level."
  Write-Host "  Use LabKits Agentic Solution Search to explore this solution space methodically."
  Write-Host "  Use LabKits LaTeX Paper Writing to prepare this research for NeurIPS."
  Write-Host "  Use LabKits Fine-Tune Hyperparameter Search to tune this model under a small GPU budget."
  Write-Host "  Use LabKits Hypothesis Experiment Loop to test and revise this hypothesis."
}
finally {
  if (Test-Path $TempDir) {
    Remove-Item $TempDir -Recurse -Force
  }
}
