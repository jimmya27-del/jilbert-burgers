param([switch]$Apply)

$ErrorActionPreference = 'Stop'
$url  = 'https://cjggzkjttzrxepkdvsfd.supabase.co'
$key  = 'sb_publishable_8EHHhT82zzt3_xYLDlzSTA_-4ggrlNz'
$hdrs = @{ apikey = $key; Authorization = "Bearer $key" }
$root = 'C:\jilbert_burgers'
$menuJs = Join-Path $root 'assets\menu.js'

function Norm($s) {
  if ($null -eq $s) { return '''' }
  $d = $s.Normalize([Text.NormalizationForm]::FormD)
  $sb = New-Object System.Text.StringBuilder
  foreach ($ch in $d.ToCharArray()) {
    if ([int]$ch -lt 128) { [void]$sb.Append($ch) }
  }
  return $sb.ToString()
}

$mapaCat = @{
  'hamburguesas' = 'hamburguesas'
  'acompanantes' = 'salchipapas'
  'bebidas'      = 'bebidas'
  'combos'       = 'combos'
  'salchipapas'  = 'salchipapas'
  'postre'       = 'postres'
  'postres'      = 'postres'
}

# Mapeo manual con claves normalizadas (sin acentos, minusculas)
$mapeo = @{
  'salchipapas normal grande'      = @{ foto='assets/img/prod-salchipapas-s4.jpg'; desc=''; badge=''; orden=5 }
  'salchipapas normal pequeno'     = @{ foto='assets/img/prod-salchipapas-s5.jpg'; desc=''; badge=''; orden=3 }
  'salchipapa crispy especial'     = @{ foto='assets/img/prod-bebidas-h12.jpg'; desc=''; badge='nuevo'; orden=8 }
  'burgers crispy especial'        = @{ foto='assets/img/prod-hamburguesas-nuevo-1792107819973.jpg'; desc=''; badge=''; orden=6 }
  'burgers crispy'                 = @{ foto='assets/img/prod-hamburguesas-pollo-h9.jpg'; desc=''; badge='top'; orden=1 }
  'burgers mixta super'            = @{ foto='assets/img/prod-hamburguesas-pollo-nuevo-1792253177235.jpg'; desc=''; badge='nuevo'; orden=9 }
  'burgers de carne normal'        = @{ foto='assets/img/prod-hamburguesas-carne-h8.jpg'; desc=''; badge=''; orden=4 }
  'hamburguesa de carne especial'  = @{ foto='assets/img/prod-hamburguesas-nuevo-1792108148609.jpg'; desc=''; badge=''; orden=7 }
  'combo (1) clasico jilbert'      = @{ foto='assets/img/prod-combo-0.jpg'; desc=''; badge=''; orden=11 }
  'combo enamorados'               = @{ foto='assets/img/prod-hamburguesas-h7.jpg'; desc=''; badge=''; orden=2 }
  'combo (6) ninos'                = @{ foto='assets/img/prod-combos-descuento-h6.jpg'; desc=''; badge=''; orden=12 }
  'refresco coca-cola de 1 litro'  = @{ foto='assets/img/prod-bebidas-b6.jpg'; desc=''; badge=''; orden=13 }
  'cremitos de frutas'             = @{ foto=''; desc=''; badge=''; orden=0 }
}

$raw = Get-Content -LiteralPath $menuJs -Raw -Encoding UTF8
$jsonTxt = $raw -replace '^[\s\S]*?window\.MENU\s*=\s*', '' -replace ';\s*$', ''
$menuActual = $jsonTxt | ConvertFrom-Json
$negocio = $menuActual.negocio
$hero    = $menuActual.hero
$upsell1 = $menuActual.upsell_id
$upsell2 = $menuActual.upsell_id_2
$catMeta = @{}
if ($menuActual.categorias) {
  foreach ($cp in $menuActual.categorias.PSObject.Properties) {
    $catMeta[$cp.Name] = @{ titulo = $cp.Value.titulo; imagen = $cp.Value.imagen }
  }
}

$q = "$url/rest/v1/productos?tenant_id=eq.tenant_jilbert_01&deleted_at=is.null&activo=eq.true&disponible=eq.true&visible_en_pos=eq.true&select=id,nombre,precio,categoria,data,sales_count"
$rows = Invoke-RestMethod -Uri $q -Headers $hdrs -Method GET

$porSlug = @{}
foreach ($r in $rows) {
  $cat = (Norm ([string]$r.categoria)).ToLower()
  $slug = $mapaCat[$cat]
  if (-not $slug) { $slug = ($cat -replace '\s+','-') }
  if (-not $porSlug.ContainsKey($slug)) { $porSlug[$slug] = New-Object System.Collections.Generic.List[object] }
  $porSlug[$slug].Add($r)
}

$catsOut = [ordered]@{}
$slugsOrden = @('hamburguesas','salchipapas','combos','bebidas','postres')
$slugsExtra = $porSlug.Keys | Where-Object { $slugsOrden -notcontains $_ } | Sort-Object
foreach ($s in ($slugsOrden + $slugsExtra)) {
  if ($s -eq 'combos-descuento') { continue }
  if (-not $porSlug.ContainsKey($s)) { continue }
  if ($porSlug[$s].Count -eq 0) { continue }

  $titulo = if ($catMeta.ContainsKey($s) -and $catMeta[$s].titulo) { $catMeta[$s].titulo } else {
    switch ($s) {
      'hamburguesas' { 'Hamburguesas' }
      'salchipapas'  { 'Salchipapas' }
      'combos'       { 'Combos' }
      'bebidas'      { 'Bebidas' }
      'postres'      { 'Postres' }
      default        { $s }
    }
  }
  $imagen = if ($catMeta.ContainsKey($s) -and $catMeta[$s].imagen) { $catMeta[$s].imagen } else { '' }

  $prods = New-Object System.Collections.Generic.List[object]
  foreach ($r in $porSlug[$s]) {
    $nombre = [string]$r.nombre
    $clave = (Norm $nombre).ToLower()
    $m = if ($mapeo.ContainsKey($clave)) { $mapeo[$clave] } else { $null }
    $foto  = if ($m -and $m.foto) { $m.foto } else { '' }
    $desc  = if ($m -and $m.desc) { $m.desc } elseif ($r.data -and $r.data.desc) { [string]$r.data.desc } else { '' }
    $badge = if ($m -and $m.badge) { $m.badge } else { '' }
    $ord   = if ($m -and $null -ne $m.orden) { [int]$m.orden } else { 0 }
    $media = if ($foto) { @(@{ tipo='foto'; src=$foto }) } else { @() }

    $prods.Add([ordered]@{
      id     = [string]$r.id
      nombre = $nombre
      desc   = $desc
      precio = [double]$r.precio
      foto   = $foto
      badge  = $badge
      orden  = $ord
      sales_count = [int]$r.sales_count
      media  = $media
    })
  }
  $prodsArr = @($prods | Sort-Object -Property @{Expression={-$_.sales_count}}, @{Expression={$_.orden}})
  $catsOut[$s] = [ordered]@{ titulo = $titulo; imagen = $imagen; productos = $prodsArr }
}

$final = [ordered]@{
  negocio     = $negocio
  hero        = $hero
  categorias  = $catsOut
  upsell_id   = $upsell1
  upsell_id_2 = $upsell2
}

$nuevoJson = $final | ConvertTo-Json -Depth 100
$nuevoJs   = "// Generado desde menu.json - no editar a mano`r`nwindow.MENU = $nuevoJson;`r`n"

$res = New-Object System.Collections.Generic.List[string]
$res.Add('Modo: ' + $(if ($Apply) { 'APPLY (escribe)' } else { 'DRY-RUN (no escribe)' }))
$res.Add('Productos Zoe visibles: ' + $rows.Count)
$res.Add('Categorias resultantes: ' + ($catsOut.Keys -join ', '))
foreach ($k in $catsOut.Keys) {
  $arr = @($catsOut[$k].productos)
  $conFoto = @($arr | Where-Object { $_.foto -ne '' }).Count
  $res.Add(('  {0,16}  {1,3} productos  ({2} con foto)' -f $k, $arr.Count, $conFoto))
}
$sinMapeo = @()
foreach ($r in $rows) {
  $clave = (Norm ([string]$r.nombre)).ToLower()
  if (-not $mapeo.ContainsKey($clave)) { $sinMapeo += [string]$r.nombre }
}
if ($sinMapeo.Count -gt 0) {
  $res.Add('Productos sin mapeo (foto vacia): ' + ($sinMapeo -join ', '))
}
$res.Add('Tamano menu.js actual: ' + $raw.Length + ' chars')
$res.Add('Tamano menu.js nuevo : ' + $nuevoJs.Length + ' chars')

if ($Apply) {
  $bk2 = "$menuJs.bak-sync-$(Get-Date -Format 'yyyyMMdd_HHmmss')"
  Copy-Item -LiteralPath $menuJs -Destination $bk2
  [System.IO.File]::WriteAllText($menuJs, $nuevoJs, (New-Object System.Text.UTF8Encoding($false)))
  $res.Add('Backup: ' + $bk2)
  $res.Add('Escrito: ' + $menuJs + ' (UTF-8 sin BOM)')
}

$texto = ($res -join "`r`n")
Set-Clipboard -Value $texto
Write-Output $texto