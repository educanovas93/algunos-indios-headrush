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
'OK'
