$ErrorActionPreference = "Stop"

$SkillNames = @(
    "pscheol-rules",
    "pscheol-ask"
)
$StartMarker = "<!-- pscheol-rules:start -->"
$EndMarker = "<!-- pscheol-rules:end -->"
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Remove-SkillDirectory {
    param(
        [Parameter(Mandatory = $true)]
        [string]$TargetPath
    )

    if (-not (Test-Path -LiteralPath $TargetPath)) {
        Write-Host "[NONE] $TargetPath"
        return
    }

    $existingItem = Get-Item -LiteralPath $TargetPath -Force
    $isReparsePoint = [bool]($existingItem.Attributes -band [System.IO.FileAttributes]::ReparsePoint)

    if ($isReparsePoint) {
        $existingItem.Delete()
    }
    else {
        Remove-Item -LiteralPath $TargetPath -Recurse -Force
    }

    Write-Host "[DELETE] $TargetPath"
}

function Remove-GlobalInstruction {
    param(
        [Parameter(Mandatory = $true)]
        [string]$TargetPath
    )

    if (-not (Test-Path -LiteralPath $TargetPath -PathType Leaf)) {
        Write-Host "[NONE] $TargetPath"
        return
    }

    $existingContent = [System.IO.File]::ReadAllText($TargetPath, [System.Text.Encoding]::UTF8)
    $startIndex = $existingContent.IndexOf($StartMarker)
    $endIndex = $existingContent.IndexOf($EndMarker)
    $hasValidMarkers = ($startIndex -ge 0) -and ($endIndex -gt $startIndex)

    if (-not $hasValidMarkers) {
        Write-Host "[NONE] 마커 블록이 없습니다: $TargetPath"
        return
    }

    $prefix = $existingContent.Substring(0, $startIndex).TrimEnd()
    $afterEndIndex = $endIndex + $EndMarker.Length
    $suffix = $existingContent.Substring($afterEndIndex).TrimStart()

    $hasPrefix = $prefix.Length -gt 0
    $hasSuffix = $suffix.Length -gt 0

    if ((-not $hasPrefix) -and (-not $hasSuffix)) {
        Remove-Item -LiteralPath $TargetPath
        Write-Host "[DELETE] $TargetPath"
        return
    }

    if ($hasPrefix -and $hasSuffix) {
        $remainingContent = $prefix + "`n`n" + $suffix + "`n"
    }
    elseif ($hasPrefix) {
        $remainingContent = $prefix + "`n"
    }
    else {
        $remainingContent = $suffix + "`n"
    }

    [System.IO.File]::WriteAllText($TargetPath, $remainingContent, $Utf8NoBom)
    Write-Host "[CLEAN] $TargetPath"
}

$skillDirs = @(
    (Join-Path $HOME ".claude\skills"),
    (Join-Path $HOME ".codex\skills"),
    (Join-Path $HOME ".gemini\config\skills")
)

foreach ($skillDir in $skillDirs) {
    foreach ($skillName in $SkillNames) {
        Remove-SkillDirectory -TargetPath (Join-Path $skillDir $skillName)
    }
}

$globalTargets = @(
    (Join-Path $HOME ".claude\CLAUDE.md"),
    (Join-Path $HOME ".codex\AGENTS.md"),
    (Join-Path $HOME ".gemini\GEMINI.md")
)

foreach ($globalTarget in $globalTargets) {
    Remove-GlobalInstruction -TargetPath $globalTarget
}
