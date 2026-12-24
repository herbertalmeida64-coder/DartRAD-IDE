# Empacota o DartRAD IDE num MSIX para a Microsoft Store (m6-plataformas-1-3-2, Parte 1).
#
#   powershell -ExecutionPolicy Bypass -File installer\compilar_msix.ps1 [-Pasta <Release>]
#       [-Nome <Package/Identity/Name>] [-Editor "CN=..."] [-EditorVisivel <nome>]
#
# Parte da pasta Release ja compilada (por omissao a da pasta neutra do compilar_pasta_neutra.ps1) e:
#   1. copia-a para uma pasta da corrida e recusa ficheiros de depuracao;
#   2. faz os icones PNG (44, 50, 150 e 310x150) a partir do windows\runner\resources\app_icon.ico;
#   3. faz o AppxManifest.xml a partir de installer\msix\AppxManifest.modelo.xml, com a versao do
#      pubspec (1.0.3+20 da 1.0.3.0: a Store exige 0 na 4.a parte) e a identidade dada;
#   4. procura caminhos de desenvolvimento e chaves privadas (compilar_pasta_neutra.ps1 -SoProcurar);
#   5. empacota com o makeappx.exe do Windows SDK e confere o pacote desempacotando-o.
# O .msix fica em installer\Output, SEM assinatura: a Store assina-o ela propria. Nenhum certificado e
# usado e nada e submetido. Sem os valores do Partner Center (-Nome, -Editor, -EditorVisivel), entram
# "PREENCHER" e o pacote NAO SERVE PARA A STORE (o guiao avisa). Leva so o IDE: o LaLa e as ferramentas
# continuam no setup Inno.
# Cada processo corre pelo processo_limitado.ps1 (PROTOCOLO 5.1). Texto em ASCII (PowerShell 5.1).
param(
    [string]$Pasta = 'C:\build\dartrad\build\windows\x64\runner\Release',
    [ValidatePattern('^[A-Za-z0-9.-]{3,50}$')] [string]$Nome = 'PREENCHER',
    [ValidatePattern('^CN=[^<>"&]+$')] [string]$Editor = 'CN=PREENCHER',
    [ValidatePattern('^[^<>"&]{1,256}$')] [string]$EditorVisivel = 'PREENCHER',
    [string]$Saida = (Join-Path $PSScriptRoot 'Output'),
    [string]$MakeAppx = '',
    # m3-lancamento-14: a pasta do registo da loja (a que o compilar_pasta_neutra -Loja escreveu); o SHA-256
    # e o tamanho do MSIX juntam-se ao registo.txt dela.
    [string]$Registos = ''
)
$ErrorActionPreference = 'Stop'
$raiz = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'processo_limitado.ps1')
$corrida = Start-CorridaTemp

function Passo([string]$texto) { Write-Host ''; Write-Host "== $texto" -ForegroundColor Cyan }
function Falha([string]$texto) { Write-Host ''; Write-Host "ERRO: $texto" -ForegroundColor Red; Stop-CorridaTemp; exit 1 }
function Correr([string]$exe, [string[]]$argumentos, [double]$minutos) {
    try { Invoke-Limitado -Exe $exe -Argumentos $argumentos -Minutos $minutos } catch { Falha $_.Exception.Message }
}

# Um PNG [largura]x[altura] com o icone ao centro, do tamanho do lado menor.
# A maior imagem do .ico como Bitmap. A de 256 vem em PNG dentro do .ico, e o Icon.ToBitmap do .NET
# Framework nao a abre: le-se o diretorio do .ico a mao.
function Read-MaiorImagemIco([string]$ico) {
    Add-Type -AssemblyName System.Drawing
    $b = [IO.File]::ReadAllBytes($ico)
    $n = [BitConverter]::ToUInt16($b, 4)
    $melhor = -1; $area = -1
    for ($i = 0; $i -lt $n; $i++) {
        $e = 6 + 16 * $i
        $w = if ($b[$e] -eq 0) { 256 } else { $b[$e] }
        $h = if ($b[$e + 1] -eq 0) { 256 } else { $b[$e + 1] }
        if ($w * $h -gt $area) { $area = $w * $h; $melhor = $e }
    }
    if ($melhor -lt 0) { throw "O $ico nao tem imagens." }
    $tam = [BitConverter]::ToInt32($b, $melhor + 8)
    $pos = [BitConverter]::ToInt32($b, $melhor + 12)
    $dados = New-Object byte[] $tam
    [Array]::Copy($b, $pos, $dados, 0, $tam)
    if ($tam -ge 8 -and $dados[0] -eq 0x89 -and $dados[1] -eq 0x50 -and $dados[2] -eq 0x4E -and $dados[3] -eq 0x47) {
        return New-Object System.Drawing.Bitmap (New-Object IO.MemoryStream (, $dados))
    }
    # Um .ico de uma so imagem (BMP), para o System.Drawing.Icon.
    $um = New-Object byte[] (22 + $tam)
    [Array]::Copy($b, 0, $um, 0, 6); $um[4] = 1; $um[5] = 0
    [Array]::Copy($b, $melhor, $um, 6, 12)
    [Array]::Copy([BitConverter]::GetBytes([int]22), 0, $um, 18, 4)
    [Array]::Copy($dados, 0, $um, 22, $tam)
    $icone = New-Object System.Drawing.Icon (New-Object IO.MemoryStream (, $um))
    try { return $icone.ToBitmap() } finally { $icone.Dispose() }
}

