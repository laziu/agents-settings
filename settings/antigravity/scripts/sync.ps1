[CmdletBinding()]
param(
    [ValidateSet("Install", "Uninstall")]
    [string]$Action = "Install",
    [string]$SettingsPath,
    [string]$HomePath,
    [switch]$DryRun,
    [switch]$RemoveManaged,
    [switch]$KeepManaged
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$permLists = @("allow", "ask", "deny")

function ConvertTo-NormalizedPath {
    param([Parameter(Mandatory = $true)][string]$Path)

    $cleaned = $Path.Replace('\', '/').TrimEnd('/')
    if ([string]::IsNullOrEmpty($cleaned)) {
        return "/"
    }
    return $cleaned
}

function Test-ListValue {
    param([object]$Value)

    return ($null -ne $Value) -and
        ($Value -is [System.Collections.IEnumerable]) -and
        -not ($Value -is [string]) -and
        -not ($Value -is [System.Collections.IDictionary])
}

function ConvertTo-OrderedValue {
    param([object]$Value)

    if ($null -eq $Value) {
        return $null
    }
    if ($Value -is [System.Collections.IDictionary]) {
        $map = [ordered]@{}
        foreach ($key in $Value.Keys) {
            $map[[string]$key] = ConvertTo-OrderedValue $Value[$key]
        }
        return $map
    }
    if ($Value -is [pscustomobject]) {
        $map = [ordered]@{}
        foreach ($prop in $Value.PSObject.Properties) {
            $map[$prop.Name] = ConvertTo-OrderedValue $prop.Value
        }
        return $map
    }
    if (($Value -is [System.Collections.IEnumerable]) -and -not ($Value -is [string])) {
        $items = New-Object System.Collections.Generic.List[object]
        foreach ($item in $Value) {
            $items.Add((ConvertTo-OrderedValue $item))
        }
        return ,$items.ToArray()
    }
    return $Value
}

function Expand-Placeholders {
    param(
        [object]$Value,
        [hashtable]$Replacements
    )

    if ($Value -is [string]) {
        $text = $Value
        foreach ($token in $Replacements.Keys) {
            $text = $text.Replace($token, $Replacements[$token])
        }
        return $text
    }
    if ($Value -is [System.Collections.IDictionary]) {
        $map = [ordered]@{}
        foreach ($key in $Value.Keys) {
            $map[$key] = Expand-Placeholders -Value $Value[$key] -Replacements $Replacements
        }
        return $map
    }
    if (($Value -is [System.Collections.IEnumerable]) -and -not ($Value -is [string])) {
        $items = New-Object System.Collections.Generic.List[object]
        foreach ($item in $Value) {
            $items.Add((Expand-Placeholders -Value $item -Replacements $Replacements))
        }
        return ,$items.ToArray()
    }
    return $Value
}

function Get-UniqueStrings {
    param([object[]]$Items)

    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    $result = New-Object 'System.Collections.Generic.List[string]'
    foreach ($item in @($Items)) {
        if ($null -eq $item) {
            continue
        }
        $text = [string]$item
        if ($seen.Add($text)) {
            $result.Add($text)
        }
    }
    return ,$result.ToArray()
}

function Read-JsonObject {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [switch]$MissingOk
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        if ($MissingOk) {
            return [ordered]@{}
        }
        throw "File not found: $Path"
    }

    $raw = Get-Content -LiteralPath $Path -Raw -Encoding UTF8
    if ([string]::IsNullOrWhiteSpace($raw)) {
        throw "Invalid JSON in ${Path}: file is empty"
    }

    $parsed = ConvertTo-OrderedValue ($raw | ConvertFrom-Json)
    if (-not ($parsed -is [System.Collections.IDictionary])) {
        throw "Expected JSON object in $Path"
    }
    return $parsed
}

function Write-JsonAtomic {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][System.Collections.IDictionary]$Data
    )

    $parent = Split-Path -Parent $Path
    if (-not [string]::IsNullOrEmpty($parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }

    $newline = [Environment]::NewLine
    $json = ($Data | ConvertTo-Json -Depth 16) + $newline
    $tmpPath = Join-Path $parent (".settings-sync." + [System.Guid]::NewGuid().ToString("N") + ".tmp")
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    try {
        [System.IO.File]::WriteAllText($tmpPath, $json, $utf8NoBom)
        Move-Item -LiteralPath $tmpPath -Destination $Path -Force
    }
    catch {
        if (Test-Path -LiteralPath $tmpPath) {
            Remove-Item -LiteralPath $tmpPath -Force -ErrorAction SilentlyContinue
        }
        throw
    }
}

