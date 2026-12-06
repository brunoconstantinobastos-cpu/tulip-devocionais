<#
  Extrai as devocionais de um ou mais PDFs e gera app/dados/devocionais.js.
  Requer Poppler (winget install --id oschwartz10612.Poppler -e).

  Uso:
    powershell -ExecutionPolicy Bypass -File ferramentas\extrair-devocionais.ps1 [-Pdf a.pdf,b.pdf]

  Com vários PDFs, uma devocional (identificada pela data) vem do primeiro PDF
  da lista em que aparece; os seguintes só acrescentam as que faltam.

  O texto do autor não é reescrito: apenas as quebras de linha do PDF são
  unidas em parágrafos e os cabeçalhos (texto base, tema, data) são separados.
  As únicas alterações de texto são as correções aprovadas em ferramentas/errata.json.
#>
param(
  [string[]]$Pdf = @((Join-Path $PSScriptRoot "..\Devocionais.pdf"), (Join-Path $PSScriptRoot "..\Devocionais em Filipenses.pdf")),
  [string]$Saida = (Join-Path $PSScriptRoot "..\app\dados\devocionais.js"),
  [switch]$SemErrata,
  [string]$DumpLinhas
)
$ErrorActionPreference = "Stop"

# --- Localiza o pdftohtml do Poppler ---
$exe = (Get-Command pdftohtml.exe -ErrorAction SilentlyContinue).Source
if (-not $exe) {
  $exe = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Recurse -Filter pdftohtml.exe -ErrorAction SilentlyContinue |
    Select-Object -First 1 -ExpandProperty FullName
}
if (-not $exe) { throw "pdftohtml não encontrado. Instale o Poppler." }