function Write-IconePng([string]$ico, [int]$largura, [int]$altura, [string]$destino) {
    $lado = [Math]::Min($largura, $altura)
    $fonte = Read-MaiorImagemIco $ico
    $bmp = New-Object System.Drawing.Bitmap $largura, $altura
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    try {
        $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $g.Clear([System.Drawing.Color]::Transparent)
        $g.DrawImage($fonte, [int](($largura - $lado) / 2), [int](($altura - $lado) / 2), $lado, $lado)
        $bmp.Save($destino, [System.Drawing.Imaging.ImageFormat]::Png)
    } finally { $g.Dispose(); $bmp.Dispose(); $fonte.Dispose() }
}

# ---------------------------------------------------------------- 1. Copia da pasta Release
Passo "1/5 Pasta Release: $Pasta"
if (-not [IO.Path]::IsPathRooted($Pasta) -or -not (Test-Path -LiteralPath (Join-Path $Pasta 'dartrad_studio.exe'))) {
    Falha "Nao ha dartrad_studio.exe em $Pasta (compila primeiro, ou -Pasta com caminho absoluto)."
}
# So uma build da Store (compilar_pasta_neutra.ps1 -Loja): sem ela o IDE traria a procura de atualizacoes
# propria, que a certificacao recusa. A marca dartrad_loja.json, ao lado da pasta Release, tem o SHA-256 do exe.
$marcaLoja = Join-Path (Split-Path -Parent $Pasta) 'dartrad_loja.json'
if (-not (Test-Path -LiteralPath $marcaLoja)) {
    Falha "Falta ${marcaLoja}: a pasta Release nao e de uma build da Store (compilar_pasta_neutra.ps1 -Loja)."
}
try { $loja = [IO.File]::ReadAllText($marcaLoja) | ConvertFrom-Json } catch { Falha "A marca $marcaLoja nao e JSON valido." }
$hExe = (Get-FileHash -LiteralPath (Join-Path $Pasta 'dartrad_studio.exe') -Algorithm SHA256).Hash.ToLower()
if ($loja.loja -ne $true -or $loja.sha256_exe -ne $hExe) {
    Falha "A marca $marcaLoja nao e deste dartrad_studio.exe (compilado outra vez sem -Loja?)."
}
Write-Host '  build da Store (DARTRAD_LOJA): sem a procura de atualizacoes propria'
$pacote = Join-Path $corrida.Pasta 'pacote'
$codigo = Correr (Join-Path $env:SystemRoot 'System32\robocopy.exe') @($Pasta, $pacote, '/E', '/NFL', '/NDL', '/NJH', '/NJS', '/NP') 15
if ($codigo -ge 8) { Falha "O robocopy da pasta Release falhou (codigo $codigo)." }
# O -Include nao funciona com -LiteralPath no PowerShell 5.1: filtra-se pela extensao.
$depuracao = @(Get-ChildItem -LiteralPath $pacote -Recurse -File | Where-Object { @(".symbols", ".pdb", ".map", ".ilk", ".exp", ".lib") -contains $_.Extension.ToLowerInvariant() })
if ($depuracao.Count) { Falha "Ha ficheiros de depuracao na pasta Release: $($depuracao[0].Name)" }
# O LaLa nao vai na Store: sai o indexador das bibliotecas (a build -Loja nao o carrega; Seguranca, LOW).
$soLaLa = @('data\flutter_assets\tool\jarvis_indexar.py', 'data\flutter_assets\tool\jarvis_biblioteca.py')
foreach ($s in $soLaLa) {
    if (Test-Path -LiteralPath (Join-Path $pacote $s)) {
        Remove-Item -LiteralPath (Join-Path $pacote $s) -Force
        Write-Host "  sem $s (so para o LaLa)"
    }
}

# ---------------------------------------------------------------- 2. Icones
Passo '2/5 Icones PNG a partir do app_icon.ico'
$ico = Join-Path $raiz 'windows\runner\resources\app_icon.ico'
if (-not (Test-Path -LiteralPath $ico)) { Falha "Nao encontrei $ico" }
$assets = Join-Path $pacote 'Assets'
New-Item -ItemType Directory -Force $assets | Out-Null
$icones = @(
    @('Square44x44Logo.png', 44, 44), @('StoreLogo.png', 50, 50),
    @('Square150x150Logo.png', 150, 150), @('Wide310x150Logo.png', 310, 150)
)
foreach ($i in $icones) {
    try { Write-IconePng $ico $i[1] $i[2] (Join-Path $assets $i[0]) } catch { Falha "O icone $($i[0]) falhou: $($_.Exception.Message)" }
}
Write-Host "  $($icones.Count) icones em Assets"

