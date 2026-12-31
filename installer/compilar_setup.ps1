# Compila o setup do DartRAD Studio de uma ponta à outra, com um só comando.
#
#   powershell -ExecutionPolicy Bypass -File installer\compilar_setup.ps1
#
# Passos (para ao primeiro que falhar, com o motivo):
#   1. Versão: lê-a do pubspec.yaml e confirma que kIdeVersion (lib\ui\dialogs.dart) e AppVersion
#      (installer\DartRAD.iss) dizem o mesmo. Se não, falha e diz onde.
#   2. Confirma o que o setup precisa: Flutter, Inno Setup 6, a pasta do LaLa, o acervo, o BOM do .iss.
#   3. flutter clean, flutter pub get, flutter build windows --release --obfuscate, com os símbolos
#      (para ler os erros de quem usa) em installer\Simbolos\<versão>: fora do setup, fora do git e
#      nunca publicados. Confere que na pasta empacotada não fica nenhum ficheiro de depuração.
#   4. installer\preparar_biblioteca.ps1 (bibliotecas e índices do LaLa).
#   5. ISCC installer\DartRAD.iss.
#   6. Confere o resultado: versão do exe, ícone do exe e do setup, tamanho ("leve"), SHA-256.
#
# Opções:
#   -Teste           Setup de teste: versões diferentes só avisam, e o ficheiro sai com "_teste" no
#                    nome, para nunca se confundir com o que se publica.
#   -SemClean        Não corre o flutter clean (mais rápido; NÃO usar para o setup final: o ícone e
#                    os recursos do exe podem ficar os da compilação anterior).
#   -SemBiblioteca   Aproveita installer\biblioteca como está (falha se não existir).
#   -SemCompilarExe  Aproveita o exe que já está em build\ (só com -Teste).
#   -Definir a=b     Passa /Da=b ao ISCC (repetível com vírgulas), por exemplo para os testes das
#                    descargas. Só com -Teste.
#   -Sufixo x        Texto a mais no nome do setup de teste (o "_" antes é posto pelo script).
#   -Registos <pasta> (m3-lancamento-14) Antes do ISCC, guarda lá a lista completa da Release e do LaLa
#                    (installer\registo_build.ps1), e o registo inteiro do ISCC (sem /Qp) em iscc.log.
#                    Quem a dá é o compilar_pasta_neutra (saidas-portao\builds\...); caminho absoluto e local.
#
# Nada é publicado: o setup fica em installer\Output.
param(
    [switch]$Teste,
    [switch]$SemClean,
    [switch]$SemBiblioteca,
    [switch]$SemCompilarExe,
    # A build da Microsoft Store: o exe com DARTRAD_LOJA=true e a marca dartrad_loja.json, sem setup Inno.
    [switch]$Loja,
    # A build portátil: o exe com DARTRAD_PORTATIL=true e a marca dartrad_portatil.json, sem setup Inno e sem rede.
    [switch]$Portatil,
    [string[]]$Definir = @(),
    [ValidatePattern('^[A-Za-z0-9._-]*$')] [string]$Sufixo = '',
    [string]$Flutter = (Join-Path $env:USERPROFILE 'flutter\bin'),
    [string]$Iscc = (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe'),
    [int]$TamanhoMaximoMB = 300,
    [string]$Registos = ''
)
$ErrorActionPreference = 'Stop'
$raiz = Split-Path -Parent $PSScriptRoot
if ($Registos -and (-not [IO.Path]::IsPathRooted($Registos) -or $Registos.StartsWith('\\') -or $Registos -notmatch '^[A-Za-z]:\\')) {
    Write-Host "ERRO: -Registos tem de ser um caminho absoluto e local (X:\...): $Registos" -ForegroundColor Red
    exit 1
}
$iss = Join-Path $PSScriptRoot 'DartRAD.iss'
$inicio = Get-Date
. (Join-Path $PSScriptRoot 'processo_limitado.ps1')
$null = Start-CorridaTemp

function Passo([string]$texto) { Write-Host ''; Write-Host "== $texto" -ForegroundColor Cyan }
function Falha([string]$texto) {
    Write-Host ''
    Write-Host "ERRO: $texto" -ForegroundColor Red
    Stop-CorridaTemp
    exit 1
}
# PROTOCOLO 5.1: cada processo com limite de tempo, PID guardado, sem stdin, com o TEMP/TMP da corrida e
# sem esperar pelos descendentes (installer\processo_limitado.ps1).
function Correr([string]$exe, [string[]]$argumentos, [int]$minutos) {
    try { Invoke-Limitado -Exe $exe -Argumentos $argumentos -Minutos $minutos } catch { Falha $_.Exception.Message }
}
function LerTexto([string]$ficheiro) { [IO.File]::ReadAllText($ficheiro, [Text.Encoding]::UTF8) }
# Um #define "Nome" do .iss.
function Definicao([string]$texto, [string]$nome) {
    $m = [regex]::Match($texto, '(?m)^\s*#define\s+' + $nome + '\s+"([^"]*)"')
    if ($m.Success) { $m.Groups[1].Value } else { $null }
}
# Posição de uma sequência de bytes dentro de um ficheiro (-1 se não estiver lá).
function ProcurarBytes([string]$ficheiro, [byte[]]$agulha) {
    $latin = [Text.Encoding]::GetEncoding(28591)
    $palheiro = $latin.GetString([IO.File]::ReadAllBytes($ficheiro))
    $palheiro.IndexOf($latin.GetString($agulha), [StringComparison]::Ordinal)
}
# A maior imagem de um .ico (os bytes, tal como vão para os recursos de um exe).
function MaiorImagemDoIco([string]$ico) {
    $b = [IO.File]::ReadAllBytes($ico)
    $n = [BitConverter]::ToUInt16($b, 4)
    $melhor = $null; $maior = 0
    for ($i = 0; $i -lt $n; $i++) {
        $o = 6 + 16 * $i
        $tam = [BitConverter]::ToUInt32($b, $o + 8)
        $pos = [BitConverter]::ToUInt32($b, $o + 12)
        if ($tam -gt $maior) { $maior = $tam; $melhor = @($pos, $tam) }
    }
    $img = New-Object byte[] $melhor[1]
    [Array]::Copy($b, [int]$melhor[0], $img, 0, [int]$melhor[1])
    , $img
}

# Com "powershell -File", "-Definir a=1,b=2" chega como um só texto: parte-se aqui.
$Definir = @($Definir | ForEach-Object { $_ -split ',' } | Where-Object { $_ })

# Candidata 1.3.0 (Coordenador, 18/12): sem -Teste só se aceita a definição «LaLaSrc=<pasta>» (o pacote do LaLa
# numa pasta de build); qualquer outra continua a exigir -Teste.
$soLaLaSrc = ($Definir.Count -eq 1) -and ($Definir[0] -like 'LaLaSrc=*')
if (-not $Teste -and ($SemCompilarExe -or ($Definir.Count -and -not $soLaLaSrc) -or $Sufixo)) {
    Falha '-SemCompilarExe, -Definir (fora de um só LaLaSrc=) e -Sufixo só valem com -Teste.'
}
# O sufixo vai sempre separado por "_": -Sufixo abc dá ..._teste_abc_setup e Simbolos\<versão>_abc.
if ($Sufixo -and -not $Sufixo.StartsWith('_')) { $Sufixo = "_$Sufixo" }

# ---------------------------------------------------------------- 1. Versão
Passo '1/6 Versão'
$pubspec = Join-Path $raiz 'pubspec.yaml'
$dialogs = Join-Path $raiz 'lib\ui\dialogs.dart'
$m = [regex]::Match((LerTexto $pubspec), '(?m)^version:\s*([0-9]+\.[0-9]+\.[0-9]+)(?:\+([0-9]+))?')
if (-not $m.Success) { Falha "Não encontrei a linha 'version:' em $pubspec" }
$vPubspec = $m.Groups[1].Value
$buildPubspec = if ($m.Groups[2].Success) { $m.Groups[2].Value } else { '0' }   # vai na VersionInfo do setup
$m = [regex]::Match((LerTexto $dialogs), "const\s+kIdeVersion\s*=\s*'([^']+)'")
if (-not $m.Success) { Falha "Não encontrei 'const kIdeVersion' em $dialogs" }
$vIde = $m.Groups[1].Value
$textoIss = LerTexto $iss
$vIss = Definicao $textoIss 'AppVersion'
if (-not $vIss) { Falha "Não encontrei '#define AppVersion' em $iss" }
Write-Host "  pubspec.yaml (version) ............ $vPubspec"
Write-Host "  lib\ui\dialogs.dart (kIdeVersion) . $vIde"
Write-Host "  installer\DartRAD.iss (AppVersion)  $vIss"
$versao = $vPubspec   # o pubspec manda: é dele que o Flutter tira a versão gravada no exe
if (($vIde -ne $versao) -or ($vIss -ne $versao)) {
    $onde = @()
    if ($vIde -ne $versao) { $onde += "lib\ui\dialogs.dart tem kIdeVersion = '$vIde'" }
    if ($vIss -ne $versao) { $onde += "installer\DartRAD.iss tem AppVersion `"$vIss`"" }
    $texto = "As versões não coincidem. O pubspec.yaml diz $versao, mas " + ($onde -join ' e ') + '. Acerta os três sítios e corre de novo.'
    if (-not $Teste) { Falha $texto }
    Write-Host "  AVISO (-Teste): $texto" -ForegroundColor Yellow
    $versao = $vIss   # o nome do ficheiro segue o que o setup vai mostrar
}
# A página de apoios (último ecrã do setup) vem de um só sítio: kSupportUrl.
$apoios = Join-Path $raiz 'lib\ide\supporters.dart'
if (-not (Test-Path $apoios)) { Falha "Não encontrei $apoios (onde está kSupportUrl)." }
$m = [regex]::Match((LerTexto $apoios), "const\s+kSupportUrl\s*=\s*'(https://[^'\s]+)'")
if (-not $m.Success) { Falha "Não encontrei 'const kSupportUrl = ''https://...''' em $apoios" }
$urlApoios = $m.Groups[1].Value
$urlApoiosTexto = $urlApoios -replace '^https://', '' -replace '/$', ''
Write-Host "  lib\ide\supporters.dart (kSupportUrl) $urlApoios"

# ---------------------------------------------------------------- 2. O que é preciso
Passo '2/6 O que o setup precisa'
$flutterBat = Join-Path $Flutter 'flutter.bat'
if (-not (Test-Path $flutterBat)) { Falha "Não encontrei o Flutter em $flutterBat (opção -Flutter)." }
if (-not (Test-Path $Iscc)) { Falha "Não encontrei o Inno Setup 6 em $Iscc (opção -Iscc)." }
$bom = [IO.File]::ReadAllBytes($iss)[0..2]
if (($bom[0] -ne 0xEF) -or ($bom[1] -ne 0xBB) -or ($bom[2] -ne 0xBF)) {
    Falha "$iss não começa pelo BOM UTF-8: o ISCC leria os acentos errados. Grava-o como UTF-8 com BOM."
}
$lalaSrc = Definicao $textoIss 'LaLaSrc'
$acervo = Definicao $textoIss 'Acervo'
# No .iss o Acervo vem do perfil (GetEnv), sem texto fixo para ler: o mesmo caminho por omissao.
if (-not $acervo) { $acervo = Join-Path $env:USERPROFILE '.openjarvis\acervo\flutter-dart' }
foreach ($d in $Definir) {
    if ($d -like 'LaLaSrc=*') { $lalaSrc = $d.Substring(8) }
    if ($d -like 'Acervo=*') { $acervo = $d.Substring(7) }
}
if ($soLaLaSrc) {
    # A pasta dada por -Definir: absoluta, local (nada de \\servidor nem de caminhos relativos) e existente.
    if (-not [IO.Path]::IsPathRooted($lalaSrc) -or $lalaSrc.StartsWith('\\') -or $lalaSrc -notmatch '^[A-Za-z]:\\') {
        Falha "LaLaSrc tem de ser um caminho absoluto e local (X:\...): $lalaSrc"
    }
}
if (-not (Test-Path (Join-Path $lalaSrc '*'))) { Falha "A pasta do LaLa ($lalaSrc) não existe ou está vazia. É o #define LaLaSrc do .iss." }
$instalarLaLa = Join-Path $lalaSrc 'Instalar.ps1'
$shaInstalar = if (Test-Path $instalarLaLa) { (Get-FileHash $instalarLaLa -Algorithm SHA256).Hash.ToLower() } else { '(sem Instalar.ps1)' }
Write-Host "  LaLaSrc usado ..................... $lalaSrc"
Write-Host "  Instalar.ps1 do LaLa (SHA-256) .... $shaInstalar"
if (-not (Test-Path (Join-Path $acervo '*'))) { Falha "O acervo Flutter e Dart ($acervo) não existe ou está vazio. É o #define Acervo do .iss." }
$ico = Join-Path $raiz 'windows\runner\resources\app_icon.ico'
if (-not (Test-Path $ico)) { Falha "Falta o ícone: $ico" }
Write-Host "  Flutter, Inno Setup, LaLa, acervo, ícone e BOM do .iss: está tudo."

# ---------------------------------------------------------------- 3. O exe do IDE
if ($Loja -and $SemCompilarExe) { Falha '-Loja precisa de compilar o exe: sem -SemCompilarExe.' }
if ($Portatil -and ($Loja -or $SemCompilarExe)) { Falha '-Portatil não se junta a -Loja nem a -SemCompilarExe.' }
$release = Join-Path $raiz 'build\windows\x64\runner\Release'
$exe = Join-Path $release 'dartrad_studio.exe'
$env:Path = "$Flutter;$env:Path"
Push-Location $raiz
try {
    if ($SemCompilarExe) {
        Passo '3/6 Exe do IDE: aproveitado (-SemCompilarExe)'
    } else {
        Passo '3/6 Exe do IDE (flutter build windows --release)'
        if (-not $SemClean) {
            $codigo = Correr $flutterBat @('clean') 15
            if ($codigo -ne 0) { Falha "O 'flutter clean' falhou (código $codigo). Há algum dartrad_studio.exe aberto a partir de build\?" }
        }
        $argsPub = @('pub', 'get')
        if ($Portatil) { $argsPub += '--offline' }
        $codigo = Correr $flutterBat $argsPub 20
        if ($codigo -ne 0) { Falha "O 'flutter pub get' falhou (código $codigo)." }
        # Ofuscado: os nomes das classes e funções do IDE deixam de ir legíveis no app.so. Os símbolos
        # ficam fora do setup (o .iss empacota a pasta Release inteira) e nunca se publicam.
        $simbolos = Join-Path $PSScriptRoot "Simbolos\$versao$Sufixo"
        $argsBuild = @('build', 'windows', '--release', '--obfuscate', "--split-debug-info=$simbolos")
        # -Loja: sem a procura de atualizações própria (lib/core/loja.dart); a build normal fica igual.
        if ($Loja) { $argsBuild += '--dart-define=DARTRAD_LOJA=true' }
        if ($Portatil) { $argsBuild += @('--no-pub', '--dart-define=DARTRAD_PORTATIL=true') }
        $codigo = Correr $flutterBat $argsBuild 60
        if ($codigo -ne 0) { Falha "O 'flutter build windows --release --obfuscate' falhou (código $codigo)." }
        Write-Host "  símbolos (não publicar): $simbolos"
    }
} finally { Pop-Location }
if (-not (Test-Path $exe)) { Falha "A compilação não deixou o exe em $exe" }
$depuracao = @(Get-ChildItem $release -Recurse -File -Include *.symbols, *.pdb, *.map, *.ilk, *.exp, *.lib, *.dSYM)
if ($depuracao.Count) { Falha "Há ficheiros de depuração na pasta que vai no setup: $($depuracao[0].FullName)" }
$vExe = (Get-Item $exe).VersionInfo.ProductVersion
Write-Host "  $exe"
Write-Host "  versão gravada no exe: $vExe"
if (($vExe -notlike "$versao*") -and -not $Teste) {
    Falha "O exe diz que é a versão $vExe, mas o setup é o $versao. O pubspec mudou depois da compilação?"
}

# O CRT do Visual C++ ao lado do exe (achado HIGH da Segurança, 08/12): sem ele o IDE não arranca numa
# máquina sem o redistribuível, e um duplo clique num .radproj carregaria estas DLL da pasta do projeto.
# Copiadas sem modificar do VS 2026 estável desta máquina (VC\redist, distribuível pela página
# learn.microsoft.com/en-us/visualstudio/releases/2026/redistribution, lida a 08/12/2026), e conferidas
# pelo SHA-256, pela versão e pela assinatura da Microsoft. Constam do THIRD-PARTY.txt.
$crtOrigem = 'C:\Program Files\Microsoft Visual Studio\18\Community\VC\Redist\MSVC\14.51.36231\x64\Microsoft.VC145.CRT'
$crt = [ordered]@{
    'msvcp140.dll'       = '7C26614E1D733892C2DEAC7E245CE115504B1D80592DD0A01B08E3E5A55F89CA'
    'vcruntime140.dll'   = 'D1F4225DF2CD877DBF130D5668A021DCE3F94118455FF5EC952061C30AFC9CE7'
    'vcruntime140_1.dll' = 'A7146C08F89FE5B04541AB507CDB59FF7B44534D4BA3C668A426C6450A03434E'
}
foreach ($dll in $crt.Keys) {
    $de = Join-Path $crtOrigem $dll
    if (-not (Test-Path -LiteralPath $de)) { Falha "Falta o $dll do CRT em $crtOrigem (Visual Studio 2026 com C++)." }
    $assin = Get-AuthenticodeSignature -LiteralPath $de
    if ($assin.Status -ne 'Valid' -or $assin.SignerCertificate.Subject -notlike '*O=Microsoft Corporation*') {
        Falha "O $dll de $crtOrigem não tem a assinatura válida da Microsoft ($($assin.Status))."
    }
    if ((Get-FileHash -LiteralPath $de).Hash -ne $crt[$dll]) {
        Falha "O $dll de $crtOrigem não é o registado no THIRD-PARTY.txt (14.51.36247.0): atualiza os dois juntos."
    }
    Copy-Item -LiteralPath $de -Destination $release -Force
    Write-Host "  CRT: $dll $((Get-Item -LiteralPath $de).VersionInfo.FileVersion) (assinatura da Microsoft válida)"
}

# A marca da build da Store fica ao lado da pasta Release (não vai no setup nem no MSIX). Uma build
# normal apaga a que houver; a -Loja escreve-a com o SHA-256 do exe e para aqui: sem setup Inno, o MSIX
# faz-se com o compilar_msix.ps1, que exige a marca.
$marcaLoja = Join-Path (Split-Path -Parent $release) 'dartrad_loja.json'
if (Test-Path -LiteralPath $marcaLoja) { Remove-Item -LiteralPath $marcaLoja -Force }
if ($Loja) {
    $hExe = (Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash.ToLower()
    [IO.File]::WriteAllText($marcaLoja, "{ `"loja`": true, `"sha256_exe`": `"$hExe`" }", (New-Object Text.UTF8Encoding $false))
    Write-Host ''
    Write-Host "FEITO: build da Store (DARTRAD_LOJA) em $release, sem setup Inno; marca $marcaLoja" -ForegroundColor Green
    Stop-CorridaTemp
    exit 0
}

# A marca da build portátil, igual à da Store: o compilar_portatil.ps1 exige-a.
$marcaPortatil = Join-Path (Split-Path -Parent $release) 'dartrad_portatil.json'
if (Test-Path -LiteralPath $marcaPortatil) { Remove-Item -LiteralPath $marcaPortatil -Force }
if ($Portatil) {
    $hExe = (Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash.ToLower()
    [IO.File]::WriteAllText($marcaPortatil, "{ `"portatil`": true, `"sha256_exe`": `"$hExe`" }", (New-Object Text.UTF8Encoding $false))
    Write-Host ''
    Write-Host "FEITO: build portátil (DARTRAD_PORTATIL) em $release, sem setup Inno; marca $marcaPortatil" -ForegroundColor Green
    Stop-CorridaTemp
    exit 0
}

# ---------------------------------------------------------------- 4. Bibliotecas do LaLa
$bib = Join-Path $PSScriptRoot 'biblioteca'
if ($SemBiblioteca) {
    Passo '4/6 Bibliotecas do LaLa: aproveitadas (-SemBiblioteca)'
} else {
    Passo '4/6 Bibliotecas do LaLa (preparar_biblioteca.ps1)'
    $codigo = Correr (Join-Path $PSScriptRoot 'preparar_biblioteca.ps1') @() 120
    if ($codigo -ne 0) { Falha "O preparar_biblioteca.ps1 falhou (código $codigo): a mensagem dele está acima." }
}
foreach ($f in 'pacote\acervo\dartrad\BIBLIOTECA.json', 'pacote\acervo\flutter-dart\BIBLIOTECA.json',
    'pacote\rag\dartrad-studio.sqlite', 'pacote\rag\flutter-e-dart.sqlite') {
    if (-not (Test-Path (Join-Path $bib $f))) { Falha "Falta installer\biblioteca\$f (faz-se com o preparar_biblioteca.ps1)." }
}
# m3-lancamento-21: os índices que vão no setup têm um vetor em cada trecho. Corre SEMPRE, também com
# -SemBiblioteca (um pacote antigo ou incompleto que ficou no disco não entra no setup).
Write-Host '  índices do pacote: um vetor em cada trecho'
$python = Get-Command python.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $python) { Falha 'Não encontrei o python.exe: é preciso para conferir os índices das bibliotecas.' }
$codigo = Correr $python.Source @('-I', (Join-Path $PSScriptRoot 'conferir_indice.py'),
    (Join-Path $bib 'pacote\rag\dartrad-studio.sqlite'), (Join-Path $bib 'pacote\rag\flutter-e-dart.sqlite')) 10
if ($codigo -ne 0) { Falha "Um índice das bibliotecas está incompleto ou não se lê (código $codigo): corre de novo sem -SemBiblioteca, com o Ollama a funcionar." }
# O portão do texto escondido corre SEMPRE aqui, antes do ISCC, também com -SemBiblioteca (um pacote
# que ficou no disco e foi recusado não entra no setup; Segurança, 11/12).
Write-Host '  portão do texto escondido sobre installer\biblioteca\pacote\acervo'
$codigo = Correr (Join-Path $PSScriptRoot 'portao_texto_invisivel.ps1') @(
    '-Pasta', (Join-Path $bib 'pacote\acervo'), '-Relatorio', (Join-Path $bib 'texto_invisivel.json')) 30
if ($codigo -ne 0) { Falha "O portão do texto escondido fechou (código $codigo): ver installer\biblioteca\texto_invisivel.json." }

# ---------------------------------------------------------------- 5. ISCC
Passo '5/6 Inno Setup (ISCC)'
$nome = "DartRAD_IDE_${versao}_setup"
if ($Teste) { $nome = "DartRAD_IDE_${versao}_teste${Sufixo}_setup" }
# Com -Registos o ISCC fala tudo para o iscc.log: o /Qp não muda o setup (o build de verificação de
# 18/12 deu o mesmo SHA-256 com e sem /Q sobre a mesma entrada).
$argumentos = @()
if (-not $Registos) { $argumentos += '/Qp' }
$argumentos += @("/DSupportUrl=$urlApoios", "/DSupportUrlText=$urlApoiosTexto", "/DAppBuild=$buildPubspec")
foreach ($d in $Definir) { $argumentos += "/D$d" }
$argumentos += $iss
if ($Registos) {
    # m3-lancamento-14: a lista completa da entrada, ANTES de o ISCC comprimir.
    . (Join-Path $PSScriptRoot 'registo_build.ps1')
    try {
        $n = Save-ListaEntrada -Pasta $release -Csv (Join-Path $Registos 'lista-release.csv')
        Write-Host "  lista da Release: $n ficheiros em $(Join-Path $Registos 'lista-release.csv')"
        $n = Save-ListaEntrada -Pasta $lalaSrc -Csv (Join-Path $Registos 'lista-lala.csv')
        Write-Host "  lista do LaLa: $n ficheiros em $(Join-Path $Registos 'lista-lala.csv')"
    } catch { Falha "A lista da entrada falhou: $($_.Exception.Message)" }
}
# Sempre numa pasta nova do TEMP e depois copiado com o SHA-256 conferido (iscc_pelo_temp.ps1): em
# installer\Output o ISCC falhava com "EndUpdateResource failed (110)" por causa do antivírus.
. (Join-Path $PSScriptRoot 'iscc_pelo_temp.ps1')
try {
    $feito = if ($Registos) {
        Invoke-IsccPeloTemp -Iscc $Iscc -Argumentos $argumentos -Nome $nome -Destino (Join-Path $PSScriptRoot 'Output') -Registo (Join-Path $Registos 'iscc.log')
    } else {
        Invoke-IsccPeloTemp -Iscc $Iscc -Argumentos $argumentos -Nome $nome -Destino (Join-Path $PSScriptRoot 'Output')
    }
} catch { Falha $_.Exception.Message }
$setup = $feito.Setup
# O hash prova só que a cópia é igual ao que o ISCC deixou no TEMP, não a origem do setup: essa prova-se
# com o installer\verificar_candidata.ps1.
Write-Host "  compilado numa pasta do TEMP e copiado para $setup (hash conferido na cópia: $($feito.Sha256))"

# ---------------------------------------------------------------- 6. Conferir
Passo '6/6 Conferir o resultado'
$imagem = MaiorImagemDoIco $ico
if ((ProcurarBytes $exe $imagem) -lt 0) {
    Falha "O exe do IDE não leva o ícone de windows\runner\resources\app_icon.ico (ficou o de uma compilação antiga?). Corre sem -SemClean."
}
Write-Host '  ícone do exe do IDE: é o app_icon.ico atual'
if ((ProcurarBytes $setup $imagem) -lt 0) { Falha 'O setup não leva o ícone de windows\runner\resources\app_icon.ico.' }
Write-Host '  ícone do setup: é o app_icon.ico atual'
$mb = [math]::Round((Get-Item $setup).Length / 1MB, 1)
if ($mb -gt $TamanhoMaximoMB) {
    Falha "O setup tem $mb MB: deixou de ser 'leve' (limite $TamanhoMaximoMB MB). Alguma ferramenta entrou na secção [Files]?"
}
$hash = (Get-FileHash $setup -Algorithm SHA256).Hash.ToLower()
$minutos = [math]::Round(((Get-Date) - $inicio).TotalMinutes, 1)
Write-Host ''
Write-Host "FEITO em $minutos min" -ForegroundColor Green
Write-Host "  $setup"
Write-Host "  $mb MB ($((Get-Item $setup).Length) bytes)"
Write-Host "  SHA-256 $hash"
if ($Teste) { Write-Host '  Setup de TESTE: não é para publicar.' -ForegroundColor Yellow }
Stop-CorridaTemp
