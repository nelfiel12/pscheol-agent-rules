$ErrorActionPreference = "Stop"

$SkillName = "pscheol-rules"
$StartMarker = "<!-- pscheol-rules:start -->"
$EndMarker = "<!-- pscheol-rules:end -->"
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$RepoRoot = $PSScriptRoot
$SkillSource = Join-Path $RepoRoot "skills\$SkillName"
$GlobalSource = Join-Path $RepoRoot "GLOBAL.md"

if (-not (Test-Path -LiteralPath $SkillSource -PathType Container)) {
    throw "스킬 원본 폴더를 찾을 수 없습니다: $SkillSource"
}

if (-not (Test-Path -LiteralPath $GlobalSource -PathType Leaf)) {
    throw "전역 지침 원본 파일을 찾을 수 없습니다: $GlobalSource"
}

function Ensure-ParentDirectory {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    $parentDir = Split-Path -Parent $Path
    if (-not (Test-Path -LiteralPath $parentDir -PathType Container)) {
        New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
    }
}

function Install-SkillLink {
    param(
        [Parameter(Mandatory = $true)]
        [string]$TargetPath,
        [Parameter(Mandatory = $true)]
        [string]$SourcePath
    )

    Ensure-ParentDirectory -Path $TargetPath

    if (Test-Path -LiteralPath $TargetPath) {
        $existingItem = Get-Item -LiteralPath $TargetPath -Force
        $isReparsePoint = [bool]($existingItem.Attributes -band [System.IO.FileAttributes]::ReparsePoint)

        if ($isReparsePoint) {
            $existingItem.Delete()
        }
        else {
            Write-Warning "[SKIP] 링크가 아닌 기존 항목이 있어 건너뜁니다: $TargetPath"
            return
        }
    }

    New-Item -ItemType Junction -Path $TargetPath -Target $SourcePath | Out-Null
    Write-Host "[LINK] $TargetPath -> $SourcePath"
}

function Sync-GlobalInstruction {
    param(
        [Parameter(Mandatory = $true)]
        [string]$TargetPath,
        [Parameter(Mandatory = $true)]
        [string]$ManagedBlock
    )

    Ensure-ParentDirectory -Path $TargetPath

    if (-not (Test-Path -LiteralPath $TargetPath -PathType Leaf)) {
        $initialContent = $ManagedBlock + "`n"
        [System.IO.File]::WriteAllText($TargetPath, $initialContent, $Utf8NoBom)
        Write-Host "[CREATE] $TargetPath"
        return
    }

    $existingContent = [System.IO.File]::ReadAllText($TargetPath, [System.Text.Encoding]::UTF8)
    $startIndex = $existingContent.IndexOf($StartMarker)
    $endIndex = $existingContent.IndexOf($EndMarker)
    $hasValidMarkers = ($startIndex -ge 0) -and ($endIndex -gt $startIndex)

    if ($hasValidMarkers) {
        $prefix = $existingContent.Substring(0, $startIndex)
        $afterEndIndex = $endIndex + $EndMarker.Length
        $suffix = $existingContent.Substring($afterEndIndex)
        $updatedContent = $prefix + $ManagedBlock + $suffix
        [System.IO.File]::WriteAllText($TargetPath, $updatedContent, $Utf8NoBom)
        Write-Host "[UPDATE] $TargetPath"
        return
    }

    $trimmedContent = $existingContent.TrimEnd()
    if ($trimmedContent.Length -eq 0) {
        $appendedContent = $ManagedBlock + "`n"
    }
    else {
        $appendedContent = $trimmedContent + "`n`n" + $ManagedBlock + "`n"
    }

    [System.IO.File]::WriteAllText($TargetPath, $appendedContent, $Utf8NoBom)
    Write-Host "[APPEND] $TargetPath"
}

$globalBody = [System.IO.File]::ReadAllText($GlobalSource, [System.Text.Encoding]::UTF8).Trim()
$managedBlock = $StartMarker + "`n" + $globalBody + "`n" + $EndMarker

$skillTargets = @(
    (Join-Path $HOME ".agents\skills\$SkillName"),
    (Join-Path $HOME ".claude\skills\$SkillName")
)

foreach ($skillTarget in $skillTargets) {
    Install-SkillLink -TargetPath $skillTarget -SourcePath $SkillSource
}

$globalTargets = @(
    (Join-Path $HOME ".claude\CLAUDE.md"),
    (Join-Path $HOME ".codex\AGENTS.md"),
    (Join-Path $HOME ".gemini\GEMINI.md")
)

foreach ($globalTarget in $globalTargets) {
    Sync-GlobalInstruction -TargetPath $globalTarget -ManagedBlock $managedBlock
}
