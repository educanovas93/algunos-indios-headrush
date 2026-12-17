param([string]$Capture,[string]$PlanFile)
. "$PSScriptRoot\Prime.ps1"
. "$PSScriptRoot\Compare.ps1"

function Assert-PreviewPlan($Plan,$Snapshot) {
    if (!$Plan.Source -or $Plan.Source -cne $Snapshot.Rig -or !$Plan.Target -or
        $Plan.TargetMix -notin @(0,5,6) -or $null -eq $Plan.CurrentMix -or
        $Plan.RemoveSlots.Count -ne 6 -or (Compare-Object @(1,2,3,4,6,7) $Plan.RemoveSlots) -or
        $Plan.ReleaseScenes.Count -ne 2) {throw 'Invalid plan'}
    $release = @($Plan.ReleaseScenes) + @($Plan.ReleaseToggle)
    if (@($release | Sort-Object -Unique).Count -ne 3) {throw 'Duplicate switch'}
    foreach ($index in ($release + $Plan.RemoveSlots)) {
        if (($index -isnot [int] -and $index -isnot [long]) -or $index -lt 1 -or $index -gt 8) {throw 'Invalid index'}
    }
    foreach ($file in 'patch.json','FootSwitch.json','catalog.json','gui.json') {
        if (!$Snapshot.Hashes[$file] -or $Plan.Hashes.$file -ne $Snapshot.Hashes[$file]) {throw "Baseline mismatch $file"}
    }
}
function Assert-VocalScene($Board,$Index,$Removed) {
    $count = $Board."SceneNumberOfStates$Index"
    if ($count -notin @(1,2)) { throw 'Unknown states' }
    foreach ($n in 1..$count) {
        $p = if ($n -eq 1) {'Scene'} else {'State2Scene'}
        foreach ($k in 'DoubleSwitch','PathSwitch','ExtAmp') {
            if ($Board."$p$k$Index" -ne 0) { throw 'External or routing action' }
        }
        if ($Board."$($p)MIDIOut$Index" -cne '--') { throw 'MIDI action' }
        foreach ($j in 1..14) {
            if ($Board."$p$($Index)Slot$($j)Preset" -cne 'No Preset') { throw 'Scene preset' }
            if ($j -notin $Removed -and $Board."$p$($Index)_$($j)_Mode" -ne 0) { throw 'Protected slot action' }
        }
    }
}

function Assert-VirtualDelta($Changes,$Plan) {
    $expected = @('Root/Name','Root/Slots/5/Settings/Mix')
    foreach ($i in $Plan.RemoveSlots) { $expected += "Root/Slots/$i/Block" }
    foreach ($i in ($Plan.ReleaseScenes + @($Plan.ReleaseToggle))) { $expected += "Root/Switches/$i/Assignment" }
    if ($Changes.Count -ne $expected.Count -or (Compare-Object $expected $Changes.Path -CaseSensitive)) {
        throw 'Unexpected virtual changes'
    }
}

