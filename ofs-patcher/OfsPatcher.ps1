#requires -Version 5.1
<#
.SYNOPSIS
  Standalone Operation Firestorm (OFS) Beta 02 AI compatibility patcher.

.DESCRIPTION
  Generates and installs a reversible, data-only compatibility overlay for the
  Operation Firestorm Beta 02 AI bug: the three base SkirmishBuildLists (America,
  China, GLA) name base-faction structures whose effective `Side` was overridden to
  the new general sides (AmericaSocomGeneral, ChinaSecretWeaponsGeneral,
  GLAFortressGeneral). The AI cannot build its own base because the object side does
  not match the AI player side.

  The tool reads the user's own !OFS_INI.big, reproduces the audited fix (normalize
  the base-list object sides, drop the general-specific entries from the base lists)
  and writes loose Data/INI files into the game folder. The archive, Generals.exe and
  every unrelated file are never modified.

  This is a separate tool from the main patcher (ADR-0028). It is not mod-agnostic:
  -Install only runs for the exact OFS Beta 02 archive fingerprint with the exact
  audited list matrix. Everything else is read-only.

.PARAMETER Audit
  Read-only. Verify the archive fingerprint, parse it, and print the base /
  per-general SkirmishBuildList matrix. Writes nothing except a temporary working
  folder outside the game directory.

