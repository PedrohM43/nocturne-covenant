# Ferramenta idempotente de integração dos assets de Véspera (5.21.1).
# Lê NC_ASSETS_521 (originais do Muse, NUNCA modificados), valida hashes
# contra o manifesto artístico, copia/converte SOMENTE o consumido pelo
# código e registra origem e saída separadamente (hash + dimensões).
# Segunda execução sem mudanças: COPIED=0 CONVERTED=0 (só SKIPPED).
param(
  [string]$AssetsRoot = "C:\Users\King\Downloads\Nocturne Covenant\05 Artes\NC_ASSETS_521",
  [string]$ProjectRoot = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_CITY_5211"
)
$ProgressPreference = "SilentlyContinue"
$ErrorActionPreference = "Continue"
$Dest = Join-Path $ProjectRoot "assets\city"
New-Item -ItemType Directory -Force $Dest | Out-Null
$FF = "C:\Users\King\AppData\Local\Programs\Insights Capture V3\resources\app.asar.unpacked\resources\ffmpeg\bin\ffmpeg.exe"
$report = [ordered]@{ source = $AssetsRoot; found = (Test-Path $AssetsRoot);
  copied = 0; converted = 0; skipped = 0; removed = 0; invalid = @(); assets = @(); hotspots = 0 }

# Conjuntos consumidos pelo código (integração seletiva 5.21.1).
# Fora do pacote: conceitos/referências/prévias/originais/otimizados,
# arquitetura e detalhes de distrito, folhas *_sheet, arquétipos,
# máscaras 12-16, transição íris, varal (laundry_wave).
$envSeqs = @('beacon_flame','beacon_beam','chimney_smoke','lantern_sway',
  'banner_wave','water_ripple','boat_bob','window_glow','fog_drift',
  'cloud_drift','embers','sparks','birds_distant','dust_motes','rain_splash')
$popSeqs = @('merchant_walk','guard_walk','carrier_walk','messenger_walk',
  'residents_talk','fisher_work','resident_idle')
function Test-Consumed([string]$rel) {
  $n = ($rel -replace '\\','/').ToLower()
  if ($n -match '_sheet\.png$') { return $false }
  if ($n -eq '02_city_master/city_vespera_clean.png') { return $true }
  if ($n -match '^03_city_layers/(0[0-9]|1[01])_') { return $true }
  if ($n -match '^05_interiors/[^/]+\.png$') { return $true }
  foreach ($s in $envSeqs) { if ($n -like "06_environment/$s/*") { return $true } }
  foreach ($s in $popSeqs) { if ($n -like "07_population/$s/*") { return $true } }
  if ($n -match '^09_ui/[^/]+\.png$') { return $true }
  if ($n -match '^10_lighting/[^/]+\.png$') { return $true }
  if ($n -match '^11_weather/(fog_bank_0[12]|cloud_overlay|rain_streaks_tile)\.png$') { return $true }
  if ($n -match '^11_weather/rain_fall/[^/]+\.png$') { return $true }
  if ($n -match '^12_transitions/transition_(fog_veil_\d\d|fade_blue|vignette)\.png$') { return $true }
  return $false
}
function Get-Kind([string]$rel) {
  $n = ($rel -replace '\\','/').ToLower()
  if ($n -match '02_city_master') { return 'panorama' }
  if ($n -match '03_city_layers') {
    if ($n -match 'sky|stars|clouds') { return 'sky' }
    if ($n -match 'foreground_fog') { return 'foreground' }
    return 'layer'
  }
  if ($n -match '05_interiors') { return 'interior' }
  if ($n -match '06_environment') { return 'environment' }
  if ($n -match '07_population') { return 'population' }
  if ($n -match '09_ui/icon_') { return 'icon' }
  if ($n -match '09_ui') { return 'ui' }
  if ($n -match '10_lighting') { return 'lighting' }
  if ($n -match '11_weather') { return 'weather' }
  if ($n -match '12_transitions') { return 'transition' }
  return 'other'
}
$districts = @('beacon_tower','cathedral','order_archive','city_council','city_walls',
  'plaza_bonds','ash_tavern','memory_forge','veil_garden','infirmary','night_market',
  'lower_docks','forgotten_museum','east_cistern','iron_docks','watcher_room')
