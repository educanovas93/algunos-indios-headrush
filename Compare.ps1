param([string]$Baseline,[string]$Current,[switch]$RecoverLocal)

function Read-VerifiedCapture([string]$Directory) {
    $hashes = @{}
    foreach ($line in Get-Content -LiteralPath (Join-Path $Directory SHA256.txt) -ErrorAction Stop) {
        if ($line -notmatch '^([a-f0-9]{64})  ([a-z0-9_-]+\.json)$') { throw 'Invalid manifest' }
        $file = $Matches[2]
        $hash = $Matches[1]
        $path = Join-Path $Directory $file
        if ($hashes.ContainsKey($file) -or (Get-FileHash -LiteralPath $path -ErrorAction Stop).Hash -ne $hash) {
            throw "Integrity failure $file"
        }
        $hashes[$file] = $hash
    }
    $data = @{}
    foreach ($file in 'gui.json','patch.json','after.json','FootSwitch.json') {
        if (!$hashes[$file]) {
            if ($file -eq 'FootSwitch.json') { continue }
            throw "Missing $file"
        }
        $data[$file] = Get-Content -LiteralPath (Join-Path $Directory $file) -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop
    }
    $first = if ($hashes['before.json']) { 'before.json' } else { 'Rig.json' }
    $rig = $data['patch.json'].'/Evil/Engine/Patch/Rig'.value.PresetName
    $gui = $data['gui.json']
    if (!$rig -or !$gui.DeviceName -or !$gui.AppVersion -or $rig -cne $data['after.json'].PresetName -or
        $hashes[$first] -ne $hashes['after.json'] -or ($hashes['end.json'] -and $hashes['end.json'] -ne $hashes['after.json']) -or
        $hashes['FootSwitch.json'] -ne $hashes['switch2.json']) { throw 'Inconsistent capture' }
    [pscustomobject]@{Rig=$rig; Device=$gui.DeviceName; Firmware=$gui.AppVersion; Hashes=$hashes
        Patch=$data['patch.json']; Board=$data['FootSwitch.json']}
}

function Compare-Fields($Old,$New,[string]$Path) {
    if ($Old -is [pscustomobject] -and $New -is [pscustomobject]) {
        $names = @($Old.psobject.Properties.Name) + @($New.psobject.Properties.Name)
        foreach ($key in ($names | Sort-Object -Unique -CaseSensitive)) {
            if (!$key) { continue }
            $escaped = $key.Replace('~','~0').Replace('/','~1')
            if ($Old.psobject.Properties[$key] -and $New.psobject.Properties[$key]) {
                Compare-Fields $Old.$key $New.$key "$Path/$escaped"
            } else {
                [pscustomobject]@{Path="$Path/$escaped";Before=$Old.$key;After=$New.$key;Kind='Structure'}
            }
        }
        return
    }
    $left = ConvertTo-Json -InputObject $Old -Compress -Depth 60
    $right = ConvertTo-Json -InputObject $New -Compress -Depth 60
    if ($left -cne $right) {
        [pscustomobject]@{Path=$Path;Before=$left;After=$right;Kind='Value'}
    }
}

function Undo-LocalChanges($CurrentObject,$ReferenceObject) {
    # Detached preview only. Never apply paths from external input.
    $copy = ConvertTo-Json -InputObject $CurrentObject -Depth 60 -Compress | ConvertFrom-Json
    $delta = @(Compare-Fields $ReferenceObject $copy 'Root')
    foreach ($change in $delta) {
        if ($change.Kind -ne 'Value') { throw 'Structure changed' }
        $parts = $change.Path.Split('/') | ForEach-Object { $_.Replace('~1','/').Replace('~0','~') }
        $target = $copy
        $source = $ReferenceObject
        for ($i=1; $i -lt $parts.Count-1; $i++) {
            $target = $target.($parts[$i])
            $source = $source.($parts[$i])
        }
        $key = $parts[-1]
        $target.$key = $source.$key
    }
    if (@(Compare-Fields $ReferenceObject $copy 'Root').Count) { throw 'Rollback mismatch' }
    $copy
}
function Restore-LocalCapture($Source,$Reference,$Destination) {
    $dir = New-Item -ItemType Directory -Path $Destination -ErrorAction Stop
    foreach ($file in @($Reference.Hashes.Keys) + 'SHA256.txt') {
        Copy-Item -LiteralPath (Join-Path $Source $file) -Destination $dir.FullName -ErrorAction Stop
    }
    $check = Read-VerifiedCapture $dir.FullName
    if ($check.Hashes.Count -ne $Reference.Hashes.Count) { throw 'Recovered file count mismatch' }
    foreach ($file in $Reference.Hashes.Keys) {
        if ($check.Hashes[$file] -ne $Reference.Hashes[$file]) { throw "Recovery mismatch $file" }
    }
    $dir.FullName
}

if ($MyInvocation.InvocationName -eq '.') { return }
$ErrorActionPreference = 'Stop'
if (!$Baseline -or !$Current) { throw 'Provide baseline and current directories' }
$a = Read-VerifiedCapture $Baseline
$b = Read-VerifiedCapture $Current
foreach ($key in 'Rig','Device','Firmware') {
    if ($a.$key -cne $b.$key) { throw "Different $key" }
}
$changes = @(
    if ($a.Hashes['patch.json'] -ne $b.Hashes['patch.json']) { Compare-Fields $a.Patch $b.Patch 'Patch' }
    if ($a.Board -and $b.Board) {
        if ($a.Hashes['FootSwitch.json'] -ne $b.Hashes['FootSwitch.json']) { Compare-Fields $a.Board $b.Board 'FootSwitch' }
    } else { Write-Warning 'FootSwitch unavailable in one or both captures' }
)
"$($a.Rig) | Patch and available switches | $($changes.Count) differences"
$changes
if ($RecoverLocal) {
    Restore-LocalCapture $Baseline $a (Join-Path $PSScriptRoot ("backups/recovery-" + [guid]::NewGuid()))
}