.PARAMETER Generate
  Extract Data/INI/Default/AIData.ini and Data/INI/Object/*.ini from the user's own
  archive, apply the fix, and write the corrected tree under <outdir>/Data/INI.
  No game files are touched.

.PARAMETER Install
  Exact OFS Beta 02 fingerprint and known audit matrix only. Generates the corrected
  files in a temporary folder, journals and backs up any loose file it replaces
  (game-dir\.ofs-ai-fix\), then installs the corrected files.

.PARAMETER Restore
  Read the journal, verify every installed file still has the recorded after-hash,
  restore the backups (or delete the files that did not exist before) and clear the
  journal. Refuses if an installed file was modified.

.PARAMETER GameDir
  Game folder (the one containing !OFS_INI.big). Prompted for when omitted.

.PARAMETER AllowUnknown
  Permit -Audit / -Generate on a layout that does not match the exact OFS Beta 02
  fingerprint. Never permits -Install.

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File .\ofs-patcher\OfsPatcher.ps1 -GameDir game\operation-firestorm -Audit

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File .\ofs-patcher\OfsPatcher.ps1 -GameDir game\operation-firestorm -Generate artifacts\ofs-fix

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File .\ofs-patcher\OfsPatcher.ps1 -GameDir game\operation-firestorm -Install

.NOTES
  Exit codes: 0 success, 2 refusal/precondition failure, 1 unexpected error.
  The fix is data-only: no archive is rebuilt and no executable is patched.
#>
[CmdletBinding()]
param(
    [switch]$Audit,
    [string]$Generate = '',
    [switch]$Install,
    [switch]$Restore,
    [string]$GameDir = '',
    [switch]$AllowUnknown
)

$ErrorActionPreference = 'Stop'

# --- Constants --------------------------------------------------------------

$script:ToolName       = 'ofs-patcher'
$script:ToolVersion     = '1.0'
$script:OfsArchiveName  = '!OFS_INI.big'
$script:OfsArchiveBytes = [long]25781128
$script:OfsArchiveSha256 = '7FB9CD45F5D1C484E66E4382BFD7E637B7BFCDA441EBE7B1D5C5AE1264F13ECA'

# Expected SHA-256 of the corrected loose files, generated from the exact OFS Beta 02
# archive and independently validated on the playtest copy (China and America).
$script:ExpectedAfterHashes = [ordered]@{
    'Data/INI/Default/AIData.ini'          = 'B0A247741AC9A7DAD99DE6A30D329BB41672EFF91FE6C3F10F00018610D74230'
    'Data/INI/Object/SecretWeaponGeneral.ini' = '56EA150DB10CC3108A924358F75941FD7BBDD36E3BE94342E98C187F0FFFFA0C'
    'Data/INI/Object/SocomGeneral.ini'     = 'A8EBE815DE3D2E707E58472140B964A89C81E87FACE2DA0B873CD139096055CB'
}

$script:BaseLists = @('America', 'China', 'GLA')

$script:GeneralPrefixes = @(
    'SWep_', 'Z_SpecW_', 'SupW_', 'Lazr_', 'AirF_', 'SOCOM_',
    'Tank_', 'Nuke_', 'Infa_', 'Demo_', 'Slth_', 'Chem_', 'Fort_'
)

# Audited pre-fix matrix for OFS Beta 02 (!OFS_INI.big 7FB9CD45...).
$script:ExpectedMatrix = @(
    @{ Name = 'America';                    Entries = 40; Ok = 0;  Remove = 4; Normalize = 36 },
    @{ Name = 'AmericaAirForceGeneral';     Entries = 40; Ok = 40; Remove = 0; Normalize = 0 },
    @{ Name = 'AmericaSuperWeaponGeneral';  Entries = 37; Ok = 37; Remove = 0; Normalize = 0 },
    @{ Name = 'AmericaLaserGeneral';        Entries = 17; Ok = 17; Remove = 0; Normalize = 0 },
    @{ Name = 'China';                      Entries = 38; Ok = 0;  Remove = 8; Normalize = 30 },
    @{ Name = 'ChinaInfantryGeneral';       Entries = 20; Ok = 20; Remove = 0; Normalize = 0 },
    @{ Name = 'ChinaTankGeneral';           Entries = 38; Ok = 38; Remove = 0; Normalize = 0 },
    @{ Name = 'ChinaNukeGeneral';           Entries = 38; Ok = 38; Remove = 0; Normalize = 0 },
    @{ Name = 'GLA';                        Entries = 31; Ok = 0;  Remove = 0; Normalize = 31 },
    @{ Name = 'GLADemolitionGeneral';       Entries = 31; Ok = 31; Remove = 0; Normalize = 0 },
    @{ Name = 'GLAStealthGeneral';          Entries = 14; Ok = 14; Remove = 0; Normalize = 0 },
    @{ Name = 'GLAToxinGeneral';            Entries = 14; Ok = 14; Remove = 0; Normalize = 0 }
)

# Audited removal counts inside the base lists only.
$script:ExpectedRemovals = [ordered]@{
    'SWep_ChinaHackerOutpost'              = 6
    'Z_SpecW_ChinaElectronicResearchCenter' = 2
    'SupW_AmericaNuclearMissileLauncher'   = 2
    'SOCOM_TechCenter'                     = 2
}

# 9 distinct base structures per base list are normalized.
$script:ExpectedDistinctNormalize = @{ America = 9; China = 9; GLA = 9 }

$script:JournalDirName = '.ofs-ai-fix'

# Precompiled patterns (generator/audit parity).
$script:ReObject       = New-Object System.Text.RegularExpressions.Regex('^Object\s+(\S+)')
$script:ReSideParse    = New-Object System.Text.RegularExpressions.Regex('^\s*Side\s*=\s*(\S+)')
$script:ReSideRewrite  = New-Object System.Text.RegularExpressions.Regex('^(?<pre>\s*)Side\s*=\s*(?<val>[^\r\n]+)')
$script:ReListStart    = New-Object System.Text.RegularExpressions.Regex('^\s*SkirmishBuildList\s+(\S+)', 'IgnoreCase')
$script:ReListEnd      = New-Object System.Text.RegularExpressions.Regex('^\s*END\s*;SkirmishBuildList', 'IgnoreCase')
$script:ReStructure    = New-Object System.Text.RegularExpressions.Regex('^\s*Structure\s+(\S+)', 'IgnoreCase')

# --- Small helpers ----------------------------------------------------------

function Write-Section([string]$Text) {
    Write-Host ''
    Write-Host ("== " + $Text + " ==") -ForegroundColor Cyan
}

function Write-Item([string]$Key, [object]$Value) {
    Write-Host ("  {0,-18} {1}" -f $Key, $Value)
}

function New-Refusal([string]$Message) {
    throw (New-Object System.Exception ("REFUSED: " + $Message))
}

function Join-GamePath {
    param([string]$Root, [string]$Rel)
    return [System.IO.Path]::Combine($Root, ($Rel -replace '/', '\'))
}

function Read-Exact {
    param(
        [System.IO.Stream]$Stream,
        [byte[]]$Buffer,
        [int]$Count
    )
    $offset = 0
    while ($offset -lt $Count) {
        $read = $Stream.Read($Buffer, $offset, $Count - $offset)
        if ($read -le 0) { throw 'unexpected end of archive' }
        $offset += $read
    }
}

function Get-UInt32BigEndian {
    param([byte[]]$Buffer, [int]$Offset)
    $value = ([uint64]$Buffer[$Offset]     -shl 24) -bor
             ([uint64]$Buffer[$Offset + 1] -shl 16) -bor
             ([uint64]$Buffer[$Offset + 2] -shl 8)  -bor
             ([uint64]$Buffer[$Offset + 3])
    return [uint32]$value
}

function Get-UInt32LittleEndian {
    param([byte[]]$Buffer, [int]$Offset)
    $value = ([uint64]$Buffer[$Offset + 3] -shl 24) -bor
             ([uint64]$Buffer[$Offset + 2] -shl 16) -bor
             ([uint64]$Buffer[$Offset + 1] -shl 8)  -bor
             ([uint64]$Buffer[$Offset])
    return [uint32]$value
}

function Get-Sha256Hex {
    param([string]$Path)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $stream = [System.IO.File]::Open($Path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::Read)
    try {
        $hash = $sha.ComputeHash($stream)
    } finally {
        $stream.Dispose()
        $sha.Dispose()
    }
    $builder = New-Object System.Text.StringBuilder
    foreach ($byte in $hash) { [void]$builder.Append($byte.ToString('X2')) }
    return $builder.ToString()
}

function New-TempFolder {
    param([string]$Label)
    $path = [System.IO.Path]::Combine([System.IO.Path]::GetTempPath(), ('ofs-ai-fix-{0}-{1}' -f $Label, [Guid]::NewGuid().ToString('N').Substring(0, 8)))
    [void](New-Item -ItemType Directory -Path $path -Force)
    return $path
}

function Remove-TempFolder {
    param([string]$Path)
    if (-not $Path) { return }
    if (-not (Test-Path -LiteralPath $Path)) { return }
    try { Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction Stop } catch { Write-Warning "Could not remove temporary folder ${Path}: $($_.Exception.Message)" }
}

function Read-IniText {
    param([string]$Path)
    # ISO-8859-1 (code page 28591) round-trips every byte 1:1, so untouched content
    # is written back exactly and CRLF/LF endings are preserved.
    $encoding = [System.Text.Encoding]::GetEncoding(28591)
    return [System.IO.File]::ReadAllText($Path, $encoding)
}

function Write-IniText {
    param([string]$Path, [string]$Text)
    $encoding = [System.Text.Encoding]::GetEncoding(28591)
    [System.IO.File]::WriteAllText($Path, $Text, $encoding)
}

function Split-TextLines {
    param([string]$Text)
    if ($Text.Length -eq 0) { return @() }
    $parts = [System.Text.RegularExpressions.Regex]::Split($Text, '(?<=\n)')
    if ($parts.Length -gt 1 -and $parts[$parts.Length - 1].Length -eq 0) {
        $parts = $parts[0..($parts.Length - 2)]
    }
    return @($parts)
}

function Test-GeneralPrefix {
    param([string]$Name)
    foreach ($prefix in $script:GeneralPrefixes) {
        if ($Name.StartsWith($prefix, [System.StringComparison]::Ordinal)) { return $true }
    }
    return $false
}

function Test-BaseList {
    param([string]$Name)
    foreach ($base in $script:BaseLists) {
        if ($Name.Equals($base, [System.StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    return $false
}

$script:OfsArchiveRelAIData = 'Data/INI/Default/AIData.ini'

# --- BIG archive reader -----------------------------------------------------

function Read-BigIndex {
    param([string]$Path)
    $length = [long](Get-Item -LiteralPath $Path).Length
    $stream = [System.IO.File]::Open($Path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::Read)
    try {
        $header = New-Object byte[] 16
        Read-Exact -Stream $stream -Buffer $header -Count 16
        if ([System.Text.Encoding]::ASCII.GetString($header, 0, 4) -ne 'BIGF') {
            throw "not a BIGF archive: $Path"
        }
        $beSize     = Get-UInt32BigEndian $header 4
        $count      = Get-UInt32BigEndian $header 8
        $headerSize = Get-UInt32BigEndian $header 12
        $leSize     = Get-UInt32LittleEndian $header 4

        if ([long]$beSize -eq $length) { $total = [long]$beSize }
        elseif ([long]$leSize -eq $length) { $total = [long]$leSize }
        else {
            throw ("header size {0} (BE) / {1} (LE) matches neither actual file length {2}: {3}" -f $beSize, $leSize, $length, $Path)
        }
        if ($count -gt 1000000) { throw "implausible entry count $count in $Path" }
        if ($headerSize -lt 16 -or [long]$headerSize -gt $length) { throw "implausible header size $headerSize in $Path" }
        if ([long]$headerSize -lt (16 + 8 * [long]$count)) { throw "header $headerSize cannot hold $count entries in $Path" }

        $table = New-Object byte[] ([int]($headerSize - 16))
        Read-Exact -Stream $stream -Buffer $table -Count $table.Length
    } finally {
        $stream.Dispose()
    }

    $entries = New-Object System.Collections.Generic.List[object]
    $position = 0
    for ($i = 0; $i -lt $count; $i++) {
        if ($position + 8 -gt $table.Length) { throw "directory ends inside entry $i in $Path" }
        $offset = Get-UInt32BigEndian $table $position
        $size   = Get-UInt32BigEndian $table ($position + 4)
        $position += 8
        $end = -1
        for ($j = $position; $j -lt $table.Length; $j++) {
            if ($table[$j] -eq 0) { $end = $j; break }
        }
        if ($end -lt 0) { throw "unterminated entry name at index $i in $Path" }
        $name = [System.Text.Encoding]::GetEncoding(28591).GetString($table, $position, $end - $position)
        $position = $end + 1
        [void]$entries.Add([pscustomobject]@{
            Name   = $name.Replace('\', '/')
            Offset = [long]$offset
            Size   = [long]$size
        })
    }

    foreach ($entry in $entries) {
        if ($entry.Size -eq 0 -and $entry.Offset -eq 0) { continue }
        if ($entry.Offset -lt [long]$headerSize -or ($entry.Offset + $entry.Size) -gt $length) {
            throw ("entry '{0}' out of range (offset={1} size={2} file={3})" -f $entry.Name, $entry.Offset, $entry.Size, $length)
        }
    }

    return [pscustomobject]@{
        Path       = $Path
        Length     = $length
        TotalSize  = $total
        HeaderSize = [long]$headerSize
        Entries    = $entries.ToArray()
    }
}

function Copy-ArchiveEntry {
    param(
        [string]$ArchivePath,
        [object]$Entry,
        [string]$Destination
    )
    $parent = [System.IO.Path]::GetDirectoryName($Destination)
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        [void](New-Item -ItemType Directory -Path $parent -Force)
    }
    $source = [System.IO.File]::Open($ArchivePath, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::Read)
    try {
        $source.Position = [long]$Entry.Offset
        $remaining = [long]$Entry.Size
        $buffer = New-Object byte[] 65536
        $target = [System.IO.File]::Open($Destination, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
        try {
            while ($remaining -gt 0) {
                $want = [int][System.Math]::Min([long]$buffer.Length, $remaining)
                $read = $source.Read($buffer, 0, $want)
                if ($read -le 0) { throw "short read on $($Entry.Name)" }
                $target.Write($buffer, 0, $read)
                $remaining -= $read
            }
        } finally {
            $target.Dispose()
        }
    } finally {
        $source.Dispose()
    }
}

function Expand-ObjectInis {
    param(
        [string]$ArchivePath,
        [object]$Index,
        [string]$WorkRoot
    )
    $aidata = $null
    $objects = New-Object System.Collections.Generic.List[object]
    foreach ($entry in $Index.Entries) {
        if ($entry.Name -ieq $script:OfsArchiveRelAIData) { $aidata = $entry; continue }
        if ($entry.Name -match '^Data/INI/Object/[^/]+\.ini$') { [void]$objects.Add($entry) }
    }
    if (-not $aidata) { throw "archive has no Data/INI/Default/AIData.ini: $ArchivePath" }
    if ($objects.Count -eq 0) { throw "archive has no Data/INI/Object/*.ini: $ArchivePath" }

    $destAIData = Join-GamePath $WorkRoot $aidata.Name
    Copy-ArchiveEntry -ArchivePath $ArchivePath -Entry $aidata -Destination $destAIData

    $objectPaths = New-Object System.Collections.Generic.List[string]
    foreach ($entry in $objects) {
        $dest = Join-GamePath $WorkRoot $entry.Name
        Copy-ArchiveEntry -ArchivePath $ArchivePath -Entry $entry -Destination $dest
        [void]$objectPaths.Add($entry.Name)
    }

    return [pscustomobject]@{
        AIDataRel    = 'Data/INI/Default/AIData.ini'
        AIDataPath   = $destAIData
        ObjectRels   = $objectPaths.ToArray()
    }
}

# --- INI parsing ------------------------------------------------------------

function Get-ObjectSides {
    param([string[]]$ObjectRels, [string]$WorkRoot)
    $sides  = @{}
    $source = @{}
    foreach ($rel in $ObjectRels) {
        $path = Join-GamePath $WorkRoot $rel
        $text = Read-IniText $path
        $current = $null
        foreach ($line in (Split-TextLines $text)) {
            if ($line.Length -ge 6 -and $line.StartsWith('Object', [System.StringComparison]::Ordinal)) {
                $match = $script:ReObject.Match($line)
                if ($match.Success) { $current = $match.Groups[1].Value; continue }
            }
            if ($current -and $line.IndexOf('Side', [System.StringComparison]::Ordinal) -ge 0) {
                $match = $script:ReSideParse.Match($line)
                if ($match.Success) {
                    $key = $current.ToLowerInvariant()
                    $sides[$key] = $match.Groups[1].Value
                    $source[$key] = $rel
                }
            }
        }
    }
    return [pscustomobject]@{ Sides = $sides; Source = $source }
}

function Get-AiLists {
    param([string]$AIDataPath)
    $order = New-Object System.Collections.Generic.List[string]
    $map = @{}
    $current = $null
    foreach ($line in (Split-TextLines (Read-IniText $AIDataPath))) {
        $stripped = $line.Trim()
        if ($stripped.Length -eq 0 -or $stripped.StartsWith(';')) { continue }
        $match = $script:ReListStart.Match($stripped)
        if ($match.Success) {
            $current = $match.Groups[1].Value
            if (-not $map.ContainsKey($current)) {
                $map[$current] = New-Object System.Collections.Generic.List[string]
                [void]$order.Add($current)
            }
            continue
        }
        if ($current -and $script:ReListEnd.IsMatch($stripped)) { $current = $null; continue }
        $match = $script:ReStructure.Match($stripped)
        if ($match.Success -and $current) { [void]$map[$current].Add($match.Groups[1].Value) }
    }
    return [pscustomobject]@{ Order = $order.ToArray(); Map = $map }
}

function Get-AuditMatrix {
    param($ListMap, [hashtable]$Sides)
    $rows = New-Object System.Collections.Generic.List[object]
    foreach ($name in $ListMap.Order) {
        $entries = $ListMap.Map[$name]
        $ok = 0; $remove = 0; $normalize = 0; $other = 0
        $removeNames = New-Object System.Collections.Generic.List[string]
        $normalizeNames = New-Object System.Collections.Generic.List[string]
        $isBase = Test-BaseList $name
        foreach ($obj in $entries) {
            $key = $obj.ToLowerInvariant()
            $side = '?'
            if ($Sides.ContainsKey($key)) { $side = $Sides[$key] }
            if ($side -ieq $name) {
                $ok++
            } elseif ($isBase -and (Test-GeneralPrefix $obj)) {
                $remove++
                [void]$removeNames.Add($obj)
            } elseif ($isBase -and ($obj.ToLowerInvariant().StartsWith($name.ToLowerInvariant()) -or $obj.StartsWith('Y_', [System.StringComparison]::Ordinal))) {
                $normalize++
                [void]$normalizeNames.Add($obj)
            } else {
                $other++
            }
        }
        [void]$rows.Add([pscustomobject]@{
            Name           = $name
            Entries        = $entries.Count
            Ok             = $ok
            Remove         = $remove
            Normalize      = $normalize
            Other          = $other
            RemoveNames    = $removeNames.ToArray()
            NormalizeNames = $normalizeNames.ToArray()
        })
    }
    return $rows.ToArray()
}

function Write-Matrix {
    param([object[]]$Rows)
    Write-Host ("  {0,-34} {1,7} {2,4} {3,6} {4,9} {5,5}" -f 'List', 'Entries', 'OK', 'Remove', 'Normalize', 'Other')
    foreach ($row in $Rows) {
        Write-Host ("  {0,-34} {1,7} {2,4} {3,6} {4,9} {5,5}" -f $row.Name, $row.Entries, $row.Ok, $row.Remove, $row.Normalize, $row.Other)
    }
}

function Compare-ExpectedMatrix {
    param([object[]]$Rows)
    $problems = New-Object System.Collections.Generic.List[string]
    $byName = @{}
    foreach ($row in $Rows) { $byName[$row.Name.ToLowerInvariant()] = $row }

    foreach ($expected in $script:ExpectedMatrix) {
        $key = $expected.Name.ToLowerInvariant()
        if (-not $byName.ContainsKey($key)) {
            [void]$problems.Add("list '$($expected.Name)' is missing")
            continue
        }
        $row = $byName[$key]
        if ($row.Entries   -ne $expected.Entries)   { [void]$problems.Add("$($expected.Name): entries $($row.Entries), expected $($expected.Entries)") }
        if ($row.Ok        -ne $expected.Ok)        { [void]$problems.Add("$($expected.Name): ok $($row.Ok), expected $($expected.Ok)") }
        if ($row.Remove    -ne $expected.Remove)    { [void]$problems.Add("$($expected.Name): remove $($row.Remove), expected $($expected.Remove)") }
        if ($row.Normalize -ne $expected.Normalize) { [void]$problems.Add("$($expected.Name): normalize $($row.Normalize), expected $($expected.Normalize)") }
        if ($row.Other     -ne 0)                   { [void]$problems.Add("$($expected.Name): $($row.Other) unclassified entries") }
    }
    if ($Rows.Count -ne $script:ExpectedMatrix.Count) {
        [void]$problems.Add("found $($Rows.Count) SkirmishBuildLists, expected $($script:ExpectedMatrix.Count)")
    }

    # Removal names: only the known general-specific structures, exact multiplicity.
    $removalCounts = @{}
    foreach ($row in $Rows) {
        foreach ($name in $row.RemoveNames) {
            if ($removalCounts.ContainsKey($name)) { $removalCounts[$name]++ } else { $removalCounts[$name] = 1 }
        }
    }
    foreach ($expectedName in $script:ExpectedRemovals.Keys) {
        $want = [int]$script:ExpectedRemovals[$expectedName]
        $got = 0
        if ($removalCounts.ContainsKey($expectedName)) { $got = $removalCounts[$expectedName] }
        if ($got -ne $want) { [void]$problems.Add("remove '$expectedName': $got occurrence(s), expected $want") }
    }
    foreach ($name in $removalCounts.Keys) {
        if (-not $script:ExpectedRemovals.Contains($name)) {
            [void]$problems.Add("unexpected removal '$name' x$($removalCounts[$name])")
        }
    }

    # Distinct normalized base structures.
    foreach ($row in $Rows) {
        if (-not $script:ExpectedDistinctNormalize.ContainsKey($row.Name)) { continue }
        $distinct = @($row.NormalizeNames | Sort-Object -Unique)
        $want = [int]$script:ExpectedDistinctNormalize[$row.Name]
        if ($distinct.Count -ne $want) { [void]$problems.Add("$($row.Name): $($distinct.Count) distinct normalized objects, expected $want") }
    }
    return $problems.ToArray()
}

function Compare-FixedTree {
    param([string]$FixedAIDataPath, [string[]]$FixedObjectRels, [string]$FixedRoot, [object[]]$BeforeRows)
    # Re-audit the generated tree: every base list must be fully consistent, every
    # per-general list must be byte-for-byte equivalent in entry count and clean.
    $parsed = Get-ObjectSides -ObjectRels $FixedObjectRels -WorkRoot $FixedRoot
    $lists = Get-AiLists -AIDataPath $FixedAIDataPath
    $rows = Get-AuditMatrix -ListMap $lists -Sides $parsed.Sides
    $problems = New-Object System.Collections.Generic.List[string]

    $before = @{}
    foreach ($row in $BeforeRows) { $before[$row.Name.ToLowerInvariant()] = $row }
    $expectedPost = @{ america = 36; china = 30; gla = 31 }

    foreach ($row in $rows) {
        $key = $row.Name.ToLowerInvariant()
        if ($expectedPost.ContainsKey($key)) {
            if ($row.Entries -ne [int]$expectedPost[$key]) { [void]$problems.Add("post-fix $($row.Name): $($row.Entries) entries, expected $($expectedPost[$key])") }
            if ($row.Ok -ne $row.Entries -or $row.Remove -ne 0 -or $row.Normalize -ne 0 -or $row.Other -ne 0) {
                [void]$problems.Add("post-fix $($row.Name): list is still cross-side")
            }
        } else {
            if (-not $before.ContainsKey($key)) { [void]$problems.Add("post-fix: unexpected list '$($row.Name)'"); continue }
            if ($row.Entries -ne $before[$key].Entries) { [void]$problems.Add("post-fix $($row.Name): entry count changed $($before[$key].Entries) -> $($row.Entries)") }
            if ($row.Ok -ne $row.Entries) { [void]$problems.Add("post-fix $($row.Name): list is no longer consistent") }
        }
    }
    return $problems.ToArray()
}

# --- Fix generation ---------------------------------------------------------

function New-FixPlan {
    param([object[]]$Rows, $ListMap, [hashtable]$Sides, [hashtable]$Source)

    $removeByList = @{}
    $normalizeByList = @{}
    $review = New-Object System.Collections.Generic.List[string]

    foreach ($row in $Rows) {
        if (-not (Test-BaseList $row.Name)) { continue }
        $listName = $row.Name
        foreach ($obj in $ListMap.Map[$listName]) {
            $key = $obj.ToLowerInvariant()
            if (-not $Sides.ContainsKey($key)) { continue }
            $side = $Sides[$key]
            if ($side -ieq $listName) { continue }
            if (Test-GeneralPrefix $obj) {
                if (-not $removeByList.ContainsKey($listName)) { $removeByList[$listName] = New-Object System.Collections.Generic.HashSet[string] }
                [void]$removeByList[$listName].Add($obj)
            } elseif ($obj.ToLowerInvariant().StartsWith($listName.ToLowerInvariant()) -or $obj.StartsWith('Y_', [System.StringComparison]::Ordinal)) {
                if (-not $normalizeByList.ContainsKey($listName)) { $normalizeByList[$listName] = New-Object System.Collections.Generic.List[string] }
                if (-not $normalizeByList[$listName].Contains($obj)) { [void]$normalizeByList[$listName].Add($obj) }
            } else {
                [void]$review.Add("$listName : $obj -> $side")
            }
        }
    }

    $bySource = @{}
    foreach ($listName in $normalizeByList.Keys) {
        foreach ($obj in $normalizeByList[$listName]) {
            $key = $obj.ToLowerInvariant()
            if (-not $Source.ContainsKey($key)) { throw "no source object INI for '$obj'" }
            $file = $Source[$key]
            if (-not $bySource.ContainsKey($file)) { $bySource[$file] = @{} }
            $bySource[$file][$key] = $listName
        }
    }

    return [pscustomobject]@{
        RemoveByList    = $removeByList
        NormalizeByList = $normalizeByList
        BySource        = $bySource
        Review          = $review.ToArray()
    }
}

function Write-FixedAIData {
    param([string]$SourcePath, [string]$DestinationPath, [hashtable]$RemoveByList)
    $lines = Split-TextLines (Read-IniText $SourcePath)
    $output = New-Object System.Collections.Generic.List[string]
    $removed = 0
    $index = 0
    $currentList = $null
    while ($index -lt $lines.Count) {
        $line = $lines[$index]
        $stripped = $line.Trim()
        $match = $script:ReListStart.Match($stripped)
        if ($match.Success) { $currentList = $match.Groups[1].Value }

        if ($currentList -and $RemoveByList.ContainsKey($currentList)) {
            $structure = $script:ReStructure.Match($stripped)
            if ($structure.Success -and $RemoveByList[$currentList].Contains($structure.Groups[1].Value)) {
                $name = $structure.Groups[1].Value
                $needle = 'end ;structure ' + $name.ToLowerInvariant()
                $index++
                while ($index -lt $lines.Count) {
                    $end = $lines[$index].Trim()
                    if ($end.ToLowerInvariant().StartsWith($needle, [System.StringComparison]::Ordinal)) { $index++; break }
                    $index++
                }
                $removed++
                continue
            }
        }

        [void]$output.Add($line)
        if ($currentList -and $script:ReListEnd.IsMatch($stripped)) { $currentList = $null }
        $index++
    }

    $parent = [System.IO.Path]::GetDirectoryName($DestinationPath)
    if (-not (Test-Path -LiteralPath $parent)) { [void](New-Item -ItemType Directory -Path $parent -Force) }
    Write-IniText -Path $DestinationPath -Text ($output -join '')
    return $removed
}

function Write-FixedObjectIni {
    param([string]$SourcePath, [string]$DestinationPath, [hashtable]$ObjectMap)
    if (-not $ObjectMap -or $ObjectMap.Count -eq 0) {
        $parent = [System.IO.Path]::GetDirectoryName($DestinationPath)
        if (-not (Test-Path -LiteralPath $parent)) { [void](New-Item -ItemType Directory -Path $parent -Force) }
        [System.IO.File]::Copy($SourcePath, $DestinationPath, $true)
        return 0
    }

    $lines = Split-TextLines (Read-IniText $SourcePath)
    $current = $null
    $changed = 0
    for ($i = 0; $i -lt $lines.Length; $i++) {
        $line = $lines[$i]
        if ($line.Length -ge 6 -and $line.StartsWith('Object', [System.StringComparison]::Ordinal)) {
            $match = $script:ReObject.Match($line)
            if ($match.Success) { $current = $match.Groups[1].Value.ToLowerInvariant(); continue }
        }
        if ($current -and $ObjectMap.ContainsKey($current) -and $line.IndexOf('Side', [System.StringComparison]::Ordinal) -ge 0) {
            $match = $script:ReSideRewrite.Match($line)
            if ($match.Success) {
                $terminator = $line.Substring($match.Length)
                $lines[$i] = $match.Groups['pre'].Value + 'Side = ' + $ObjectMap[$current] + $terminator
                $changed++
            }
        }
    }

    $parent = [System.IO.Path]::GetDirectoryName($DestinationPath)
    if (-not (Test-Path -LiteralPath $parent)) { [void](New-Item -ItemType Directory -Path $parent -Force) }
    Write-IniText -Path $DestinationPath -Text ($lines -join '')
    return $changed
}

function New-FixedTree {
    param(
        [string]$WorkRoot,
        [string]$OutputRoot,
        [object]$Extracted,
        [object]$Plan
    )
    if (-not (Test-Path -LiteralPath $OutputRoot)) { [void](New-Item -ItemType Directory -Path $OutputRoot -Force) }

    $aidataRel = $Extracted.AIDataRel
    $aidataOut = Join-GamePath $OutputRoot $aidataRel
    $removedBlocks = Write-FixedAIData -SourcePath $Extracted.AIDataPath -DestinationPath $aidataOut -RemoveByList $Plan.RemoveByList

    $changedFiles = New-Object System.Collections.Generic.List[string]
    $changedLines = 0
    foreach ($rel in $Extracted.ObjectRels) {
        $source = Join-GamePath $WorkRoot $rel
        $destination = Join-GamePath $OutputRoot $rel
        $map = $null
        if ($Plan.BySource.ContainsKey($rel)) { $map = $Plan.BySource[$rel] }
        $changedHere = Write-FixedObjectIni -SourcePath $source -DestinationPath $destination -ObjectMap $map
        if ($changedHere -gt 0) {
            $changedLines += $changedHere
            [void]$changedFiles.Add($rel)
        }
    }

    $targets = New-Object System.Collections.Generic.List[object]
    [void]$targets.Add([pscustomobject]@{ Rel = $aidataRel; Path = $aidataOut; Sha256 = (Get-Sha256Hex $aidataOut) })
    foreach ($rel in $changedFiles) {
        $path = Join-GamePath $OutputRoot $rel
        [void]$targets.Add([pscustomobject]@{ Rel = $rel; Path = $path; Sha256 = (Get-Sha256Hex $path) })
    }

    return [pscustomobject]@{
        AIDataPath    = $aidataOut
        Targets       = $targets.ToArray()
        ChangedFiles  = $changedFiles.ToArray()
        RemovedBlocks = $removedBlocks
        ChangedLines  = $changedLines
    }
}

function Test-ExpectedHashes {
    param([object[]]$Targets)
    $problems = New-Object System.Collections.Generic.List[string]
    foreach ($rel in $script:ExpectedAfterHashes.Keys) {
        $target = $null
        foreach ($candidate in $Targets) { if ($candidate.Rel -ieq $rel) { $target = $candidate; break } }
        if (-not $target) { [void]$problems.Add("missing generated $rel"); continue }
        $expected = [string]$script:ExpectedAfterHashes[$rel]
        if ($target.Sha256 -ne $expected) { [void]$problems.Add("$rel SHA-256 $($target.Sha256), expected $expected") }
    }
    return $problems.ToArray()
}

# --- Path safety ------------------------------------------------------------

function Assert-SafeGameDir {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path -PathType Container)) { New-Refusal "game folder not found: $Path" }
    $full = (Resolve-Path -LiteralPath $Path).Path.TrimEnd('\')
    $leaf = [System.IO.Path]::GetFileName($full)

    if ($leaf -ieq 'baseline-pristine' -or $full -match '(?i)\\baseline-pristine(\\|$)') {
        New-Refusal "refusing the immutable baseline copy: $full"
    }
    if ($full -match '(?i)\\Command and Conquer Generals Zero Hour(\\|$)') {
        New-Refusal "refusing the external reference installation: $full"
    }
    if ($full -match '(?i)\\Program Files') {
        New-Refusal "refusing an installed game folder: $full"
    }
    if ($full -match '(?i)R\.G\. Mechanics') {
        New-Refusal "refusing the real installation: $full"
    }
    return $full
}

function Resolve-GameDir {
    param([string]$Value)
    if (-not $Value) {
        $Value = Read-Host 'OFS Beta 02 game folder (contains !OFS_INI.big)'
    }
    $Value = $Value.Trim().Trim('"').Trim("'")
    if (-not $Value) { New-Refusal 'no game folder given' }
    return (Assert-SafeGameDir -Path $Value)
}

function Get-LayoutState {
    param([string]$ArchivePath)
    $item = Get-Item -LiteralPath $ArchivePath
    $sha = Get-Sha256Hex $ArchivePath
    $exact = ($item.Length -eq $script:OfsArchiveBytes) -and ($sha -eq $script:OfsArchiveSha256)
    return [pscustomobject]@{
        Path   = $ArchivePath
        Bytes  = [long]$item.Length
        Sha256 = $sha
        Exact  = [bool]$exact
    }
}

# --- Actions ----------------------------------------------------------------

function Invoke-Audit {
    param([string]$GameDir, [object]$Layout, [object]$Index, [object]$Extracted)
    $parsed = Get-ObjectSides -ObjectRels $Extracted.ObjectRels -WorkRoot $script:WorkRoot
    $lists = Get-AiLists -AIDataPath $Extracted.AIDataPath
    $rows = Get-AuditMatrix -ListMap $lists -Sides $parsed.Sides

    Write-Section 'SkirmishBuildList audit'
    Write-Matrix -Rows $rows

    foreach ($base in $script:BaseLists) {
        $row = $null
        foreach ($candidate in $rows) { if ($candidate.Name -ieq $base) { $row = $candidate; break } }
        if ($row) {
            Write-Host ("  base {0,-7} {1} entries: {2} normalize, {3} remove" -f $row.Name, $row.Entries, $row.Normalize, $row.Remove)
        }
    }

    $problems = Compare-ExpectedMatrix -Rows $rows
    Write-Section 'Result'
    if ($Layout.Exact -and $problems.Count -eq 0) {
        Write-Host '  AUDIT MATCHES THE KNOWN OFS BETA 02 MATRIX' -ForegroundColor Green
        return 0
    }
    if ($Layout.Exact) {
        Write-Host '  AUDIT DOES NOT MATCH THE KNOWN MATRIX' -ForegroundColor Yellow
    } else {
        Write-Host '  layout is not the exact OFS Beta 02 fingerprint (read-only report)' -ForegroundColor Yellow
    }
    foreach ($problem in $problems) { Write-Host ("  - " + $problem) -ForegroundColor Yellow }
    if (-not $Layout.Exact -and -not $AllowUnknown) {
        New-Refusal "unrecognized archive layout; pass -AllowUnknown to audit it: $($Layout.Path)"
    }
    if ($Layout.Exact -and $problems.Count -gt 0) { return 1 } # exact bytes, unexpected data
    return 0
}

function Invoke-Generate {
    param([string]$GameDir, [string]$OutDir, [object]$Layout, [object]$Extracted)
    $parsed = Get-ObjectSides -ObjectRels $Extracted.ObjectRels -WorkRoot $script:WorkRoot
    $lists = Get-AiLists -AIDataPath $Extracted.AIDataPath
    $rows = Get-AuditMatrix -ListMap $lists -Sides $parsed.Sides

    $matrixProblems = Compare-ExpectedMatrix -Rows $rows
    if ($matrixProblems.Count -gt 0) {
        Write-Section 'Audit deviates from the known OFS Beta 02 matrix'
        foreach ($problem in $matrixProblems) { Write-Host ("  - " + $problem) -ForegroundColor Yellow }
        Write-Host '  generating best-effort corrected files (no install)' -ForegroundColor Yellow
    }

    $plan = New-FixPlan -Rows $rows -ListMap $lists -Sides $parsed.Sides -Source $parsed.Source
    if ($plan.Review.Count -gt 0) {
        Write-Section 'Unclassified cross-side entries (left untouched)'
        foreach ($item in $plan.Review) { Write-Host ("  - " + $item) -ForegroundColor Yellow }
    }

    $outputRoot = [System.IO.Path]::GetFullPath($OutDir)
    $gameFull = [System.IO.Path]::GetFullPath($GameDir).TrimEnd('\')
    if ($outputRoot.TrimEnd('\') -eq $gameFull -or $outputRoot.StartsWith($gameFull + '\', [System.StringComparison]::OrdinalIgnoreCase)) {
        New-Refusal "output folder must not be the game folder (use -Install for that): $outputRoot"
    }
    if ($outputRoot -match '(?i)\\baseline-pristine(\\|$)') {
        New-Refusal "output folder is inside the immutable baseline copy: $outputRoot"
    }

    $fixed = New-FixedTree -WorkRoot $script:WorkRoot -OutputRoot $outputRoot -Extracted $Extracted -Plan $plan

    Write-Section 'Generated fix'
    Write-Item 'Output' $outputRoot
    Write-Item 'Removed blocks' $fixed.RemovedBlocks
    Write-Item 'Side lines changed' $fixed.ChangedLines
    foreach ($target in $fixed.Targets) { Write-Host ("  {0}  {1}" -f $target.Sha256, $target.Rel) }

    $hashProblems = Test-ExpectedHashes -Targets $fixed.Targets
    $postProblems = Compare-FixedTree -FixedAIDataPath $fixed.AIDataPath -FixedObjectRels $Extracted.ObjectRels -FixedRoot $outputRoot -BeforeRows $rows

    Write-Section 'Self-check'
    if ($hashProblems.Count -eq 0) {
        Write-Host '  generated AIData/SecretWeapon/Socom files match the validated hashes' -ForegroundColor Green
    } else {
        foreach ($problem in $hashProblems) { Write-Host ("  - " + $problem) -ForegroundColor Yellow }
    }
    if ($postProblems.Count -eq 0) {
        Write-Host '  base lists consistent; per-general lists unchanged' -ForegroundColor Green
        return 0
    }
    foreach ($problem in $postProblems) { Write-Host ("  - " + $problem) -ForegroundColor Red }
    Write-Host '  generated tree FAILED the post-fix audit' -ForegroundColor Red
    return 1
}

function Invoke-Install {
    param([string]$GameDir, [object]$Layout, [object]$Extracted)
    if (-not $Layout.Exact) {
        New-Refusal ("-Install requires the exact OFS Beta 02 archive (bytes {0}, SHA-256 {1}); got {2} bytes, SHA-256 {3}. -AllowUnknown never permits install." -f $script:OfsArchiveBytes, $script:OfsArchiveSha256, $Layout.Bytes, $Layout.Sha256)
    }

    $parsed = Get-ObjectSides -ObjectRels $Extracted.ObjectRels -WorkRoot $script:WorkRoot
    $lists = Get-AiLists -AIDataPath $Extracted.AIDataPath
    $rows = Get-AuditMatrix -ListMap $lists -Sides $parsed.Sides
    $problems = Compare-ExpectedMatrix -Rows $rows
    if ($problems.Count -gt 0) {
        Write-Section 'Refusing to install: audit does not match the known matrix'
        foreach ($problem in $problems) { Write-Host ("  - " + $problem) -ForegroundColor Red }
        New-Refusal 'unexpected audit counts; the archive is not the audited OFS Beta 02 data'
    }

    $journalRoot = Join-Path $GameDir $script:JournalDirName
    $journalPath = Join-Path $journalRoot 'journal.json'
    if (Test-Path -LiteralPath $journalPath) { New-Refusal "a journal already exists; run -Restore first: $journalPath" }
    if (Test-Path -LiteralPath $journalRoot) { New-Refusal "leftover state folder exists; inspect and remove it first: $journalRoot" }

    $plan = New-FixPlan -Rows $rows -ListMap $lists -Sides $parsed.Sides -Source $parsed.Source
    if ($plan.Review.Count -gt 0) { New-Refusal ("unclassified cross-side entries: " + (($plan.Review | Select-Object -First 3) -join '; ')) }

    $fixed = New-FixedTree -WorkRoot $script:WorkRoot -OutputRoot $script:InstallOutRoot -Extracted $Extracted -Plan $plan
    $postProblems = Compare-FixedTree -FixedAIDataPath $fixed.AIDataPath -FixedObjectRels $Extracted.ObjectRels -FixedRoot $script:InstallOutRoot -BeforeRows $rows
    if ($postProblems.Count -gt 0) {
        foreach ($problem in $postProblems) { Write-Host ("  - " + $problem) -ForegroundColor Red }
        New-Refusal 'generated fix failed the post-fix audit'
    }
    $hashProblems = Test-ExpectedHashes -Targets $fixed.Targets
    if ($hashProblems.Count -gt 0) {
        foreach ($problem in $hashProblems) { Write-Host ("  - " + $problem) -ForegroundColor Red }
        New-Refusal 'generated fix does not reproduce the validated file hashes'
    }

    # Journal, back up, install.
    $backupRoot = Join-Path $journalRoot 'backup'
    [void](New-Item -ItemType Directory -Path $backupRoot -Force)

    $records = New-Object System.Collections.Generic.List[object]
    $written = New-Object System.Collections.Generic.List[string]
    try {
        foreach ($target in $fixed.Targets) {
            $destination = Join-GamePath $GameDir $target.Rel
            $existed = Test-Path -LiteralPath $destination -PathType Leaf
            $before = $null
            $backupRel = $null
            if ($existed) {
                $before = Get-Sha256Hex $destination
                $backupPath = Join-GamePath $backupRoot $target.Rel
                $backupParent = [System.IO.Path]::GetDirectoryName($backupPath)
                if (-not (Test-Path -LiteralPath $backupParent)) { [void](New-Item -ItemType Directory -Path $backupParent -Force) }
                [System.IO.File]::Copy($destination, $backupPath, $true)
                $backupRel = $target.Rel
                if ((Get-Sha256Hex $backupPath) -ne $before) { throw "backup verification failed for $($target.Rel)" }
            }

            $parent = [System.IO.Path]::GetDirectoryName($destination)
            if (-not (Test-Path -LiteralPath $parent)) { [void](New-Item -ItemType Directory -Path $parent -Force) }
            [System.IO.File]::Copy($target.Path, $destination, $true)
            $after = Get-Sha256Hex $destination
            if ($after -ne $target.Sha256) { throw "installed file hash mismatch for $($target.Rel)" }
            [void]$written.Add($destination)

            [void]$records.Add([pscustomobject]@{
                path        = $target.Rel
                existed     = [bool]$existed
                before_sha256 = $before
                after_sha256  = $after
                backup      = $backupRel
            })
        }

        $journal = [ordered]@{
            tool            = $script:ToolName
            journal_version = 1
            created_utc     = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
            game_dir        = $GameDir
            archive         = $script:OfsArchiveName
            archive_size    = $Layout.Bytes
            archive_sha256  = $Layout.Sha256
            targets         = @($records.ToArray())
        }
        $json = $journal | ConvertTo-Json -Depth 8
        $utf8 = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::WriteAllText($journalPath, $json, $utf8)
    } catch {
        $message = $_.Exception.Message
        # Roll back: restore what existed before, delete what this run added.
        $backupRootForRollback = $backupRoot
        foreach ($record in $records) {
            $destination = Join-GamePath $GameDir $record.path
            try {
                if ($record.existed) {
                    $backupPath = Join-GamePath $backupRootForRollback $record.path
                    if (Test-Path -LiteralPath $backupPath) { [System.IO.File]::Copy($backupPath, $destination, $true) }
                } else {
                    if (Test-Path -LiteralPath $destination) { Remove-Item -LiteralPath $destination -Force }
                }
            } catch { }
        }
        try { Remove-Item -LiteralPath $journalRoot -Recurse -Force -ErrorAction Stop } catch { }
        throw "install failed and was rolled back: $message"
    }

    Write-Section 'Installed'
    foreach ($record in $records) {
        $destination = Join-GamePath $GameDir $record.path
        Write-Host ("  {0}  {1}" -f $record.after_sha256, $destination)
    }
    Write-Item 'Journal' $journalPath
    Write-Item 'Backups' $backupRoot
    Write-Host '  !OFS_INI.big and Generals.exe were not modified' -ForegroundColor Green
    return 0
}

function Invoke-Restore {
    param([string]$GameDir)
    $journalRoot = Join-Path $GameDir $script:JournalDirName
    $journalPath = Join-Path $journalRoot 'journal.json'
    if (-not (Test-Path -LiteralPath $journalPath -PathType Leaf)) { New-Refusal "no journal to restore: $journalPath" }

    $journal = Get-Content -LiteralPath $journalPath -Raw | ConvertFrom-Json
    $recordedDir = [string]$journal.game_dir
    if ($recordedDir) {
        $recordedFull = [System.IO.Path]::GetFullPath($recordedDir).TrimEnd('\')
        $gameFull = [System.IO.Path]::GetFullPath($GameDir).TrimEnd('\')
        if (-not $recordedFull.Equals($gameFull, [System.StringComparison]::OrdinalIgnoreCase)) {
            New-Refusal "journal belongs to $recordedFull, not $gameFull"
        }
    }

    $targets = @($journal.targets)
    if ($targets.Count -eq 0) { New-Refusal 'journal lists no files' }

    # Pass 1: verify nothing changed since install.
    $changed = New-Object System.Collections.Generic.List[string]
    foreach ($record in $targets) {
        $destination = Join-GamePath $GameDir $record.path
        if (-not (Test-Path -LiteralPath $destination -PathType Leaf)) {
            [void]$changed.Add("$($record.path) (missing)")
            continue
        }
        $current = Get-Sha256Hex $destination
        if ($current -ne [string]$record.after_sha256) {
            [void]$changed.Add("$($record.path) (SHA-256 $current)")
        }
        if ($record.existed -and $record.backup) {
            $backupPath = Join-GamePath (Join-Path $journalRoot 'backup') $record.backup
            if (-not (Test-Path -LiteralPath $backupPath -PathType Leaf)) { [void]$changed.Add("$($record.path) (backup missing)") }
        }
    }
    if ($changed.Count -gt 0) {
        Write-Section 'Refusing to restore'
        foreach ($item in $changed) { Write-Host ("  - modified since install: " + $item) -ForegroundColor Red }
        New-Refusal 'installed files changed; resolve them manually before restoring'
    }

    # Pass 2: restore or delete.
    $restored = New-Object System.Collections.Generic.List[string]
    foreach ($record in $targets) {
        $destination = Join-GamePath $GameDir $record.path
        if ($record.existed) {
            $backupPath = Join-GamePath (Join-Path $journalRoot 'backup') $record.backup
            [System.IO.File]::Copy($backupPath, $destination, $true)
            $now = Get-Sha256Hex $destination
            if ($now -ne [string]$record.before_sha256) { throw "restored hash mismatch for $($record.path)" }
            [void]$restored.Add("restored  $destination")
        } else {
            Remove-Item -LiteralPath $destination -Force
            [void]$restored.Add("deleted   $destination")
        }
    }

    Remove-Item -LiteralPath $journalPath -Force
    $backupRoot = Join-Path $journalRoot 'backup'
    if (Test-Path -LiteralPath $backupRoot) { Remove-Item -LiteralPath $backupRoot -Recurse -Force }
    if ((Test-Path -LiteralPath $journalRoot) -and @(Get-ChildItem -LiteralPath $journalRoot -Force).Count -eq 0) {
        Remove-Item -LiteralPath $journalRoot -Force
    }

    Write-Section 'Restored'
    foreach ($item in $restored) { Write-Host ("  " + $item) }
    Write-Item 'Journal removed' $journalPath
    return 0
}

# --- Entry point ------------------------------------------------------------

function Show-Usage {
    Write-Host 'OFS Beta 02 AI compatibility patcher'
    Write-Host ''
    Write-Host 'Usage:'
    Write-Host '  OfsPatcher.ps1 -GameDir <folder> -Audit'
    Write-Host '  OfsPatcher.ps1 -GameDir <folder> -Generate <outdir>'
    Write-Host '  OfsPatcher.ps1 -GameDir <folder> -Install'
    Write-Host '  OfsPatcher.ps1 -GameDir <folder> -Restore'
    Write-Host ''
    Write-Host 'Options:'
    Write-Host '  -AllowUnknown  Permit -Audit/-Generate on a non-matching layout (never -Install)'
}

function Invoke-Main {
    $actions = New-Object System.Collections.Generic.List[string]
    if ($Audit) { [void]$actions.Add('Audit') }
    if ($Generate -ne '') { [void]$actions.Add('Generate') }
    if ($Install) { [void]$actions.Add('Install') }
    if ($Restore) { [void]$actions.Add('Restore') }
    if ($actions.Count -ne 1) {
        Show-Usage
        Write-Host "REFUSED: choose exactly one action (got $($actions.Count))" -ForegroundColor Red
        return 2
    }
    $action = $actions[0]

    Write-Host ''
    Write-Host ("OFS AI compatibility patcher v{0}  [{1}]" -f $script:ToolVersion, $action) -ForegroundColor Cyan

    $resolvedGameDir = Resolve-GameDir -Value $GameDir
    Write-Item 'Game folder' $resolvedGameDir

    if ($action -eq 'Restore') {
        return (Invoke-Restore -GameDir $resolvedGameDir)
    }

    $archivePath = Join-Path $resolvedGameDir $script:OfsArchiveName
    if (-not (Test-Path -LiteralPath $archivePath -PathType Leaf)) {
        New-Refusal "not an OFS folder (no $($script:OfsArchiveName)): $resolvedGameDir"
    }

    $layout = Get-LayoutState -ArchivePath $archivePath
    Write-Item 'Archive' $archivePath
    Write-Item 'Bytes' ('{0:N0}' -f $layout.Bytes)
    if ($layout.Exact) {
        Write-Item 'SHA-256' ($layout.Sha256 + '  (OFS Beta 02, exact)')
    } else {
        Write-Item 'SHA-256' ($layout.Sha256 + '  (UNKNOWN layout)')
        if (-not $AllowUnknown) {
            New-Refusal ("not the exact OFS Beta 02 archive (expected {0} bytes, SHA-256 {1}); pass -AllowUnknown for a read-only report" -f $script:OfsArchiveBytes, $script:OfsArchiveSha256)
        }
        if ($action -eq 'Install') { New-Refusal 'install requires the exact OFS Beta 02 archive' }
    }

    $index = Read-BigIndex -Path $archivePath
    Write-Item 'Archive entries' ("{0} entries, {1:N0} header bytes" -f $index.Entries.Length, $index.HeaderSize)

    $script:WorkRoot = New-TempFolder -Label 'work'
    $script:InstallOutRoot = $null
    try {
        $extracted = Expand-ObjectInis -ArchivePath $archivePath -Index $index -WorkRoot $script:WorkRoot
        Write-Item 'Object INIs' ("{0} files (archive order)" -f $extracted.ObjectRels.Length)

        switch ($action) {
            'Audit' { return (Invoke-Audit -GameDir $resolvedGameDir -Layout $layout -Index $index -Extracted $extracted) }
            'Generate' {
                if (-not $Generate.Trim()) { New-Refusal '-Generate needs an output folder' }
                return (Invoke-Generate -GameDir $resolvedGameDir -OutDir $Generate -Layout $layout -Extracted $extracted)
            }
            'Install' {
                $script:InstallOutRoot = New-TempFolder -Label 'fixed'
                return (Invoke-Install -GameDir $resolvedGameDir -Layout $layout -Extracted $extracted)
            }
        }
    } finally {
        Remove-TempFolder $script:WorkRoot
        if ($script:InstallOutRoot) { Remove-TempFolder $script:InstallOutRoot }
    }
    return 1
}

$exitCode = 1
try {
    $exitCode = Invoke-Main
} catch {
    $message = $_.Exception.Message
    if ($message.StartsWith('REFUSED: ', [System.StringComparison]::Ordinal)) {
        Write-Host ''
        Write-Host $message -ForegroundColor Red
        $exitCode = 2
    } else {
        Write-Host ''
        Write-Host ("ERROR: " + $message) -ForegroundColor Red
        $exitCode = 1
    }
}
exit $exitCode