# ---------------------------------------------------------------- 3. Manifesto
Passo '3/5 AppxManifest.xml'
$pubspec = [IO.File]::ReadAllText((Join-Path $raiz 'pubspec.yaml'))
$m = [regex]::Match($pubspec, '(?m)^version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)\s*$')
if (-not $m.Success) { Falha 'O pubspec.yaml nao tem uma "version: x.y.z+n".' }
$versao = "$($m.Groups[1].Value).$($m.Groups[2].Value).$($m.Groups[3].Value).0"
$modelo = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'msix\AppxManifest.modelo.xml'))
$manifesto = $modelo.Replace('{{NOME}}', $Nome).Replace('{{EDITOR}}', $Editor).
    Replace('{{EDITOR_VISIVEL}}', $EditorVisivel).Replace('{{VERSAO}}', $versao)
if ($manifesto -match '\{\{[A-Z_]+\}\}') { Falha 'O manifesto ainda tem marcadores {{...}} por trocar.' }
try { [void][xml]$manifesto } catch { Falha "O manifesto nao e XML valido: $($_.Exception.Message)" }
[IO.File]::WriteAllText((Join-Path $pacote 'AppxManifest.xml'), $manifesto, (New-Object Text.UTF8Encoding $false))
Write-Host "  versao $versao (do pubspec $($m.Groups[0].Value.Trim())), identidade $Nome / $Editor"

# ---------------------------------------------------------------- 4. Procura
Passo '4/5 Caminhos de desenvolvimento e chaves privadas'
$codigo = Correr (Join-Path $PSScriptRoot 'compilar_pasta_neutra.ps1') @('-SoProcurar', '-Pasta', $pacote) 15
if ($codigo -ne 0) { Falha 'A procura encontrou caminhos de desenvolvimento ou chaves no pacote (ver acima).' }

# ---------------------------------------------------------------- 5. makeappx
Passo '5/5 makeappx pack e conferencia'
if (-not $MakeAppx) {
    $MakeAppx = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin\*\x64\makeappx.exe" -ErrorAction SilentlyContinue |
        Sort-Object { [version](Split-Path -Leaf (Split-Path -Parent (Split-Path -Parent $_.FullName))) } |
        Select-Object -Last 1 -ExpandProperty FullName
}
if (-not $MakeAppx -or -not (Test-Path -LiteralPath $MakeAppx)) { Falha 'Nao encontrei o makeappx.exe do Windows SDK (opcao -MakeAppx).' }
New-Item -ItemType Directory -Force $Saida | Out-Null
$sufixo = if ($Nome -eq 'PREENCHER') { '_teste' } else { '' }
$msix = Join-Path $Saida "DartRAD_IDE_$($versao)$sufixo.msix"
$codigo = Correr $MakeAppx @('pack', '/o', '/h', 'SHA256', '/d', $pacote, '/p', $msix) 15
if ($codigo -ne 0) { Falha "O makeappx pack falhou (codigo $codigo)." }
$conferir = Join-Path $corrida.Pasta 'conferir'
$codigo = Correr $MakeAppx @('unpack', '/o', '/p', $msix, '/d', $conferir) 15
if ($codigo -ne 0) { Falha "O makeappx unpack falhou (codigo $codigo): o pacote nao abre." }
foreach ($s in $soLaLa) { if (Test-Path -LiteralPath (Join-Path $conferir $s)) { Falha "O pacote ainda leva $s." } }
foreach ($f in 'AppxManifest.xml', 'dartrad_studio.exe', 'AppxSignature.p7x') {
    $existe = Test-Path -LiteralPath (Join-Path $conferir $f)
    if ($f -eq 'AppxSignature.p7x') { if ($existe) { Falha 'O pacote vem assinado: este guiao nunca assina.' } }
    elseif (-not $existe) { Falha "O pacote nao tem $f." }
}
$hash = (Get-FileHash -LiteralPath $msix -Algorithm SHA256).Hash.ToLower()
Write-Host ''
Write-Host 'FEITO' -ForegroundColor Green
Write-Host "  $msix"
Write-Host "  $((Get-Item -LiteralPath $msix).Length) bytes, SHA-256 $hash, sem assinatura (a Store assina)"
if ($Registos) {
    $reg = Join-Path $Registos 'registo.txt'
    if (-not (Test-Path -LiteralPath $reg -PathType Leaf)) { Falha "-Registos: nao ha $reg (corre antes o compilar_pasta_neutra -Loja)." }
    $linhas = @("msix=$(Split-Path -Leaf $msix)", "msix_bytes=$((Get-Item -LiteralPath $msix).Length)", "msix_sha256=$hash")
    [IO.File]::AppendAllLines($reg, [string[]]$linhas, (New-Object Text.UTF8Encoding $false))
    Write-Host "  registo: $reg"
}
if ($Nome -eq 'PREENCHER' -or $Editor -eq 'CN=PREENCHER' -or $EditorVisivel -eq 'PREENCHER') {
    Write-Host '  AVISO: identidade PREENCHER: este pacote NAO SERVE PARA A STORE (faltam os valores do Partner Center).' -ForegroundColor Yellow
}
Stop-CorridaTemp
exit 0
