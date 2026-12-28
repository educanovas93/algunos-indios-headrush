param([switch]$NoOpen)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$site = 'https://educanovas93.github.io/algunos-indios-headrush/'
$api = 'http://headrushprime.local/api/v1/'
$patchRoot = '/Evil/Engine/Patch/'
$paths = @{
    Gui = 'object-properties/Evil/Gui'
    Catalog = 'object-properties/Evil/API/Blocks'
    Patch = 'subtree/Evil/Engine/Patch'
    Chain = 'object-properties/Evil/Engine/Patch/Chain'
    Board = 'object-properties/Evil/Engine/FootSwitch'
    Rigs = 'object-properties/Evil/API/Rigs'
    Setlists = 'object-properties/Evil/API/Setlists'
}

function Read-Prime([string]$Object) {
    if (!$paths.ContainsKey($Object)) { throw 'Lectura fuera de la lista permitida.' }
    $args = @('-4', '-q', '--noproxy', '*', '-fsS', '--request', 'GET', '--max-time', '18', '--connect-timeout', '5')
    $raw = & curl.exe @args ($api + $paths[$Object])
    if ($LASTEXITCODE -ne 0) { throw "No se pudo leer $Object. Comprueba HeadRush Remote y la red local." }
    ($raw -join "`n") | ConvertFrom-Json -ErrorAction Stop
}

function Show-Value($Meta, $Value) {
    $opt = $Meta.'x-options'
    if ($Meta.type -eq 'boolean' -or $Value -is [string]) { return $Value }
    if ($opt.strings -and $Value -is [ValueType] -and $Value -ge 0 -and $Value -lt $opt.strings.Count) {
        return [string]$opt.strings[$Value]
    }
    if ($Meta.type -ne 'number' -or $null -eq $Meta.minimum -or $null -eq $Meta.maximum) { return $Value }
    $lo, $hi = [double]$Meta.minimum, [double]$Meta.maximum
    switch ($opt.normalizeAlgo) {
        5 { $v = $lo + ($hi - $lo) * $Value * $Value }
        6 { if ($lo -le 0) { return "$Value (API)" }; $v = $lo * [math]::Pow($hi / $lo, $Value) }
        10 { if ($Value -ge 0.99) { return 'Infinito' }; $v = (0.45 + $Value) / (1 - $Value) }
        default { if ($opt.normalizeAlgo) { return "$Value (API)" }; $v = $lo + ($hi - $lo) * $Value }
    }
    if ($opt.grid -gt 0) { $v = $lo + [math]::Round(($v - $lo) / $opt.grid) * $opt.grid }
    $suffix = if ($opt.format) { $opt.format -replace '^%[-+0-9.]*[a-z]s*', '' -replace '%%', '%' }
    if ($suffix) { return ('{0:0.##} {1}' -f $v, $suffix) }
    [math]::Round($v, 3)
}

function Get-Colour($Index, [switch]$ActualLed) {
    # These indices were cross-checked against the native backup.
    $known = @{ 1 = 'Green'; 3 = 'Yellow'; 4 = 'Orange'; 5 = 'Red'; 7 = 'Purple'; 8 = 'Blue' }
    if ($null -eq $Index -or $Index -lt 0) { return '' }
    if ($known.ContainsKey([int]$Index)) { return $known[[int]$Index] }
    if ($ActualLed -and $Index -eq 0) { return 'Sin luz' }
    "Color $Index"
}

function New-Block([int]$Slot, [string]$Name, $Patch) {
    $entry = $Patch.PSObject.Properties[$patchRoot + $Name.Replace(' ', '_')]
    if (!$entry) { return [ordered]@{ slot = $Slot; name = $Name; params = @{} } }
    $values = $entry.Value.value
    $meta = $entry.Value.meta.properties
    $parameters = [ordered]@{}
    $selection = @($values.order)
    if (!$selection.Count) { $selection = @($values.PSObject.Properties.Name) }
    foreach ($key in $selection) {
        if ($key -in @('Colour','On','PresetName','PresetName2','labels','order','disabled') -or !$meta.PSObject.Properties[$key]) { continue }
        if ($values.disabled -contains $key) { continue }
        $v = $values.PSObject.Properties[$key]
        if (!$v -or $null -eq $v.Value -or $v.Value -is [array] -or $v.Value -is [pscustomobject]) { continue }
        $parameters[$key] = Show-Value $meta.$key $v.Value
    }
    $model = if ($parameters['Type']) { $parameters['Type'] } elseif ($parameters['CabType']) { $parameters['CabType'] } else { $Name }
    [ordered]@{ slot = $Slot; name = $Name; model = $model; on = $values.On; color = Get-Colour $values.Colour; params = $parameters }
}

