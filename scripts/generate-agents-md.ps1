<#
.SYNOPSIS
    Auto-generate AGENTS.md <available_skills> block (PowerShell)
.DESCRIPTION
    Scans all directories under skills/, reads the SKILL.md frontmatter,
    and generates/replaces the <available_skills> XML block in AGENTS.md.
.USAGE
    .\scripts\generate-agents-md.ps1           # Update AGENTS.md in place
    .\scripts\generate-agents-md.ps1 -DryRun   # Print to stdout only
#>

param(
    [switch]$DryRun
)

if ($args -contains '--dry-run' -or $args -contains '-DryRun') { $DryRun = $true }

# PS 5.1 defaults to OEM/ASCII for piped stdout, which corrupts UTF-8 content
# (em-dashes etc.) when Node captures --dry-run output. Force UTF-8.
try { [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false) } catch {}
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)

$RepoRoot = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$SkillsDir = Join-Path $RepoRoot "skills"
$AgentsMd = Join-Path $RepoRoot "AGENTS.md"

function Write-Warn { Write-Host "WARN: $args" -ForegroundColor Yellow }
function Write-Info { Write-Host "INFO: $args" -ForegroundColor Blue }

# ============================================================
# Parse YAML frontmatter from a SKILL.md
# ============================================================
function Get-FrontMatter {
    param([string]$FilePath)

    $content = Get-Content $FilePath -Raw -Encoding UTF8
    if ($content -notmatch '(?s)^---\s*\r?\n(.*?)\r?\n---') {
        return $null
    }

    $yaml = $Matches[1]
    $result = @{}
    $lines = $yaml -split '\r?\n'

    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match '^name:\s*(.+)$') {
            $result['name'] = $Matches[1].Trim()
        }
        elseif ($lines[$i] -match '^description:\s*(.*?)\s*$') {
            $firstLine = $Matches[1].Trim()
            $isBlock = $firstLine -in @('>', '|', '>-', '|-', '>+', '|+')
            $parts = @()
            if (-not $isBlock -and $firstLine -notin @('>', '|', '>-', '|-', '>+', '|+') -and $firstLine) { $parts += $firstLine }
            # Collect indented continuation lines (YAML plain/block scalars fold to one line)
            for ($j = $i + 1; $j -lt $lines.Count; $j++) {
                if ($lines[$j] -match '^\s+(\S.*)$') { $parts += $Matches[1].Trim() }
                elseif ($lines[$j] -match '^\S') { break }
            }
            $desc = ($parts -join ' ')
            # Match yaml.safe_load chomping: clip block scalars (>, |) keep one trailing
            # newline; strip variants (>-, |-) and plain scalars do not.
            if ($firstLine -in @('>', '|') -and $desc) { $desc += "`n" }
            $result['description'] = $desc
        }
    }

    return $result
}

# ============================================================
# Scan skills
# ============================================================

$Skills = @()

Get-ChildItem -Path $SkillsDir -Directory | Sort-Object Name | ForEach-Object {
    $name = $_.Name
    $skillFile = Join-Path $_.FullName "SKILL.md"

    if (-not (Test-Path $skillFile)) {
        Write-Warn "$name has no SKILL.md, skipping"
        return
    }

    $fm = Get-FrontMatter -FilePath $skillFile

    $fmName = if ($fm -and $fm['name']) { $fm['name'] } else { $name; Write-Warn "$name has no 'name:' in frontmatter, using directory name" }
    $fmDesc = if ($fm -and $fm['description']) { $fm['description'] } else { "No description provided."; Write-Warn "$name has no 'description:' in frontmatter" }

    $Skills += @{
        Name = $fmName
        Description = $fmDesc
    }
}

# ============================================================
# Generate available_skills XML
# ============================================================

function Escape-Xml {
    param([string]$Text)
    if ($null -eq $Text) { return '' }
    return ($Text -replace '&', '&amp;') -replace '<', '&lt;' -replace '>', '&gt;'
}

$sb = [System.Text.StringBuilder]::new()
[void]$sb.AppendLine('<available_skills>')
[void]$sb.AppendLine('')

foreach ($s in $Skills) {
    [void]$sb.AppendLine("<skill>")
    [void]$sb.AppendLine("<name>$(Escape-Xml $s.Name)</name>")
    [void]$sb.AppendLine("<description>$(Escape-Xml $s.Description)</description>")
    [void]$sb.AppendLine("<location>project</location>")
    [void]$sb.AppendLine("</skill>")
    [void]$sb.AppendLine('')
}

[void]$sb.AppendLine('</available_skills>')
$NewSkillsBlock = $sb.ToString().TrimEnd("`r", "`n")

# ============================================================
# Split AGENTS.md into 3 parts and reassemble
# ============================================================

$lines = Get-Content $AgentsMd -Encoding UTF8
$totalLines = $lines.Count

# Part 1: Everything up to and including first <!-- SKILLS_TABLE_START -->
$idx1 = -1
for ($i = 0; $i -lt $totalLines; $i++) {
    if ($lines[$i] -match 'SKILLS_TABLE_START') {
        $idx1 = $i
        break
    }
}
if ($idx1 -lt 0) { Write-Error "AGENTS.md missing SKILLS_TABLE_START marker"; exit 1 }

# Part 2: From first SKILLS_TABLE_START to just before <available_skills>
$idx2 = -1
for ($i = $idx1; $i -lt $totalLines; $i++) {
    if ($lines[$i] -match '<available_skills>') {
        $idx2 = $i
        break
    }
}
if ($idx2 -lt 0) { Write-Error "AGENTS.md missing <available_skills>"; exit 1 }

# Part 3: Everything after </available_skills> (excluding it)
$idx3 = -1
for ($i = $idx2; $i -lt $totalLines; $i++) {
    if ($lines[$i] -match '</available_skills>') {
        $idx3 = $i
        break
    }
}
if ($idx3 -lt 0) { Write-Error "AGENTS.md missing </available_skills>"; exit 1 }

$outLines = @()
$outLines += $lines[0..$idx1]
if ($idx2 -gt $idx1 + 1) { $outLines += $lines[($idx1+1)..($idx2-1)] }
$outLines += ($NewSkillsBlock -split '\r?\n')
if ($idx3 + 1 -le $totalLines - 1) { $outLines += $lines[($idx3+1)..($totalLines-1)] }

$result = ($outLines -join "`r`n") + "`r`n"

if ($DryRun) {
    Write-Output $result
} else {
    # Write UTF-8 without BOM (PS 5.1 Set-Content -Encoding UTF8 emits a BOM,
    # which the .sh generator/integrity check on Linux does not expect)
    [System.IO.File]::WriteAllText($AgentsMd, $result, [System.Text.UTF8Encoding]::new($false))
    Write-Info "Updated: $AgentsMd ($($Skills.Count) skills registered)"
}
