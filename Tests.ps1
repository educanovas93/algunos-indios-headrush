$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\Prime.ps1"
function Assert-Rejected([scriptblock]$Action) {
    try { $null = & $Action } catch { return }
    throw 'Expected rejection'
}
$m = @{type='number';minimum=-12;maximum=12;'x-options'=[pscustomobject]@{grid=0.20000000298}}
if ([math]::Abs((Convert-ParameterValue $m (-2) -ToApi)-5/12) -gt 1e-6) {throw 'EQ'}
Assert-Rejected { Convert-ParameterValue $m 13 -ToApi }
Assert-Rejected { Convert-ParameterValue $m 0.1 -ToApi }
Assert-Rejected { Convert-ParameterValue $m (-0.01) }
$m = @{type='number';minimum=5;maximum=1000;'x-options'=[pscustomobject]@{grid=1;normalizeAlgo=6}}
if ([math]::Abs((Convert-ParameterValue $m 0.088708095)-8) -gt 0.001) {throw 'HP'}
$x = Convert-ParameterValue $m 100 -ToApi
if ([math]::Abs((Convert-ParameterValue $m $x)-100) -gt 1e-6) {throw 'Round trip'}
$m.'x-options'.normalizeAlgo=10
Assert-Rejected { Convert-ParameterValue $m 0.5 }
$c = @{}
1..14 | ForEach-Object { $c["ModuleType$_"]=0 }
$c.ModuleType5=1
$b = @{ModuleTypes=@('Empty','FX')}
$s = Get-PrimeSlots $c $b
if ($s.Count -ne 14 -or $s[4].Model -ne 'FX') {throw 'Catalog'}
$c.ModuleType14=2
Assert-Rejected { Get-PrimeSlots $c $b }
$board = [pscustomobject]@{}
foreach ($i in 1..8) {
    $board | Add-Member "ModeNew$i" 0
    $board | Add-Member "Module$i" 'Unassigned'
}
$board.ModeNew1=2
$board | Add-Member SceneNumberOfStates1 2
foreach ($prefix in 'Scene1','State2Scene1') {
    foreach ($j in 1..14) {
        $board | Add-Member "$($prefix)_$($j)_Effect" $s[$j-1].Model
        $board | Add-Member "$($prefix)_$($j)_Mode" 0
        $board | Add-Member "$($prefix)Slot$($j)Preset" 'No Preset'
    }
}
$board.State2Scene1_5_Mode=2
$lines=Get-PrimeSwitches $board $s
if ($lines.Count -ne 9 -or $lines[1] -notmatch 'FX Off') {throw 'Second state'}
$board.Scene1_5_Effect='Unexpected'
Assert-Rejected { Get-PrimeSwitches $board $s }
. "$PSScriptRoot\Compare.ps1"
$old = '{"a/b":{"Mix":0.13,"On":true},"list":[1,2]}' | ConvertFrom-Json
$new = '{"a/b":{"Mix":0.05,"On":true},"list":[1,2]}' | ConvertFrom-Json
$delta = @(Compare-Fields $old $new 'Root')
if ($delta.Count -ne 1 -or $delta[0].Path -ne 'Root/a~1b/Mix') {throw 'Diff'}
$restored = Undo-LocalChanges $new $old
if ($restored.'a/b'.Mix -ne 0.13 -or $new.'a/b'.Mix -ne 0.05) {throw 'Undo'}
$new | Add-Member extra 1
Assert-Rejected { Undo-LocalChanges $new $old }
$dir = New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid()))
try {
    $fixture = @{
        'gui.json'='{"DeviceName":"Test","AppVersion":"1"}'
        'patch.json'='{"/Evil/Engine/Patch/Rig":{"value":{"PresetName":"Test"}}}'
        'before.json'='{"PresetName":"Test"}'
        'after.json'='{"PresetName":"Test"}'
    }
    foreach ($file in $fixture.Keys) {
        $path = Join-Path $dir.FullName $file
        Set-Content $path $fixture[$file] -Encoding ascii
        Add-Content "$dir\SHA256.txt" "$((Get-FileHash $path).Hash)  $file" -Encoding ascii
    }
    $verified = Read-VerifiedCapture $dir.FullName
    if ($verified.Rig -ne 'Test') {throw 'Fixture'}
    Add-Content "$dir\patch.json" 'corrupt'
    Assert-Rejected { Read-VerifiedCapture $dir.FullName }
} finally {
    foreach ($file in @($fixture.Keys) + 'SHA256.txt') {
        Remove-Item -LiteralPath (Join-Path $dir.FullName $file) -ErrorAction SilentlyContinue
    }
    [IO.Directory]::Delete($dir.FullName)
}
. "$PSScriptRoot\Preview.ps1"
$hashes = @{'patch.json'='a';'FootSwitch.json'='b';'catalog.json'='c';'gui.json'='d'}
$source = @{Rig='Demo';Hashes=$hashes}
$plan = @{Source='Demo';Target='Demo B';CurrentMix=20;TargetMix=6;Hashes=$hashes.Clone()
    RemoveSlots=@(1,2,3,4,6,7);ReleaseScenes=@(2,7);ReleaseToggle=8}
Assert-PreviewPlan $plan $source
$plan.Hashes['patch.json']='changed'
Assert-Rejected { Assert-PreviewPlan $plan $source }
$plan.Hashes['patch.json']='a'
$plan.RemoveSlots[5]=14
Assert-Rejected { Assert-PreviewPlan $plan $source }
$plan.RemoveSlots[5]=7
$paths = @('Name','Slots/5/Settings/Mix','Switches/2/Assignment','Switches/7/Assignment','Switches/8/Assignment')
foreach ($i in $plan.RemoveSlots) { $paths += "Slots/$i/Block" }
$diff = @($paths | ForEach-Object { [pscustomobject]@{Path="Root/$_"} })
Assert-VirtualDelta $diff $plan
$diff[1].Path='Root/Slots/14/Settings/Mix'
Assert-Rejected { Assert-VirtualDelta $diff $plan }
$scene = @{SceneNumberOfStates2=1;SceneDoubleSwitch2=0;ScenePathSwitch2=0;SceneExtAmp2=0;SceneMIDIOut2='--'}
foreach ($j in 1..14) {
    $scene."Scene2Slot$($j)Preset"='No Preset'
    $scene."Scene2_$($j)_Mode"=0
}
Assert-VocalScene $scene 2 $plan.RemoveSlots
$scene.Scene2_9_Mode=1
Assert-Rejected { Assert-VocalScene $scene 2 $plan.RemoveSlots }
'OK'
