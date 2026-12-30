[CmdletBinding()]
param(
    [ValidateSet("Install", "Uninstall")]
    [string]$Action = "Install",
    [string]$MarkerPath,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# acpx reads this from its own environment; config.json has no equivalent key.
$acpxEnvName = "ACPX_CLAUDE_INCLUDE_USER_SETTINGS"

$userProfile = [Environment]::GetFolderPath("UserProfile")
if ([string]::IsNullOrWhiteSpace($userProfile)) {
    $userProfile = $env:USERPROFILE
}
if ([string]::IsNullOrWhiteSpace($MarkerPath)) {
    $MarkerPath = Join-Path $userProfile ".acpx\.agents-settings-env"
}

function Install-AcpxCli {
    $installHint = "Install Node.js >= 22.13 with npm, then run: npm install -g acpx"

    if ($null -ne (Get-Command acpx -ErrorAction SilentlyContinue)) {
        Write-Host "OK      acpx $(acpx --version)"
        return
    }

    if ($null -eq (Get-Command node -ErrorAction SilentlyContinue) -or $null -eq (Get-Command npm -ErrorAction SilentlyContinue)) {
        Write-Host "NOTE    acpx not found and npm is unavailable. $installHint"
        return
    }

    # Drop the "v" prefix and any prerelease suffix, which [version] cannot parse.
    $nodeVersionText = "$(node --version)"
    $nodeVersion = $null
    $nodeVersionParsed = [version]::TryParse((($nodeVersionText -replace '^v') -split '[-+]')[0], [ref]$nodeVersion)
    if (-not $nodeVersionParsed -or $nodeVersion -lt [version]"22.13.0") {
        Write-Host "NOTE    acpx not found and Node.js '$nodeVersionText' is unsupported. $installHint"
        return
    }

    if ($DryRun) {
        Write-Host "INSTALL acpx (npm install -g acpx, after confirmation)"
        return
    }

    if (-not [Environment]::UserInteractive -or [Console]::IsInputRedirected) {
        Write-Host "NOTE    acpx not found. Run: npm install -g acpx"
        return
    }

    try {
        $reply = Read-Host "Install acpx globally with npm? [Y/n]"
    }
    catch {
        # Read-Host throws under -NonInteractive.
        Write-Host "NOTE    acpx not found. Run: npm install -g acpx"
        return
    }

    if ($reply -match '^\s*(y|yes)?\s*$') {
        npm install -g acpx
        if ($LASTEXITCODE -ne 0) {
            throw "npm install -g acpx failed with exit code $LASTEXITCODE"
        }
    }
    else {
        Write-Host "SKIP    acpx install declined. Run: npm install -g acpx"
    }
}

# A user environment variable carries no ownership mark, so the marker file records that this installer set it.
function Install-AcpxEnvironment {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][string]$Path
    )

    $current = [Environment]::GetEnvironmentVariable($Name, "User")
    if ($current -eq "1" -and (Test-Path -LiteralPath $Path)) {
        Write-Host "OK      $Name=1 (user environment)"
        return
    }

    if (-not [string]::IsNullOrEmpty($current)) {
        Write-Host "KEEP    $Name is already set outside this installer"
        return
    }

    Write-Host "ENV     $Name=1 (user environment)"
    if ($DryRun) {
        return
    }

    [Environment]::SetEnvironmentVariable($Name, "1", "User")
    New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null
    Set-Content -LiteralPath $Path -Value "$Name=1 was set by agents-settings install.ps1"
    Write-Host "NOTE    Restart open shells and agent sessions to load $Name"
}

# Removes the variable only when install.ps1 left its marker and the value is still the one it set.
function Remove-AcpxEnvironment {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][string]$Path
    )

    if (-not (Test-Path -LiteralPath $Path)) {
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

    Write-Host "REMOVE  $Path"
    if (-not $DryRun) {
        Remove-Item -LiteralPath $Path -Force
    }
}

if ($Action -eq "Install") {
    Install-AcpxCli
    Install-AcpxEnvironment -Name $acpxEnvName -Path $MarkerPath
}
else {
    Remove-AcpxEnvironment -Name $acpxEnvName -Path $MarkerPath
}