function New-Switch([int]$Index, $Board, $Slots) {
    $modeId = $Board."ModeNew$Index"
    if ($modeId -notin @(0,1,2)) { throw "Modo desconocido en FS$Index." }
    $module = $Board."Module$Index"
    $label = $Board."UserFootSwitchText$Index"
    if (!$label) { $label = $Board."FootSwitchText$Index" }
    $mode = @('Toggle', 'Hold', 'Escena')[$modeId]
    if ($modeId -ne 2 -and $module -eq 'Unassigned') { $mode = 'Libre'; $label = '' }
    $states = @()
    if ($modeId -eq 2) {
        $count = $Board."SceneNumberOfStates$Index"
        if ($count -notin 1,2) { throw "Número de estados no soportado en FS$Index." }
        $states = @(for ($n = 1; $n -le $count; $n++) {
            $prefix = if ($n -eq 1) { 'Scene' } else { 'State2Scene' }
            $c = if ($n -eq 1) { $Board."MacroColour$Index" } else { $Board."State2MacroColour$Index" }
            $actions = @(foreach ($slot in 1..14) {
                $key = "$prefix$($Index)_$slot"
                $value = $Board."$($key)_Mode"
                $preset = $Board."$prefix$($Index)Slot${slot}Preset"
                if ($value -notin 0,1,2) { throw "Accion desconocida en FS$Index." }
                if ($value -eq 0 -and (!$preset -or $preset -eq 'No Preset')) { continue }
                $model = $Board."$($key)_Effect"
                if ($model -cne $Slots[$slot - 1]) { throw "La escena FS$Index no coincide con la cadena." }
                [ordered]@{slot = $slot; name = $model; mode = @('Sin cambio', 'Activar', 'Desactivar')[$value]; preset = if ($preset -ne 'No Preset') { $preset } else { '' }}
            })
            [ordered]@{ label = "Estado $n"; color = Get-Colour $c; actions = $actions }
        })
    }
    $target = if ($mode -notin @('Escena','Libre')) { "$module / " + $Board."Operation$Index" } else { '' }
    [ordered]@{ number = $Index; label = $label; mode = $mode; target = $target; color = Get-Colour $Board."FootSwitchColour$Index" -ActualLed; states = $states }
}

$gui = Read-Prime Gui
if ($gui.DeviceName -notmatch '^HeadRush Prime(_\d+)?$' -or $gui.AppVersion -ne '5.2.0.2a405ee') { throw 'Modelo o firmware sin validar con este visor.' }
$initial = Read-Prime Rigs
$catalog = Read-Prime Catalog
$setlist = Read-Prime Setlists
$patch = Read-Prime Patch
$board = Read-Prime Board
$chain = $patch."$($patchRoot)Chain".value
$lastChain = Read-Prime Chain
$last = Read-Prime Rigs
$rigName = $patch."$($patchRoot)Rig".value.PresetName
if (!$rigName -or $initial.loadedID -cne $last.loadedID -or $rigName -cne $last.loadedName -or $initial.dirty -ne $last.dirty) {
    throw 'El rig cambió durante la captura. Vuelve a leer cuando termine de cargar.'
}
$slots = @(foreach ($i in 1..14) {
    $ix = $chain."ModuleType$i"
    if ($null -eq $ix -or $ix -lt 0 -or $ix -ge $catalog.ModuleTypes.Count -or $ix -ne $lastChain."ModuleType$i") {
        throw "El slot $i cambió durante la captura."
    }
    $catalog.ModuleTypes[$ix]
})
if ($chain.Routing -ne $lastChain.Routing) { throw 'El ruteo cambió durante la captura.' }
$layout = Show-Value $patch."$($patchRoot)Chain".meta.properties.Routing $chain.Routing
$blocks = @(foreach ($i in 1..14) {
    if ($slots[$i - 1] -eq 'Empty Slot') { continue }
    New-Block $i $slots[$i - 1] $patch
})
$lanes = if ($layout -eq 'Dual') {
    @([ordered]@{ label = 'Voz'; kind = 'voice'; blocks = @($blocks | Where-Object { $_.slot -le 7 }) },
      [ordered]@{ label = 'Guitarra'; kind = 'guitar'; blocks = @($blocks | Where-Object { $_.slot -ge 8 }) })
} else {
    @([ordered]@{ label = 'Cadena'; kind = 'guitar'; blocks = $blocks })
}
$nameList = @($last.AllRigNames)
if ($nameList -cnotcontains $rigName) { $nameList += $rigName }
$payload = [ordered]@{
    schema = 1
    capturedAt = [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ss.fffZ')
    inventory = $nameList
    setlist = $setlist.loadedName
    rig = [ordered]@{ name = $rigName; routing = $layout; dirty = [bool]$last.dirty; lanes = @($lanes); switches = @(1..8 | ForEach-Object { New-Switch $_ $board $slots }) }
}
$folder = Join-Path $PSScriptRoot 'backups\visor-prime'
[void][System.IO.Directory]::CreateDirectory($folder)
$file = Join-Path $folder ("Prime-" + (Get-Date -Format 'yyyyMMdd-HHmmss-fff') + '.json')
$json = $payload | ConvertTo-Json -Depth 14 -Compress
$bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
[System.IO.File]::WriteAllBytes($file, $bytes)
Write-Host "Captura guardada: $file"
if ($NoOpen) { return }

$memory = New-Object System.IO.MemoryStream
try {
    $stream = New-Object System.IO.Compression.GZipStream($memory, [System.IO.Compression.CompressionMode]::Compress, $true)
    try { $stream.Write($bytes, 0, $bytes.Length) } finally { $stream.Dispose() }
    $fragment = [Convert]::ToBase64String($memory.ToArray()).TrimEnd('=').Replace('+','-').Replace('/','_')
} finally { $memory.Dispose() }
$browser = @(
    "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
    "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
    "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
    "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe"
) | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
if ($browser -and $fragment.Length -lt 28000) {
    Start-Process -FilePath $browser -ArgumentList "$site#captura=$fragment"
} else {
    Start-Process $site
    Write-Host 'Usa Importar captura en el visor y selecciona el archivo indicado.'
}
