$ErrorActionPreference = "Stop"

$RepoRaw = if ($env:LABKITS_REPO_RAW) { $env:LABKITS_REPO_RAW } else { "https://raw.githubusercontent.com/mindify-ai/LabKits/main" }
$LabKitsHome = if ($env:LABKITS_HOME) { $env:LABKITS_HOME } else { Join-Path $HOME ".labkits" }
$CodexHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME ".codex" }
$InstallCodex = if ($env:LABKITS_INSTALL_CODEX) { $env:LABKITS_INSTALL_CODEX } else { "1" }

$SkillRels = @(
  "skills/paper-reading/cothinking.skill",
  "skills/math-understanding/math-knowledge-graph.skill",
  "skills/agentic-simulation/agentic-solution-search.skill",
  "skills/paper-writing/latex-paper-writing.skill",
  "skills/ml-training/fine-tune-hyperparameter-search.skill",
  "skills/experiment-design/hypothesis-experiment-loop.skill"
)
$HarnessRel = "agent-harness/LABKITS.md"
$TempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("labkits-" + [System.Guid]::NewGuid().ToString())
New-Item -ItemType Directory -Force -Path $TempDir | Out-Null

try {
  $InstallHarnessDir = Join-Path $LabKitsHome "agent-harness"
  New-Item -ItemType Directory -Force -Path $InstallHarnessDir | Out-Null
  Invoke-RestMethod -Uri "$RepoRaw/$HarnessRel" -OutFile (Join-Path $InstallHarnessDir "LABKITS.md")

  if ($InstallCodex -eq "1") {
    $CodexSkills = Join-Path $CodexHome "skills"
    New-Item -ItemType Directory -Force -Path $CodexSkills | Out-Null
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

    if ($InstallCodex -eq "1") {
      $CodexSkillDir = Join-Path $CodexSkills $SkillName
      if (Test-Path $CodexSkillDir) {
        Remove-Item $CodexSkillDir -Recurse -Force
      }
      Expand-Archive -Path $SkillZip -DestinationPath $CodexSkills -Force
    }
  }

  Write-Host "LabKits installed."
  Write-Host ""
  Write-Host "Home: $LabKitsHome"
  Write-Host "Skills: $($InstalledSkills -join ', ')"
  Write-Host "Agent harness: $(Join-Path $InstallHarnessDir 'LABKITS.md')"
  Write-Host "Codex skills: $(Join-Path $CodexHome 'skills')"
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