$devs = New-Object System.Collections.Generic.List[object]
foreach ($arquivo in $Pdf) {
$fonte = Split-Path $arquivo -Leaf
$tmp = Join-Path ([IO.Path]::GetTempPath()) ("tulip-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory $tmp | Out-Null
& $exe -xml -i -q -enc UTF-8 (Resolve-Path $arquivo) (Join-Path $tmp "dev") | Out-Null

$settings = New-Object Xml.XmlReaderSettings
$settings.DtdProcessing = [Xml.DtdProcessing]::Ignore
$reader = [Xml.XmlReader]::Create((Join-Path $tmp "dev.xml"), $settings)
$xml = New-Object Xml.XmlDocument
$xml.Load($reader); $reader.Close()
Remove-Item $tmp -Recurse -Force

# --- 1. Agrupa os trechos de texto em linhas (por página) ---
$lines = New-Object System.Collections.Generic.List[object]
foreach ($page in $xml.pdf2xml.page) {
  $items = foreach ($t in $page.SelectNodes("text")) {
    [pscustomobject]@{
      top = [int]$t.top; left = [int]$t.left; w = [int]$t.width; h = [int]$t.height
      txt = $t.InnerText; bold = [bool]$t.SelectSingleNode(".//b")
    }
  }
  $pageLines = @()
  foreach ($it in ($items | Sort-Object top, left)) {
    $ln = $pageLines | Where-Object { [math]::Abs($_.top - $it.top) -le 6 -or ($it.h -lt 14 -and $it.top -ge $_.top - 2 -and $it.top -le $_.top + 12) } | Select-Object -First 1
    if (-not $ln) { $ln = [pscustomobject]@{ page = [int]$page.number; top = $it.top; segs = @() }; $pageLines += $ln }
    $ln.segs += $it
  }
  $maxRight = ($items | ForEach-Object { $_.left + $_.w } | Measure-Object -Maximum).Maximum
  foreach ($ln in ($pageLines | Sort-Object top)) {
    $segs = $ln.segs | Sort-Object left
    # Marcador de lista da fonte Symbol (U+F0B7, invisível fora do Word) vira "• "
    foreach ($s in $segs) { $s.txt = $s.txt -replace '\s*', '• ' }
    $text = (($segs | ForEach-Object { $_.txt }) -join "")
    $text = ($text -replace '\s+', ' ').Trim()
    if (-not $text) { continue }
    $nonSpace = $segs | Where-Object { $_.txt.Trim() }
    $boldChars = ($nonSpace | Where-Object { $_.bold } | ForEach-Object { $_.txt.Trim().Length } | Measure-Object -Sum).Sum
    $allChars = ($nonSpace | ForEach-Object { $_.txt.Trim().Length } | Measure-Object -Sum).Sum
    # Partes em negrito dentro da linha (para destacar citações)
    $runs = foreach ($s in $segs) { [pscustomobject]@{ t = $s.txt; b = $s.bold } }
    $lines.Add([pscustomobject]@{
      page = $ln.page; top = $ln.top
      right = ($segs | ForEach-Object { $_.left + $_.w } | Measure-Object -Maximum).Maximum
      maxRight = $maxRight
      text = $text
      allBold = ($allChars -gt 0 -and $boldChars -ge $allChars)
      runs = @($runs)
    })
  }
}

if ($DumpLinhas) {
  $lines | ForEach-Object { "{0,3} {1,4} r{2,4}/{3,4} {4} | {5}" -f $_.page, $_.top, $_.right, $_.maxRight, $(if ($_.allBold) { "B" } else { "-" }), $_.text } |
    Set-Content -Encoding UTF8 $DumpLinhas
}

# --- 2. Separa as devocionais e monta parágrafos ---
function Normalize([string]$s) { ($s -replace '\s+', ' ').Trim() }
function DateIso([string]$s) {
  $m = [regex]::Match($s, '(\d{1,2})[./](\d{1,2})[./](\d{2,4})')
  if (-not $m.Success) { return $null }
  $y = [int]$m.Groups[3].Value; if ($y -lt 100) { $y += 2000 }
  return "{0:D4}-{1:D2}-{2:D2}" -f $y, [int]$m.Groups[2].Value, [int]$m.Groups[1].Value
}
$secoes = '^(Aplicação|Aplicações|Conclusão|Oração|Reflexão)\s*[.:]?$'

$cur = $null; $para = $null; $prev = $null

function Close-Para {
  if ($script:para) {
    $runs = @(); $txt = ""
    foreach ($r in $script:para.runs) {
      $t = $r.t
      if ($txt -eq "" ) { $t = $t.TrimStart() }
      $txt += $t; $runs += [pscustomobject]@{ t = $t; b = $r.b }
    }
    # Normaliza espaços e recalcula faixas em negrito sobre o texto final
    $out = ""; $bold = @()
    foreach ($r in $runs) {
      $piece = ($r.t -replace '\s+', ' ')
      if ($out.EndsWith(" ") -and $piece.StartsWith(" ")) { $piece = $piece.Substring(1) }
      $s = $out.Length; $out += $piece
      if ($r.b -and $piece.Trim()) {
        $lead = $piece.Length - $piece.TrimStart().Length
        $trail = $piece.Length - $piece.TrimEnd().Length
        $bs = $s + $lead; $be = $out.Length - $trail
        if ($bold.Count -and $bold[-1][1] -ge $bs - 1) { $bold[-1][1] = $be } else { $bold += , @($bs, $be) }
      }
    }
    $trimmed = $out.TrimEnd()
    $bold = @($bold | Where-Object { $_[0] -lt $trimmed.Length } | ForEach-Object { , @($_[0], [math]::Min($_[1], $trimmed.Length)) })
    $block = [ordered]@{ t = "p"; x = $trimmed }
    # Parágrafo todo em negrito não precisa de faixas
    if ($bold.Count -and -not ($bold.Count -eq 1 -and $bold[0][0] -eq 0 -and $bold[0][1] -ge $trimmed.Length)) { $block.b = $bold }
    elseif ($bold.Count) { $block.forte = $true }
    if ($trimmed) { $script:cur.blocos += $block }
    $script:para = $null
  }
}

foreach ($l in $lines) {
  $t = $l.text
  if ($t -match '^5ª Igreja Presbiteriana') { continue }
  if ($t -match 'DEVOCIONAL DO CULTO EM\s*(.+)$') {
    if ($cur) { Close-Para; $devs.Add($cur) }
    $cur = [ordered]@{ culto = (DateIso $Matches[1]); dataTexto = ""; data = $null; textoBase = ""; tema = ""; blocos = @(); bencao = ""; autor = ""; fonte = $fonte; pagina = $l.page }
    $para = $null; $prev = $l; continue
  }
  if (-not $cur) { continue }
  $noCabecalho = -not $cur.data -and $cur.blocos.Count -eq 0 -and -not $para
  if ($noCabecalho -and $t -cmatch '^Texto base:\s*(.+)$') { $cur.textoBase = Normalize $Matches[1]; $prev = $l; continue }
  if ($noCabecalho -and $t -cmatch '^Tema\s*:\s*(.+)$') { $cur.tema = Normalize $Matches[1]; $prev = $l; continue }
  if ($noCabecalho -and $t -cmatch '^Data:\s*(.+)$') { $cur.dataTexto = Normalize $Matches[1]; $cur.data = DateIso $Matches[1]; $prev = $l; continue }
  if ($t -match '^Deus te aben\S{1,2}oe!?$') { Close-Para; $cur.bencao = $t; $prev = $l; continue }
  if ($t -match '^\.?Pr\.? Eliezer$') { Close-Para; $cur.autor = ($t -replace '^\.', ''); $prev = $l; continue }

  $gap = if ($prev -and $prev.page -eq $l.page) { $l.top - $prev.top } else { 0 }
  $prevShort = $prev -and ($prev.right -lt $prev.maxRight - 45)
  # Fim de parágrafo: linha anterior curta e terminada em pontuação final
  $prevPont = $prev -and ($prev.text -match '[.!?:;”"»)]\s*$')
  $prevEnd = $prevShort -and $prevPont
  $isShort = $l.right -lt $l.maxRight - 45
  $isSection = $t -match $secoes
  $isQuote = $t -match '^[“”"''(\[]'
  $isLower = $t -cmatch '^\p{Ll}'
  # Tópicos numerados ("1.", "2º", "A.", "Em primeiro lugar") nem sempre estão em negrito no PDF
  $isNumbered = ($t -match '^(\d+\s*[.º]|[A-D]\.\s|Em (primeiro|segundo|terceiro|quarto) lugar)') -and
                ($l.allBold -or $t.TrimEnd().EndsWith(".") -or ($isShort -and $gap -gt 38)) -and (-not $para -or $prevEnd -or $gap -gt 38)
  # Linha curta toda em negrito, depois de uma frase terminada: título (mesmo que a linha anterior seja longa)
  $isHeading = $isSection -or $isNumbered -or ($l.allBold -and -not $isQuote -and -not $isLower -and $isShort -and
                 -not ($t -match '^(\d\s?)?\p{L}+\.?\s\d+[.:,]\s?\d') -and
                 (-not $para -or $prevShort -or ($prevPont -and -not $prev.allBold) -or $gap -gt 38))

  # Título em negrito que continua na linha seguinte: junta as duas linhas
  $ultimo = if ($cur.blocos.Count) { $cur.blocos[-1] } else { $null }
  if (-not $para -and $ultimo -and $ultimo.t -eq "h" -and -not $ultimo.secao -and $l.allBold -and $prev.allBold -and
      -not $prevPont -and $gap -gt 0 -and $gap -le 30 -and -not $isSection -and -not $isNumbered) {
    $ultimo.x = (($ultimo.x + " " + $t) -replace '\s*[.:]$', '').Trim()
    $prev = $l; continue
  }

  if ($isHeading) {
    Close-Para
    $cur.blocos += [ordered]@{ t = "h"; x = ($t -replace '\s*[.:]$', '').Trim(); secao = [bool]$isSection }
    $prev = $l; continue
  }
  # Item de lista ("• ...") sempre começa um parágrafo novo
  $newPara = (-not $para) -or $prevEnd -or $gap -gt 38 -or $t.StartsWith("•")
  if ($newPara) { Close-Para; $para = @{ runs = @() } }
  else {
    # Junta com a linha anterior: hífen no fim da linha une sem espaço
    $last = $para.runs[-1]
    if ($last.t.TrimEnd().EndsWith("-")) { $last.t = $last.t.TrimEnd() } else { $para.runs += [pscustomobject]@{ t = " "; b = $false } }
  }
  foreach ($r in $l.runs) { $para.runs += [pscustomobject]@{ t = $r.t; b = $r.b } }
  $prev = $l
}
if ($cur) { Close-Para; $devs.Add($cur) }
}  # fim do foreach ($arquivo in $Pdf)

# --- 3. Une os PDFs (a primeira ocorrência de cada data vence), ordena e numera ---
$vistos = @{}
$unicas = foreach ($d in $devs) {
  if (-not $d.data) { throw "Devocional sem data em $($d.fonte), página $($d.pagina)." }
  if ($vistos.ContainsKey($d.data)) { continue }
  $vistos[$d.data] = $true; $d
}
$ordered = $unicas | Sort-Object { $_.data }
$i = 0
$final = foreach ($d in $ordered) {
  $i++
  $d.dia = $i
  $d
}

# --- 4. Aplica a errata aprovada (ferramentas/errata.json) ---
# Cada item age sobre um trecho exato numa devocional (pela data). Falha se o trecho
# não aparecer exatamente uma vez, para nenhuma correção se perder em silêncio.
#   tipo "trocar" (padrão): troca 'de' por 'para'
#   tipo "separar": divide o parágrafo em dois, começando o segundo em 'de'
#   tipo "titulo": 'de', no início do parágrafo, vira subtítulo
#   campo (ex.: "dataTexto"): troca 'de' por 'para' num campo do cabeçalho
$errataArq = Join-Path $PSScriptRoot "errata.json"
if ((Test-Path $errataArq) -and -not $SemErrata) {
  $errata = ([IO.File]::ReadAllText($errataArq, [Text.Encoding]::UTF8) | ConvertFrom-Json).itens
  $aplicadas = 0
  # Faixas em negrito [s,e] que caem em [ini,fim), deslocadas para começar em ini
  function Recorta-Faixas($faixas, [int]$ini, [int]$fim) {
    @($faixas | Where-Object { $_[1] -gt $ini -and $_[0] -lt $fim } |
      ForEach-Object { , @(([math]::Max($_[0], $ini) - $ini), ([math]::Min($_[1], $fim) - $ini)) })
  }
  foreach ($e in $errata) {
    $d = $final | Where-Object { $_.data -eq $e.data } | Select-Object -First 1
    if (-not $d) { throw "Errata (ponto $($e.ponto)): devocional de $($e.data) não encontrada." }
    $tipo = if ($e.tipo) { $e.tipo } else { "trocar" }

    # Campo do cabeçalho (ex.: "dataTexto"): troca simples
    if ($e.campo) {
      $v = [string]$d[$e.campo]
      $n = ([regex]::Matches($v, [regex]::Escape($e.de))).Count
      if ($n -ne 1) { throw "Errata (ponto $($e.ponto)): '$($e.de)' aparece $n vez(es) em $($e.campo) de $($e.data); esperado 1." }
      $d[$e.campo] = $v.Replace($e.de, $e.para)
      $aplicadas++; continue
    }

    $alvos = @()
    foreach ($b in $d.blocos) {
      $n = 0; $p = 0
      while (($p = $b.x.IndexOf($e.de, $p, [StringComparison]::Ordinal)) -ge 0) { $n++; $p += $e.de.Length }
      if ($n) { $alvos += , @($b, $n) }
    }
    $total = ($alvos | ForEach-Object { $_[1] } | Measure-Object -Sum).Sum
    if ($total -ne 1) { throw "Errata (ponto $($e.ponto)): '$($e.de)' aparece $total vez(es) em $($e.data); esperado 1." }
    $b = $alvos[0][0]
    $idx = $b.x.IndexOf($e.de, [StringComparison]::Ordinal)
    $bi = [array]::IndexOf(@($d.blocos), $b)
    $lista = New-Object System.Collections.ArrayList
    foreach ($x in $d.blocos) { [void]$lista.Add($x) }

    if ($tipo -eq "trocar") {
      $fim = $idx + $e.de.Length; $delta = $e.para.Length - $e.de.Length
      $b.x = $b.x.Substring(0, $idx) + $e.para + $b.x.Substring($fim)
      if ($b.Contains("b")) {
        $b.b = @($b.b | ForEach-Object {
          $s = $_[0]; $t = $_[1]
          if ($s -ge $fim) { $s += $delta }
          if ($t -ge $fim) { $t += $delta }
          , @($s, $t)
        })
      }
    }
    elseif ($tipo -eq "separar") {
      # Divide o parágrafo em dois, começando o segundo no trecho indicado
      if ($b.t -ne "p" -or $idx -eq 0) { throw "Errata (ponto $($e.ponto)): 'separar' precisa de um trecho no meio de um parágrafo." }
      $esq = $b.x.Substring(0, $idx).TrimEnd()
      $novo = [ordered]@{ t = "p"; x = $b.x.Substring($idx) }
      if ($b.Contains("b")) {
        $fb = Recorta-Faixas $b.b $idx $b.x.Length; if ($fb.Count) { $novo.b = $fb }
        $fa = Recorta-Faixas $b.b 0 $esq.Length; if ($fa.Count) { $b.b = $fa } else { $b.Remove("b") }
      }
      if ($b.Contains("forte")) { $novo.forte = $true }
      $b.x = $esq
      $lista.Insert($bi + 1, $novo)
    }
    elseif ($tipo -eq "titulo") {
      # O trecho do início do parágrafo passa a ser um subtítulo
      if ($b.t -ne "p" -or $idx -ne 0) { throw "Errata (ponto $($e.ponto)): 'titulo' precisa de um trecho no início de um parágrafo." }
      $resto = $b.x.Substring($e.de.Length).TrimStart()
      $corte = $b.x.Length - $resto.Length
      if ($b.Contains("b")) { $fb = Recorta-Faixas $b.b $corte $b.x.Length; if ($fb.Count) { $b.b = $fb } else { $b.Remove("b") } }
      $b.x = $resto
      $lista.Insert($bi, [ordered]@{ t = "h"; x = $e.de.Trim(); secao = $false })
    }
    else { throw "Errata (ponto $($e.ponto)): tipo '$tipo' desconhecido." }
    $d.blocos = @($lista.ToArray())
    $aplicadas++
  }
  "Errata: $aplicadas correções aplicadas."
}

$json = ConvertTo-Json @($final) -Depth 8 -Compress
$header = "// Gerado por ferramentas/extrair-devocionais.ps1 em $(Get-Date -Format 'yyyy-MM-dd HH:mm'). Não edite à mão.`n"
New-Item -ItemType Directory -Force (Split-Path $Saida) | Out-Null
[IO.File]::WriteAllText($Saida, $header + "window.DEVOCIONAIS = " + $json + ";`n", (New-Object Text.UTF8Encoding($false)))
"{0} devocionais gravadas em {1}" -f $i, (Resolve-Path $Saida)
$final | ForEach-Object { "Dia {0,2}  {1}  {2} pág.{3,3}  {4}  |  {5}" -f $_.dia, $_.data, $_.fonte, $_.pagina, $_.textoBase, $_.tema }
