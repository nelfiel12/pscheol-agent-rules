$ErrorActionPreference = "Stop"

$SkillNames = @(
    "pscheol-rules",
    "pscheol-ask"
)
$StartMarker = "<!-- pscheol-rules:start -->"
$EndMarker = "<!-- pscheol-rules:end -->"
$LegacyHeading = "# 개인 지침"
$LegacySignature = "common-rule.md"
$LegacyRuleFiles = @(
    "common-rule.md",
    "coding-rule.md",
    "design-rule.md",
    "doc-rule.md"
)
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$RepoRoot = $PSScriptRoot
$SkillsSourceDir = Join-Path $RepoRoot "skills"
$GlobalSource = Join-Path $RepoRoot "GLOBAL.md"

foreach ($skillName in $SkillNames) {
    $skillSource = Join-Path $SkillsSourceDir $skillName
    if (-not (Test-Path -LiteralPath $skillSource -PathType Container)) {
        throw "스킬 원본 폴더를 찾을 수 없습니다: $skillSource"
    }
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

function Remove-LegacyRuleFiles {
    param(
        [Parameter(Mandatory = $true)]
        [string]$DirectoryPath
    )

    if (-not (Test-Path -LiteralPath $DirectoryPath -PathType Container)) {
        return
    }

    foreach ($fileName in $LegacyRuleFiles) {
        $filePath = Join-Path $DirectoryPath $fileName
        if (Test-Path -LiteralPath $filePath -PathType Leaf) {
            Remove-Item -LiteralPath $filePath
            Write-Host "[LEGACY-DEL] $filePath"
        }
    }

    $remainingItems = @(Get-ChildItem -LiteralPath $DirectoryPath -Force)
    if ($remainingItems.Count -eq 0) {
        Remove-Item -LiteralPath $DirectoryPath
        Write-Host "[LEGACY-RMDIR] $DirectoryPath"
    }
}

function Remove-LegacySection {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Content
    )

    $normalized = $Content -replace "`r`n", "`n"
    $lines = $normalized -split "`n", -1

    $inManagedBlock = $false
    $legacyStart = -1
    $legacyEnd = $lines.Count

    for ($i = 0; $i -lt $lines.Count; $i++) {
        $line = $lines[$i]

        if ($line -eq $StartMarker) {
            $inManagedBlock = $true
            continue
        }

        if ($line -eq $EndMarker) {
            $inManagedBlock = $false
            continue
        }

        if ($inManagedBlock) {
            continue
        }

        if ($legacyStart -lt 0) {
            if ($line.TrimEnd() -eq $LegacyHeading) {
                $legacyStart = $i
            }
            continue
        }

        $isNextSection = ($line -match '^#\s+') -or ($line -eq $StartMarker)
        if ($isNextSection) {
            $legacyEnd = $i
            break
        }
    }

    if ($legacyStart -lt 0) {
        return $Content
    }

    $sectionLines = $lines[$legacyStart..($legacyEnd - 1)]
    $sectionText = $sectionLines -join "`n"
    if ($sectionText.IndexOf($LegacySignature) -lt 0) {
        return $Content
    }

    $beforeText = ""
    if ($legacyStart -gt 0) {
        $beforeText = ($lines[0..($legacyStart - 1)] -join "`n").TrimEnd()
    }

    $afterText = ""
    if ($legacyEnd -lt $lines.Count) {
        $afterText = ($lines[$legacyEnd..($lines.Count - 1)] -join "`n").TrimStart()
    }

    $hasBefore = $beforeText.Length -gt 0
    $hasAfter = $afterText.Length -gt 0

    if ($hasBefore -and $hasAfter) {
        return $beforeText + "`n`n" + $afterText
    }

    if ($hasBefore) {
        return $beforeText
    }

    return $afterText
}

function Get-SourceVersion {
    $gitCommand = Get-Command git -ErrorAction SilentlyContinue
    if ($null -eq $gitCommand) {
        return "unknown"
    }

    try {
        $commitInfo = & git -C $RepoRoot log -1 --date=short --format="%h %ad" 2>$null
    }
    catch {
        return "unknown"
    }

    if (($LASTEXITCODE -ne 0) -or [string]::IsNullOrWhiteSpace($commitInfo)) {
        return "unknown"
    }

    return $commitInfo.Trim()
}

function Install-SkillDirectory {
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
            Remove-Item -LiteralPath $TargetPath -Recurse -Force
        }
    }

    Copy-Item -LiteralPath $SourcePath -Destination $TargetPath -Recurse -Force
    $versionPath = Join-Path $TargetPath "VERSION"
    [System.IO.File]::WriteAllText($versionPath, $SourceVersion + "`n", $Utf8NoBom)
    Write-Host "[COPY] $TargetPath <- $SourcePath ($SourceVersion)"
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

    $rawContent = [System.IO.File]::ReadAllText($TargetPath, [System.Text.Encoding]::UTF8)
    $existingContent = Remove-LegacySection -Content $rawContent
    if ($existingContent -ne $rawContent) {
        Write-Host "[LEGACY-CLEAN] $TargetPath"
    }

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

function Install-Tool {
    param(
        [Parameter(Mandatory = $true)]
        [hashtable]$Tool,
        [Parameter(Mandatory = $true)]
        [string]$ManagedBlock
    )

    if (-not (Test-Path -LiteralPath $Tool.RootDir -PathType Container)) {
        Write-Host "[SKIP] $($Tool.Name) 설정 폴더가 없어 건너뜁니다: $($Tool.RootDir)"
        return
    }

    Remove-LegacyRuleFiles -DirectoryPath $Tool.LegacyRuleDir
    foreach ($skillName in $SkillNames) {
        $skillTarget = Join-Path $Tool.SkillsDir $skillName
        $skillSource = Join-Path $SkillsSourceDir $skillName
        Install-SkillDirectory -TargetPath $skillTarget -SourcePath $skillSource
    }
    Sync-GlobalInstruction -TargetPath $Tool.GlobalPath -ManagedBlock $ManagedBlock
}

$SourceVersion = Get-SourceVersion

$globalBody = [System.IO.File]::ReadAllText($GlobalSource, [System.Text.Encoding]::UTF8).Trim()
$managedBlock = $StartMarker + "`n" + $globalBody + "`n" + $EndMarker

$tools = @(
    @{
        Name          = "Claude Code"
        RootDir       = Join-Path $HOME ".claude"
        LegacyRuleDir = Join-Path $HOME ".claude\rules"
        SkillsDir     = Join-Path $HOME ".claude\skills"
        GlobalPath    = Join-Path $HOME ".claude\CLAUDE.md"
    },
    @{
        Name          = "Codex"
        RootDir       = Join-Path $HOME ".codex"
        LegacyRuleDir = Join-Path $HOME ".codex\agent-rules"
        SkillsDir     = Join-Path $HOME ".codex\skills"
        GlobalPath    = Join-Path $HOME ".codex\AGENTS.md"
    },
    @{
        Name          = "Antigravity"
        RootDir       = Join-Path $HOME ".gemini"
        LegacyRuleDir = Join-Path $HOME ".gemini\agent-rules"
        SkillsDir     = Join-Path $HOME ".gemini\config\skills"
        GlobalPath    = Join-Path $HOME ".gemini\GEMINI.md"
    }
)

foreach ($tool in $tools) {
    Install-Tool -Tool $tool -ManagedBlock $managedBlock
}