function Test-ValueEqual {
    param(
        [object]$Left,
        [object]$Right
    )

    if ($null -eq $Left -or $null -eq $Right) {
        return ($null -eq $Left) -and ($null -eq $Right)
    }
    if ($Left -is [System.Collections.IDictionary] -or $Right -is [System.Collections.IDictionary]) {
        if (-not ($Left -is [System.Collections.IDictionary] -and $Right -is [System.Collections.IDictionary])) {
            return $false
        }
        if ($Left.Count -ne $Right.Count) {
            return $false
        }
        foreach ($key in $Left.Keys) {
            if (-not $Right.Contains($key) -or -not (Test-ValueEqual $Left[$key] $Right[$key])) {
                return $false
            }
        }
        return $true
    }
    if ((Test-ListValue $Left) -or (Test-ListValue $Right)) {
        if (-not ((Test-ListValue $Left) -and (Test-ListValue $Right))) {
            return $false
        }
        $leftItems = @($Left)
        $rightItems = @($Right)
        if ($leftItems.Length -ne $rightItems.Length) {
            return $false
        }
        for ($i = 0; $i -lt $leftItems.Length; $i++) {
            if (-not (Test-ValueEqual $leftItems[$i] $rightItems[$i])) {
                return $false
            }
        }
        return $true
    }
    if ($Left.GetType() -ne $Right.GetType()) {
        return $false
    }
    if ($Left -is [string]) {
        return [string]::Equals($Left, $Right, [System.StringComparison]::Ordinal)
    }
    return $Left.Equals($Right)
}

$policyDir = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($HomePath)) {
    $HomePath = [Environment]::GetFolderPath("UserProfile")
    if ([string]::IsNullOrWhiteSpace($HomePath)) {
        $HomePath = $env:USERPROFILE
    }
}
$geminiConfigDir = $env:GEMINI_CONFIG_DIR
if ([string]::IsNullOrWhiteSpace($geminiConfigDir)) {
    $geminiConfigDir = Join-Path $HomePath ".gemini"
}
if ([string]::IsNullOrWhiteSpace($SettingsPath)) {
    $SettingsPath = Join-Path $geminiConfigDir "antigravity-cli\settings.json"
}
$SettingsPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($SettingsPath)
$markerPath = Join-Path (Split-Path -Parent $SettingsPath) ".agents-settings-managed.json"

