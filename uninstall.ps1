[CmdletBinding()]
param(
    [string[]]$Targets = @("codex", "claude", "copilot", "antigravity", "opencode", "acpx"),
    [switch]$DryRun,
    [Alias("InstallCodexLegacySkills")]
    [switch]$IncludeCodexLegacySkills
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Get-ProfileRoot {
    param(
        [string]$EnvironmentName,
        [string]$DefaultLeaf
    )

    $value = [Environment]::GetEnvironmentVariable($EnvironmentName)
    if ([string]::IsNullOrWhiteSpace($value)) {
        return (Join-Path $script:UserProfile $DefaultLeaf)
    }

    return $value
}

function Get-FullPath {
    param([string]$Path)

    if (Test-Path -LiteralPath $Path) {
        return (Resolve-Path -LiteralPath $Path).ProviderPath.TrimEnd("\")
    }

    return ([System.IO.Path]::GetFullPath($Path)).TrimEnd("\")
}

function Get-ReparseTarget {
    param([System.IO.FileSystemInfo]$Item)

    if (($Item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -eq 0) {
        return $null
    }

    $target = $Item.Target
    if ($target -is [array]) {
        $target = $target[0]
    }

    if ([string]::IsNullOrWhiteSpace($target)) {
        return $null
    }

    return $target
}

function Resolve-LinkTargetPath {
    param(
        [string]$LinkPath,
        [string]$Target
    )

    if ([System.IO.Path]::IsPathRooted($Target)) {
        return Get-FullPath $Target
    }

    $linkParent = Split-Path -Parent ([System.IO.Path]::GetFullPath($LinkPath))
    return Get-FullPath (Join-Path $linkParent $Target)
}

function Remove-LinkIfOwned {
    param(
        [Parameter(Mandatory = $true)][string]$Source,
        [Parameter(Mandatory = $true)][string]$Destination
    )

    $destinationFull = [System.IO.Path]::GetFullPath($Destination)
    $existing = Get-Item -LiteralPath $destinationFull -Force -ErrorAction SilentlyContinue
    if ($null -eq $existing) {
        Write-Host "MISS    $destinationFull"
        return
    }

    $target = Get-ReparseTarget $existing
    if ($null -eq $target) {
        Write-Host "SKIP    $destinationFull is not a link"
        return
    }

    $sourceFull = Get-FullPath $Source
    $targetFull = Resolve-LinkTargetPath -LinkPath $destinationFull -Target $target
    if ($targetFull -ine $sourceFull) {
        Write-Host "SKIP    $destinationFull points elsewhere: $targetFull"
        return
    }

    Write-Host "REMOVE  $destinationFull"
    if (-not $DryRun) {
        Remove-Item -LiteralPath $destinationFull -Force
    }
}

function Test-LinkOwned {
    param(
        [Parameter(Mandatory = $true)][string]$Source,
        [Parameter(Mandatory = $true)][string]$Destination
    )

    $destinationFull = [System.IO.Path]::GetFullPath($Destination)
    $existing = Get-Item -LiteralPath $destinationFull -Force -ErrorAction SilentlyContinue
    if ($null -eq $existing) {
        return $false
    }

    $target = Get-ReparseTarget $existing
    if ($null -eq $target) {
        return $false
    }

    $sourceFull = Get-FullPath $Source
    $targetFull = Resolve-LinkTargetPath -LinkPath $destinationFull -Target $target
    return $targetFull -ieq $sourceFull
}

function Get-LegacyChildLinks {
    param(
        [string]$SourceDirectory,
        [Parameter(Mandatory = $true)][ValidateSet("File", "Directory")][string]$Kind,
        [string]$Filter = "*",
        [string]$DestinationExtension,
        [string[]]$ExcludeNames = @()
    )

    if (-not (Test-Path -LiteralPath $SourceDirectory)) {
        return @()
    }

    $items = if ($Kind -eq "File") {
        Get-ChildItem -LiteralPath $SourceDirectory -File -Filter $Filter -Force
    }
    else {
        Get-ChildItem -LiteralPath $SourceDirectory -Directory -Force
    }

    return @($items |
        Where-Object { $ExcludeNames -notcontains $_.Name } |
        ForEach-Object {
            $destinationName = if ([string]::IsNullOrWhiteSpace($DestinationExtension)) {
                $_.Name
            }
            else {
                "$($_.BaseName)$DestinationExtension"
            }

            [pscustomobject]@{
                Source = $_.FullName
                DestinationName = $destinationName
            }
        })
}

function Remove-DirectoryLinks {
    param(
        [string]$DestinationDirectory,
        [string]$SourceDirectory,
        [object[]]$LegacyLinks = @()
    )

    $destinationFull = [System.IO.Path]::GetFullPath($DestinationDirectory)
    $existing = Get-Item -LiteralPath $destinationFull -Force -ErrorAction SilentlyContinue
    if ($null -eq $existing) {
        Write-Host "MISS    $destinationFull"
        return
    }

    if ($null -ne (Get-ReparseTarget $existing)) {
        Remove-LinkIfOwned -Source $SourceDirectory -Destination $DestinationDirectory
        return
    }

    if (-not $existing.PSIsContainer) {
        Write-Host "SKIP    $destinationFull is not a link"
        return
    }

    foreach ($legacyLink in @($LegacyLinks)) {
        $destination = Join-Path $DestinationDirectory $legacyLink.DestinationName
        Remove-LinkIfOwned -Source $legacyLink.Source -Destination $destination
    }
}

# Removes the variable only when install.ps1 left its marker and the value is still the one it set.
function Remove-AcpxEnvironment {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][string]$MarkerPath
    )

    if (-not (Test-Path -LiteralPath $MarkerPath)) {
        Write-Host "MISS    $Name has no installer marker"
        return
    }

    if ([Environment]::GetEnvironmentVariable($Name, "User") -eq "1") {
        Write-Host "ENV     remove $Name (user environment)"
        if (-not $DryRun) {
            [Environment]::SetEnvironmentVariable($Name, $null, "User")
        }
    }
    else {
        Write-Host "KEEP    $Name was changed outside this installer"
    }

    Write-Host "REMOVE  $MarkerPath"
    if (-not $DryRun) {
        Remove-Item -LiteralPath $MarkerPath -Force
    }
}

$script:UserProfile = [Environment]::GetFolderPath("UserProfile")
if ([string]::IsNullOrWhiteSpace($script:UserProfile)) {
    $script:UserProfile = $env:USERPROFILE
}

$repoRoot = $PSScriptRoot
$policySource = Join-Path $repoRoot "settings\AGENTS.md"
$claudePolicySource = Join-Path $repoRoot "settings\CLAUDE.md"
$skillsSource = Join-Path $repoRoot "settings\skills"
$referencesSource = Join-Path $repoRoot "settings\references"
$sharedAgentsSource = Join-Path $repoRoot "settings\agents\shared"
$codexAgentsSource = Join-Path $repoRoot "settings\agents\codex"
$acpxSource = Join-Path $repoRoot "settings\acpx"

$legacySkillLinks = Get-LegacyChildLinks -SourceDirectory $skillsSource -Kind Directory
$legacyCodexAgentLinks = Get-LegacyChildLinks -SourceDirectory $codexAgentsSource -Kind File -Filter "*.toml"
$legacySharedAgentLinks = Get-LegacyChildLinks -SourceDirectory $sharedAgentsSource -Kind File -Filter "*.agent.md"

$validTargets = @("codex", "claude", "copilot", "antigravity", "opencode", "acpx")
$requested = @($Targets | ForEach-Object { $_.ToLowerInvariant() })
if ($requested -contains "all") {
    $requested = $validTargets
}

foreach ($target in $requested) {
    if ($validTargets -notcontains $target) {
        throw "Unknown target: $target. Valid targets: $($validTargets -join ', ')"
    }
}

$codexHome = Get-ProfileRoot -EnvironmentName "CODEX_HOME" -DefaultLeaf ".codex"
$claudeHome = Get-ProfileRoot -EnvironmentName "CLAUDE_CONFIG_DIR" -DefaultLeaf ".claude"
$copilotHome = Get-ProfileRoot -EnvironmentName "COPILOT_HOME" -DefaultLeaf ".copilot"
$antigravityHome = Get-ProfileRoot -EnvironmentName "GEMINI_CONFIG_DIR" -DefaultLeaf ".gemini"
$xdgConfigHome = Get-ProfileRoot -EnvironmentName "XDG_CONFIG_HOME" -DefaultLeaf ".config"
$opencodeHome = Join-Path $xdgConfigHome "opencode"
$sharedAgentsHome = Get-ProfileRoot -EnvironmentName "AGENTS_HOME" -DefaultLeaf ".agents"
$acpxHome = Join-Path $script:UserProfile ".acpx"

if ($requested -contains "codex") {
    Remove-LinkIfOwned -Source $policySource -Destination (Join-Path $codexHome "AGENTS.md")
    Remove-DirectoryLinks -SourceDirectory $referencesSource -DestinationDirectory (Join-Path $codexHome "references")
    Remove-DirectoryLinks -SourceDirectory $codexAgentsSource -DestinationDirectory (Join-Path $codexHome "agents") -LegacyLinks $legacyCodexAgentLinks

    if ($IncludeCodexLegacySkills) {
        Remove-DirectoryLinks -SourceDirectory $skillsSource -DestinationDirectory (Join-Path $codexHome "skills") -LegacyLinks $legacySkillLinks
    }
}

if ($requested -contains "claude") {
    Remove-LinkIfOwned -Source $policySource -Destination (Join-Path $claudeHome "AGENTS.md")
    $claudePolicyDestination = Join-Path $claudeHome "CLAUDE.md"
    Remove-LinkIfOwned -Source $claudePolicySource -Destination $claudePolicyDestination
    Remove-LinkIfOwned -Source $policySource -Destination $claudePolicyDestination
    Remove-DirectoryLinks -SourceDirectory $referencesSource -DestinationDirectory (Join-Path $claudeHome "references")
    Remove-DirectoryLinks -SourceDirectory $skillsSource -DestinationDirectory (Join-Path $claudeHome "skills") -LegacyLinks $legacySkillLinks
    Remove-DirectoryLinks -SourceDirectory $sharedAgentsSource -DestinationDirectory (Join-Path $claudeHome "agents") -LegacyLinks $legacySharedAgentLinks
}

if ($requested -contains "copilot") {
    Remove-LinkIfOwned -Source $policySource -Destination (Join-Path $copilotHome "copilot-instructions.md")
    Remove-DirectoryLinks -SourceDirectory $referencesSource -DestinationDirectory (Join-Path $copilotHome "references")
    Remove-DirectoryLinks -SourceDirectory $skillsSource -DestinationDirectory (Join-Path $copilotHome "skills") -LegacyLinks $legacySkillLinks
    Remove-DirectoryLinks -SourceDirectory $sharedAgentsSource -DestinationDirectory (Join-Path $copilotHome "agents") -LegacyLinks $legacySharedAgentLinks
}

if ($requested -contains "antigravity") {
    Remove-LinkIfOwned -Source $policySource -Destination (Join-Path $antigravityHome "GEMINI.md")
    Remove-DirectoryLinks -SourceDirectory $referencesSource -DestinationDirectory (Join-Path $antigravityHome "references")
    Remove-DirectoryLinks -SourceDirectory $skillsSource -DestinationDirectory (Join-Path $antigravityHome "skills") -LegacyLinks $legacySkillLinks
    Remove-DirectoryLinks -SourceDirectory $sharedAgentsSource -DestinationDirectory (Join-Path $antigravityHome "agents") -LegacyLinks $legacySharedAgentLinks
}

if ($requested -contains "opencode") {
    Remove-LinkIfOwned -Source $policySource -Destination (Join-Path $opencodeHome "AGENTS.md")
}

if (($requested -contains "codex") -or ($requested -contains "opencode")) {
    $codexPolicyInstalled = ($requested -notcontains "codex") -and
        (Test-LinkOwned -Source $policySource -Destination (Join-Path $codexHome "AGENTS.md"))
    $opencodePolicyInstalled = ($requested -notcontains "opencode") -and
        (Test-LinkOwned -Source $policySource -Destination (Join-Path $opencodeHome "AGENTS.md"))
    $sharedSkillsDestination = Join-Path $sharedAgentsHome "skills"

    if ($codexPolicyInstalled -or $opencodePolicyInstalled) {
        Write-Host "KEEP    $sharedSkillsDestination is used by another installed target"
    }
    else {
        Remove-DirectoryLinks -SourceDirectory $skillsSource -DestinationDirectory $sharedSkillsDestination -LegacyLinks $legacySkillLinks
    }
}

if ($requested -contains "acpx") {
    Remove-LinkIfOwned -Source (Join-Path $acpxSource "config.json") -Destination (Join-Path $acpxHome "config.json")
    Remove-LinkIfOwned -Source (Join-Path $acpxSource "policies") -Destination (Join-Path $acpxHome "policies")
    Remove-AcpxEnvironment -Name "ACPX_CLAUDE_INCLUDE_USER_SETTINGS" -MarkerPath (Join-Path $acpxHome ".agents-settings-env")
}