function New-VocalPreview($Snapshot,$Catalog,$Plan) {
    $Name = $Plan.Target
    Assert-PreviewPlan $Plan $Snapshot
    $p = $Snapshot.Patch
    $b = $Snapshot.Board
    $base = '/Evil/Engine/Patch/'
    $chain = $p."$($base)Chain"
    $removed = $Plan.RemoveSlots
    if ($Snapshot.Firmware -cne '5.2.0.2a405ee' -or !$b -or !$Name.Trim() -or $Name.Trim() -eq $Snapshot.Rig -or
        $chain.value.Routing -ne 6 -or $chain.meta.properties.Routing.'x-options'.strings[6] -cne 'Dual' -or
        $p."$($base)Input_Vocal".value.LockVox -ne $true) { throw 'Unexpected baseline' }
    $slots = Get-PrimeSlots $chain.value $Catalog
    $summary = @(Get-PrimeSwitches $b $slots)
    if ($slots[4].Model -cne 'AIR Reverb 2' -or $slots[13].Model -cne 'AIR Reverb' -or
        $slots[4].Id -ne 36 -or $slots[13].Id -ne 35 -or $Catalog.ModuleTypes[0] -cne 'Empty Slot') { throw 'Reverb identity' }
    $fx = $p."$($base)AIR_Reverb_2"
    $meta = $fx.meta.properties.Mix
    if ($fx.value.On -ne $true -or $meta.minimum -ne 0 -or $meta.maximum -ne 100 -or
        [math]::Abs((Convert-ParameterValue $meta $fx.value.Mix)-$Plan.CurrentMix) -gt 0.001) { throw 'Unexpected reverb' }
    $mix = Convert-ParameterValue $meta $Plan.TargetMix -ToApi
    if ([math]::Abs($mix-$Plan.TargetMix/100) -gt 0.000001) {throw 'Mix scale'}
    $model = [ordered]@{Name=$Snapshot.Rig;Slots=@{};Switches=@{};Protected=@{}}
    foreach ($key in 'Input','Input_Vocal','Output','Output_Vocal') {
        $v = $p."$base$key".value
        if (!$v) { throw "Missing $key" }
        $model.Protected[$key] = $v
    }
    $model.Protected.Routing = $chain.value.Routing
    foreach ($slot in $slots) {
        $j = $slot.Slot
        $v = $p."$base$($slot.Model.Replace(' ','_'))".value
        if ($slot.Id -ne 0 -and !$v) { throw "Missing block $j" }
        if ($j -in $removed -and ($slot.Id -eq 0 -or $v.On -ne $false)) {throw 'Unexpected active block'}
        $entry = @{Block=$slot.Model;Id=$slot.Id;Settings=$v}
        if ($j -in $removed) {
            # One atomic array per removable block for a reversible diff.
            $entry = @{Block=@($entry)}
        }
        $model.Slots["$j"] = $entry
    }
    foreach ($i in 1..8) {
        $module = $b."Module$i"
        if ($i -in $Plan.ReleaseScenes) {
            if ($b."ModeNew$i" -ne 2) {throw 'Expected scene'}
            Assert-VocalScene $b $i $removed
        } elseif ($b."ModeNew$i" -ne 0 -or ($i -eq $Plan.ReleaseToggle -and $module -cne 'Vocal Doubler') -or
            ($i -ne $Plan.ReleaseToggle -and $module -in $slots[0,1,2,3,5,6].Model)) {throw 'Unexpected switch'}
        $model.Switches["$i"] = @{Assignment=@($summary | Where-Object { $_ -like "FS$i *" })}
    }
    $before = $model | ConvertTo-Json -Depth 60 -Compress | ConvertFrom-Json
    $after = $model | ConvertTo-Json -Depth 60 -Compress | ConvertFrom-Json
    $after.Name = $Name
    foreach ($i in $removed) { $after.Slots."$i".Block = @() }
    foreach ($i in ($Plan.ReleaseScenes + @($Plan.ReleaseToggle))) { $after.Switches."$i".Assignment = @() }
    $after.Slots.'5'.Settings.Mix = $mix
    $delta = @(Compare-Fields $before $after 'Root')
    Assert-VirtualDelta $delta $Plan
    $null = Undo-LocalChanges $after $before
    [pscustomobject]@{Format='Offline preview only - not importable';SourceHashes=$Snapshot.Hashes
        Original=$before;Candidate=$after;Changes=$delta;RollbackVerified=$true}
}

if ($MyInvocation.InvocationName -eq '.') {return}
$ErrorActionPreference='Stop'
$snapshot = Read-VerifiedCapture $Capture
if (!$snapshot.Hashes['catalog.json']) {throw 'Wrong source'}
$catalog = Get-Content -LiteralPath (Join-Path $Capture catalog.json) -Raw -Encoding UTF8 | ConvertFrom-Json
$plan = Get-Content -LiteralPath $PlanFile -Raw -Encoding UTF8 | ConvertFrom-Json
$result = New-VocalPreview $snapshot $catalog $plan
$folder = New-Item -ItemType Directory -Path (Join-Path $PSScriptRoot ("backups/preview-"+[guid]::NewGuid()))
$file = Join-Path $folder.FullName preview.json
$result | ConvertTo-Json -Depth 70 | Set-Content -LiteralPath $file -Encoding UTF8
$read = Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json
Assert-VirtualDelta @(Compare-Fields $read.Original $read.Candidate 'Root') $plan
$null = Undo-LocalChanges $read.Candidate $read.Original
$file
$read.Changes.Path