if ($Action -eq "Install") {
    $tempPath = if (-not [string]::IsNullOrWhiteSpace($env:TEMP)) { $env:TEMP } else { [System.IO.Path]::GetTempPath() }
    $replacements = @{
        "{{HOME}}" = ConvertTo-NormalizedPath $HomePath
        "{{TEMP}}" = ConvertTo-NormalizedPath $tempPath
    }

    $sources = @(
        (Read-JsonObject -Path (Join-Path $policyDir "common.json")),
        (Read-JsonObject -Path (Join-Path $policyDir "windows.json"))
    )

    $desiredScalars = [ordered]@{}
    $desiredPermRaw = @{}
    foreach ($name in $permLists) {
        $desiredPermRaw[$name] = New-Object 'System.Collections.Generic.List[string]'
    }

    foreach ($source in $sources) {
        $resolved = Expand-Placeholders -Value $source -Replacements $replacements
        foreach ($key in $resolved.Keys) {
            if ($key -eq "permissions") {
                $permBlock = $resolved[$key]
                if ($permBlock -is [System.Collections.IDictionary]) {
                    foreach ($listName in $permLists) {
                        if ($permBlock.Contains($listName)) {
                            foreach ($entry in @($permBlock[$listName])) {
                                $desiredPermRaw[$listName].Add([string]$entry)
                            }
                        }
                    }
                }
            }
            else {
                $desiredScalars[$key] = $resolved[$key]
            }
        }
    }

    $desiredPerms = [ordered]@{}
    foreach ($listName in $permLists) {
        $unique = Get-UniqueStrings $desiredPermRaw[$listName].ToArray()
        if ($unique.Length -gt 0) {
            $desiredPerms[$listName] = $unique
        }
    }

    $existed = Test-Path -LiteralPath $SettingsPath
    $originalSettings = Read-JsonObject -Path $SettingsPath -MissingOk
    $settings = ConvertTo-OrderedValue $originalSettings
    $prevMarker = Read-JsonObject -Path $markerPath -MissingOk
    $prevScalars = if ($prevMarker.Contains("scalars") -and ($prevMarker["scalars"] -is [System.Collections.IDictionary])) { $prevMarker["scalars"] } else { [ordered]@{} }
    $prevPerms = if ($prevMarker.Contains("permissions") -and ($prevMarker["permissions"] -is [System.Collections.IDictionary])) { $prevMarker["permissions"] } else { [ordered]@{} }

    foreach ($key in @($prevScalars.Keys)) {
        if (-not $desiredScalars.Contains($key) -and $settings.Contains($key) -and (Test-ValueEqual $settings[$key] $prevScalars[$key])) {
            $settings.Remove($key)
        }
    }
    foreach ($key in $desiredScalars.Keys) {
        $settings[$key] = $desiredScalars[$key]
    }

    $currentPerms = if ($settings.Contains("permissions") -and ($settings["permissions"] -is [System.Collections.IDictionary])) { $settings["permissions"] } else { [ordered]@{} }
    $mergedPerms = [ordered]@{}
    foreach ($key in $currentPerms.Keys) {
        $mergedPerms[$key] = $currentPerms[$key]
    }

    foreach ($listName in $permLists) {
        $prevItems = if ($prevPerms.Contains($listName) -and (Test-ListValue $prevPerms[$listName])) { @($prevPerms[$listName] | ForEach-Object { [string]$_ }) } else { @() }
        $desiredItems = if ($desiredPerms.Contains($listName) -and (Test-ListValue $desiredPerms[$listName])) { @($desiredPerms[$listName] | ForEach-Object { [string]$_ }) } else { @() }
        $desiredSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
        foreach ($item in $desiredItems) { [void]$desiredSet.Add($item) }

        $removedSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
        foreach ($item in $prevItems) {
            if (-not $desiredSet.Contains($item)) {
                [void]$removedSet.Add($item)
            }
        }

        $existingItems = if ($currentPerms.Contains($listName) -and (Test-ListValue $currentPerms[$listName])) { @($currentPerms[$listName] | ForEach-Object { [string]$_ }) } else { @() }
        $combined = New-Object 'System.Collections.Generic.List[string]'
        foreach ($item in $existingItems) {
            if (-not $removedSet.Contains($item)) {
                $combined.Add($item)
            }
        }
        foreach ($item in $desiredItems) {
            $combined.Add($item)
        }

        $finalItems = Get-UniqueStrings $combined.ToArray()
        if ($finalItems.Length -gt 0) {
            $mergedPerms[$listName] = $finalItems
        }
        elseif ($mergedPerms.Contains($listName)) {
            $mergedPerms.Remove($listName)
        }
    }

    if ($mergedPerms.Count -gt 0) {
        $settings["permissions"] = $mergedPerms
    }
    elseif ($settings.Contains("permissions")) {
        $settings.Remove("permissions")
    }

    $newMarker = [ordered]@{
        schemaVersion = 1
        scalars       = $desiredScalars
        permissions   = $desiredPerms
    }

    $settingsChanged = (-not $existed) -or (-not (Test-ValueEqual $settings $originalSettings))
    $markerChanged = (-not (Test-Path -LiteralPath $markerPath)) -or (-not (Test-ValueEqual $newMarker $prevMarker))

    if (-not $settingsChanged -and -not $markerChanged) {
        Write-Host "OK      $SettingsPath"
        return
    }

    $verb = if (-not $existed) { "CREATE " } elseif ($settingsChanged) { "MERGE  " } else { "TRACK  " }
    Write-Host "$verb $SettingsPath"
    if ($DryRun) {
        return
    }

    if ($settingsChanged) {
        Write-JsonAtomic -Path $SettingsPath -Data $settings
    }
    if ($markerChanged) {
        Write-JsonAtomic -Path $markerPath -Data $newMarker
    }
    return
}

