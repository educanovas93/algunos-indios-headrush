param([string]$PatchFile, [string]$CatalogFile)

function Convert-ParameterValue($Meta, $Value, [switch]$ToApi) {
    $opt = $Meta.'x-options'
    foreach ($n in @($Meta.minimum,$Meta.maximum,$opt.grid,$Value)) {
        if (($n -isnot [decimal] -and $n -isnot [double] -and $n -isnot [int] -and $n -isnot [long]) -or
            [double]::IsInfinity($n) -or [double]::IsNaN($n)) { throw "Invalid numeric metadata or value [$n]" }
    }
    $Value = [double]$Value
    $lo = [double]$Meta.minimum
    $hi = [double]$Meta.maximum
    $step = $opt.grid
    $exp = $null -ne $opt.PSObject.Properties['normalizeAlgo']
    if ($Meta.type -ne 'number' -or $hi -le $lo -or $step -le 0 -or
        ($exp -and ($opt.normalizeAlgo -ne 6 -or $lo -le 0))) { throw 'Unsupported metadata' }
    if ($ToApi) {
        $ticks = ($Value-$lo)/$step
        if ($Value -lt $lo -or $Value -gt $hi -or [math]::Abs($ticks-[math]::Round($ticks)) -gt 0.0001) { throw 'Invalid range or grid' }
        if ($exp) { return [math]::Log($Value/$lo)/[math]::Log($hi/$lo) }
        return ($Value-$lo)/($hi-$lo)
    }
    if ($Value -lt 0 -or $Value -gt 1) { throw 'Invalid normalized value' }
    if ($exp) { return $lo*[math]::Pow($hi/$lo,$Value) }
    return $lo+($hi-$lo)*$Value
}

function Get-PrimeData([ValidateSet('object-properties/Evil/Engine/FootSwitch','object-properties/Evil/Gui','object-properties/Evil/API/Blocks','subtree/Evil/Engine/Patch','object-properties/Evil/Engine/Patch/Rig')]$Path) {
    $json = & curl.exe -q --noproxy '*' -fsS --max-time 15 -w '\n%{http_code}' "http://headrushprime.local/api/v1/$Path"
    if ($LASTEXITCODE -ne 0 -or $json[-1] -ne '200') { throw "GET failed $Path" }
    ($json[0..($json.Count-2)] -join "`n") | ConvertFrom-Json -ErrorAction Stop
}

function Get-PrimeSlots($Chain,$Catalog) {
    if ($Catalog.ModuleTypes -isnot [array]) { throw 'Missing ModuleTypes' }
    foreach ($i in 1..14) {
        $id = $Chain."ModuleType$i"
        if (($id -isnot [int] -and $id -isnot [long]) -or $id -lt 0 -or $id -ge $Catalog.ModuleTypes.Count -or !$Catalog.ModuleTypes[$id]) { throw "Unknown slot $i" }
        [pscustomobject]@{Slot=$i; Id=$id; Model=$Catalog.ModuleTypes[$id]}
    }
}

function Get-PrimeSwitches($Board,$Slots) {
    $keys = @($Board.psobject.Properties.Name -match '^ModeNew[0-9]+$')
    if ($keys.Count -ne 8 -or $Slots.Count -ne 14) { throw 'Unexpected layout' }
    foreach ($i in 1..8) {
        $mode = $Board."ModeNew$i"
        if ($mode -notin @(0,1,2)) { throw "Unknown switch mode $i" }
        $label = $Board."FootSwitchText$i"
        if ($mode -ne 2) {
            $module = $Board."Module$i"
            if (!$module) { throw "Missing module $i" }
            "FS$i [$label] $(@('Toggle','Hold')[$mode]) $module"
            continue
        }
        $states = $Board."SceneNumberOfStates$i"
        if ($states -notin @(1,2)) { throw "Unknown states $i" }
        foreach ($state in 1..$states) {
            $prefix = if ($state -eq 1) { 'Scene' } else { 'State2Scene' }
            $actions = foreach ($j in 1..14) {
                $key = "$prefix$($i)_$j"
                $model = $Board."$($key)_Effect"
                $action = $Board."$($key)_Mode"
                $preset = $Board."$prefix$($i)Slot$($j)Preset"
                if ($model -cne $Slots[$j-1].Model -or $action -notin @(0,1,2) -or !$preset) {
                    throw "Inconsistent scene $i state $state slot $j"
                }
                if ($action -ne 0 -or $preset -ne 'No Preset') {
                    "#$j $model $(@('Keep','On','Off')[$action]) ($preset)"
                }
            }
            "FS$i [$label] Scene $state | $($actions -join ', ')"
        }
    }
}
if ($MyInvocation.InvocationName -eq '.') { return }
$ErrorActionPreference = 'Stop'
if ($PatchFile -and $CatalogFile) {
    $patch = Get-Content -LiteralPath $PatchFile -Raw -Encoding UTF8 | ConvertFrom-Json
    $catalog = Get-Content -LiteralPath $CatalogFile -Raw -Encoding UTF8 | ConvertFrom-Json
} elseif ($PatchFile -or $CatalogFile) { throw 'Provide both files' }
else {
    $gui = Get-PrimeData object-properties/Evil/Gui
    if ($gui.DeviceName -notmatch '^HeadRush Prime(_\d+)?$' -or $gui.AppVersion -ne '5.2.0.2a405ee') { throw 'Unexpected device or firmware' }
    "Prime $($gui.AppVersion)"
    $catalog = Get-PrimeData object-properties/Evil/API/Blocks
    $board = Get-PrimeData object-properties/Evil/Engine/FootSwitch
    $patch = Get-PrimeData subtree/Evil/Engine/Patch
}
$base = '/Evil/Engine/Patch/'
$name = $patch."$($base)Rig".value.PresetName
if (!$name) { throw 'Missing rig' }
if (!$PatchFile -and (Get-PrimeData object-properties/Evil/Engine/Patch/Rig).PresetName -cne $name) { throw 'Rig changed' }
$chain = $patch."$($base)Chain"
$routes = $chain.meta.properties.Routing.'x-options'.strings
$r = $chain.value.Routing
if ($null -eq $r -or $r -lt 0 -or $r -ge $routes.Count) { throw 'Unknown routing' }
$v = $patch."$($base)Input_Vocal"
"$name | $($routes[$r]) | LockVox=$($v.value.LockVox)"
$slots = Get-PrimeSlots $chain.value $catalog
$slots | Format-Table
foreach ($key in 'HP','EQMid','EQMidF','EQHigh','EQHighF','EQLow','GateThresh','FilterThreshold') {
    if ($null -eq $v.value.$key) { throw "Missing $key" }
    $x = Convert-ParameterValue $v.meta.properties.$key $v.value.$key
    "$key = $([math]::Round($x,2))"
}
if (!$PatchFile) { Get-PrimeSwitches $board $slots }