function Get-District([string]$rel) {
  $n = $rel.ToLower()
  foreach ($d in $districts) { if ($n.Contains($d)) { return $d } }
  return ''
}
function Get-Dims([string]$path) {
  if (Test-Path $FF) {
    $probe = Join-Path (Split-Path $FF) "ffprobe.exe"
    if (Test-Path $probe) {
      $o = & $probe -v error -select_streams v:0 -show_entries stream=width,height `
        -of csv=p=0 $path 2>$null
      if ($o -match '(\d+),(\d+)') { return @([int]$Matches[1], [int]$Matches[2]) }
    }
  }
  try {
    Add-Type -AssemblyName System.Drawing -ErrorAction SilentlyContinue
    $img = [Drawing.Image]::FromFile($path)
    $d = @($img.Width, $img.Height); $img.Dispose(); return $d
  } catch { return @(0, 0) }
}

if (Test-Path $AssetsRoot) {
  $expected = @{}
  $manPath = Join-Path $AssetsRoot "manifest\city_manifest.json"
  if (Test-Path $manPath) {
    try {
      $man = Get-Content $manPath -Raw -Encoding UTF8 | ConvertFrom-Json
      foreach ($a in $man.assets) { $expected[($a.path -replace '\\','/')] = $a.sha256 }
    } catch { $report.invalid += "manifest/city_manifest.json (JSON invalido)" }
  }
  $prev = @{}
  $prevPath = Join-Path $Dest "city_import_report.json"
  if (Test-Path $prevPath) {
    try {
      $pr = Get-Content $prevPath -Raw -Encoding UTF8 | ConvertFrom-Json
      foreach ($a in $pr.assets) {
        if ($a.source_path) { $prev[($a.source_path -replace '\\','/')] = $a }
      }
    } catch { }
  }
  $files = Get-ChildItem $AssetsRoot -Recurse -File |
    Where-Object { $_.Extension -match '^\.(png|webp|jpg|jpeg)$' } |
    Where-Object { Test-Consumed ($_.FullName.Substring($AssetsRoot.Length + 1)) } |
    Sort-Object FullName
  $kept = @{}
  foreach ($f in $files) {
    $rel = ($f.FullName.Substring($AssetsRoot.Length + 1) -replace '\\','/')
    $srcHash = (Get-FileHash $f.FullName -Algorithm SHA256).Hash.ToLower()
    $exp = $expected[$rel]
    if ($exp -and $exp.ToLower() -ne $srcHash) {
      $report.invalid += "$rel (hash difere do manifesto do Muse)"; continue
    }
    $bigScene = ($rel -match '03_city_layers|02_city_master|05_interiors') -and $f.Length -gt 900KB
    $seqFrame = ($rel -match '06_environment|07_population|11_weather/rain_fall') -and $f.Length -gt 220KB
    $convert = ($f.Extension -eq '.png') -and ($bigScene -or $seqFrame) -and (Test-Path $FF)
    $outRel = if ($convert) { $rel -replace '\.png$', '.webp' } else { $rel }
    $destFile = Join-Path $Dest ($outRel -replace '/', '\')
    $kept[$outRel] = $true
    $srcDims = Get-Dims $f.FullName
    $valid = $srcDims[0] -gt 0 -and $f.Length -gt 0
    $p = $prev[$rel]
    $skip = $false
    if ($p -and $p.source_sha256 -eq $srcHash -and $p.output_sha256 -and (Test-Path $destFile)) {
      $skip = (Get-FileHash $destFile -Algorithm SHA256).Hash.ToLower() -eq $p.output_sha256
    }
    if ($skip) { $report.skipped++ }
    else {
      New-Item -ItemType Directory -Force (Split-Path $destFile) | Out-Null
      if ($convert) {
        $vf = if ($bigScene) { "scale=1920:1080" } else { "null" }
        $q = if ($bigScene) { "88" } else { "85" }
        & $FF -y -v error -i $f.FullName -vf $vf -c:v libwebp -quality $q $destFile
        $report.converted++
      } else {
        Copy-Item $f.FullName $destFile -Force
        $report.copied++
      }
      $alt = if ($convert) { Join-Path $Dest ($rel -replace '/', '\') }
             else { [IO.Path]::ChangeExtension($destFile, '.webp') }
      if (($alt -ne $destFile) -and (Test-Path $alt)) {
        Remove-Item $alt -Force; Remove-Item "$alt.import" -Force -ErrorAction SilentlyContinue
      }
    }
    $outDims = Get-Dims $destFile
    $outValid = (Test-Path $destFile) -and $outDims[0] -gt 0
    if ($bigScene -and $convert -and ($outDims[0] -ne 1920 -or $outDims[1] -ne 1080)) { $outValid = $false }
    if (-not $valid -or -not $outValid) { $report.invalid += $rel }
    $depth = 1.0
    if ($rel -match '03_city_layers/(\d\d)_') { $depth = 0.55 + [int]$Matches[1] * 0.05 }
    $seq = ""; $frame = -1
    if ($rel -match '(?:06_environment|07_population|11_weather)/([^/]+)/[^/]*?(\d\d)\.png$') {
      $seq = $Matches[1]; $frame = [int]$Matches[2]
    } elseif ($rel -match '12_transitions/transition_fog_veil_(\d\d)') {
      $seq = 'transition_fog_veil'; $frame = [int]$Matches[1]
    }
    $report.assets += [ordered]@{
      file = "res://assets/city/" + $outRel
      kind = Get-Kind $rel; district = Get-District $rel; depth = $depth
      sequence = $seq; frame = $frame
      source_path = $rel; source_sha256 = $srcHash
      source_width = $srcDims[0]; source_height = $srcDims[1]; source_bytes = $f.Length
      output_sha256 = if (Test-Path $destFile) { (Get-FileHash $destFile -Algorithm SHA256).Hash.ToLower() } else { "" }
      output_width = $outDims[0]; output_height = $outDims[1]
      output_bytes = if (Test-Path $destFile) { (Get-Item $destFile).Length } else { 0 }
      converted = [bool]$convert; valid = [bool]($valid -and $outValid) }
  }
  $stale = Get-ChildItem $Dest -Recurse -File |
    Where-Object { $_.Extension -match '^\.(png|webp|jpg|jpeg)$' } |
    Where-Object { -not $kept.ContainsKey(($_.FullName.Substring($Dest.Length + 1) -replace '\\','/')) }
  foreach ($s in $stale) {
    Remove-Item $s.FullName -Force
    Remove-Item "$($s.FullName).import" -Force -ErrorAction SilentlyContinue
    $report.removed++
  }
  $hsSrc = Join-Path $AssetsRoot "manifest\city_hotspots.json"
  if (Test-Path $hsSrc) {
    $hsText = [IO.File]::ReadAllText($hsSrc, [Text.Encoding]::UTF8)
    foreach ($a in $report.assets) {
      if ($a.file -match '05_interiors/(.+)\.webp$') {
        $hsText = $hsText -replace ("05_interiors/" + $Matches[1] + "\.png"),
          ("05_interiors/" + $Matches[1] + ".webp")
      }
    }
    [IO.File]::WriteAllText((Join-Path $Dest "city_hotspots.json"), $hsText,
      [Text.UTF8Encoding]::new($false))
    try {
      $hs = Get-Content $hsSrc -Raw -Encoding UTF8 | ConvertFrom-Json
      $report.hotspots = @($hs.hotspots).Count
    } catch { $report.invalid += "manifest/city_hotspots.json (JSON invalido)" }
  }
}
$manifest = [ordered]@{ version = 2; generated_by = "city521_import_assets.ps1 (5.21.1)";
  source_found = $report.found; assets = $report.assets }
$manifest | ConvertTo-Json -Depth 6 |
  Set-Content (Join-Path $Dest "city_manifest.json") -Encoding UTF8
$report | ConvertTo-Json -Depth 6 |
  Set-Content (Join-Path $Dest "city_import_report.json") -Encoding UTF8
"ASSETS_FOUND=$($report.found) TOTAL=$($report.assets.Count) COPIED=$($report.copied) CONVERTED=$($report.converted) SKIPPED=$($report.skipped) REMOVED=$($report.removed) INVALID=$($report.invalid.Count) HOTSPOTS=$($report.hotspots)"
foreach ($i in $report.invalid) { "INVALID: $i" }