# Uninstall
if (-not (Test-Path -LiteralPath $markerPath)) {
    Write-Host "MISS    $SettingsPath (no managed marker)"
    return
}
if (-not (Test-Path -LiteralPath $SettingsPath)) {
    Write-Host "REMOVE  $markerPath"
    if (-not $DryRun) {
        Remove-Item -LiteralPath $markerPath -Force
    }
    return
}

$shouldRemove = $false
if ($RemoveManaged) {
    $shouldRemove = $true
}
elseif ($KeepManaged) {
    $shouldRemove = $false
}
elseif ($DryRun) {
    Write-Host "PROMPT  Remove managed Antigravity settings from $SettingsPath? [y/N] (default: keep)"
    return
}
elseif (-not [Environment]::UserInteractive -or [Console]::IsInputRedirected) {
    Write-Host "KEEP    $SettingsPath (non-interactive default)"
    return
}
else {
    try {
        $reply = Read-Host "Remove managed Antigravity settings from $SettingsPath? [y/N]"
    }
    catch {
        Write-Host "KEEP    $SettingsPath (non-interactive default)"
        return
    }
    $shouldRemove = ($reply -match '^\s*(y|yes)\s*$')
}

if (-not $shouldRemove) {
    Write-Host "KEEP    $SettingsPath"
    return
}

$originalSettings = Read-JsonObject -Path $SettingsPath
$settings = ConvertTo-OrderedValue $originalSettings
$marker = Read-JsonObject -Path $markerPath
$managedScalars = if ($marker.Contains("scalars") -and ($marker["scalars"] -is [System.Collections.IDictionary])) { $marker["scalars"] } else { [ordered]@{} }
$managedPerms = if ($marker.Contains("permissions") -and ($marker["permissions"] -is [System.Collections.IDictionary])) { $marker["permissions"] } else { [ordered]@{} }

foreach ($key in @($managedScalars.Keys)) {
    if ($settings.Contains($key) -and (Test-ValueEqual $settings[$key] $managedScalars[$key])) {
        $settings.Remove($key)
    }
}

if ($settings.Contains("permissions") -and ($settings["permissions"] -is [System.Collections.IDictionary])) {
    $cleanedPerms = [ordered]@{}
    foreach ($key in $settings["permissions"].Keys) {
        $cleanedPerms[$key] = $settings["permissions"][$key]
    }
    foreach ($listName in $permLists) {
        if (-not $managedPerms.Contains($listName) -or -not (Test-ListValue $managedPerms[$listName]) -or -not $cleanedPerms.Contains($listName) -or -not (Test-ListValue $cleanedPerms[$listName])) {
            continue
        }
        $removeSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
        foreach ($item in @($managedPerms[$listName])) {
            [void]$removeSet.Add([string]$item)
        }
        $remaining = New-Object 'System.Collections.Generic.List[string]'
        foreach ($item in @($cleanedPerms[$listName])) {
            $text = [string]$item
            if (-not $removeSet.Contains($text)) {
                $remaining.Add($text)
            }
        }
        if ($remaining.Count -gt 0) {
            $cleanedPerms[$listName] = $remaining.ToArray()
        }
        else {
            $cleanedPerms.Remove($listName)
        }
    }
    if ($cleanedPerms.Count -gt 0) {
        $settings["permissions"] = $cleanedPerms
    }
    else {
        $settings.Remove("permissions")
    }
}

if (-not (Test-ValueEqual $settings $originalSettings)) {
    Write-Host "CLEAN   $SettingsPath"
    if (-not $DryRun) {
        Write-JsonAtomic -Path $SettingsPath -Data $settings
    }
}
else {
    Write-Host "OK      $SettingsPath"
}

Write-Host "REMOVE  $markerPath"
if (-not $DryRun -and (Test-Path -LiteralPath $markerPath)) {
    Remove-Item -LiteralPath $markerPath -Force
}
