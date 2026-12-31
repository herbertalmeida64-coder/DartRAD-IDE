# Compila o setup a partir de uma pasta neutra (m3-lancamento-6): uma cópia limpa do commit atual
# (git archive, só os ficheiros do git) numa pasta fora das pastas de desenvolvimento, para que nenhum
# caminho «C:\Projetos\…» nem «worktrees\…» fique no app.so ou nas DLL do setup.
#
#   powershell -ExecutionPolicy Bypass -File installer\compilar_pasta_neutra.ps1 [-Teste] [...]
#
# Passos:
#   1. Confere a pasta neutra (-Destino, por omissão C:\build\dartrad): não pode estar dentro da pasta
#      do repositório nem do perfil do utilizador, nem ter «projetos» ou «worktrees» no caminho. Se já
#      existir, só a apaga se tiver a marca .dartrad-pasta-neutra (feita por este guião).
#   2. git archive HEAD para a pasta neutra (o trabalho por gravar no commit não entra).
#   3. Corre lá o installer\compilar_setup.ps1 com as mesmas opções.
#   4. Procura nos binários da pasta Release (app.so, exe, DLL) caminhos de desenvolvimento: «Projetos»,
#      «worktrees», a pasta do repositório; falha se encontrar. Os do Pub Cache e do perfil só avisam.
#   5. Copia o setup e os símbolos para installer\Output e installer\Simbolos deste repositório.
#
# -SoProcurar faz só o passo 4 sobre uma pasta neutra já compilada. -Limpar apaga-a no fim.
# -SoProcurar -Pasta <pasta> faz o passo 4 sobre qualquer candidata (a pasta Release de outro build ou
# uma instalação, como C:\VBC SoftSuite\DartRAD Studio); com -Pasta não há -Limpar.
# As chaves procuradas (graves e avisos) estão em installer\procura_caminhos.json (-Chaves para outra).
# Nada é publicado nem assinado.
param(
    [string]$Destino = 'C:\build\dartrad',
    [switch]$Teste,
    [switch]$SemClean,
    [switch]$SemBiblioteca,
    # A build da Microsoft Store (compilar_setup.ps1 -Loja): só o exe, para o compilar_msix.ps1.
    [switch]$Loja,
    # A build portátil (compilar_setup.ps1 -Portatil): só o exe, para o compilar_portatil.ps1.
    [switch]$Portatil,
    [string[]]$Definir = @(),
    [ValidatePattern('^[A-Za-z0-9._-]*$')] [string]$Sufixo = '',
    [string]$Flutter = (Join-Path $env:USERPROFILE 'flutter\bin'),
    [string]$Iscc = (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe'),
    [switch]$Limpar,
    [switch]$SoProcurar,
    [string]$Pasta = '',
    [string]$Chaves = (Join-Path $PSScriptRoot 'procura_caminhos.json'),
    # m3-lancamento-14: pasta do registo do build. Sem -Teste (um build que pode ser publicado) é, por
    # omissão, saidas-portao\builds\<versão>+<build>\<data>-setup|loja da pasta principal do projeto, também
    # quando se compila numa worktree (m3-lancamento-21).
    [string]$Registos = ''
)
$ErrorActionPreference = 'Stop'
$raiz = Split-Path -Parent $PSScriptRoot
$marca = '.dartrad-pasta-neutra'
. (Join-Path $PSScriptRoot 'processo_limitado.ps1')
. (Join-Path $PSScriptRoot 'registo_build.ps1')
$null = Start-CorridaTemp

function Passo([string]$texto) { Write-Host ''; Write-Host "== $texto" -ForegroundColor Cyan }
function Falha([string]$texto) { Write-Host ''; Write-Host "ERRO: $texto" -ForegroundColor Red; Stop-CorridaTemp; exit 1 }
# PROTOCOLO 5.1: cada processo com limite de tempo, PID guardado, sem stdin, com o TEMP/TMP da corrida e
# sem esperar pelos descendentes (installer\processo_limitado.ps1). Com -Registo, a saída inteira fica lá.
function Correr([string]$exe, [string[]]$argumentos, [int]$minutos, [string]$Registo = '') {
    try {
        if ($Registo) { Invoke-Limitado -Exe $exe -Argumentos $argumentos -Minutos $minutos -Registo $Registo }
        else { Invoke-Limitado -Exe $exe -Argumentos $argumentos -Minutos $minutos }
    } catch { Falha $_.Exception.Message }
}

# m3-lancamento-14: o registo de um build que pode ser publicado (listas da entrada, registos inteiros, HEAD
# e SHA-256) fica em saidas-portao\builds\, fora da regra «3»: a limpeza só apaga as pastas de build
# (C:\build\...), nunca esta pasta, até sair a versão seguinte.
if (-not $Registos -and -not $Teste -and -not $SoProcurar) {
    $pub = [IO.File]::ReadAllText((Join-Path $raiz 'pubspec.yaml'))
    $mv = [regex]::Match($pub, '(?m)^version:\s*([0-9]+\.[0-9]+\.[0-9]+)(?:\+([0-9]+))?')
    if (-not $mv.Success) { Falha "Não encontrei a linha 'version:' em pubspec.yaml." }
    $vb = $mv.Groups[1].Value + '+' + $(if ($mv.Groups[2].Success) { $mv.Groups[2].Value } else { '0' })
    $tipo = if ($Loja) { 'loja' } elseif ($Portatil) { 'portatil' } else { 'setup' }
    try { $Registos = Get-PastaRegistos -Raiz $raiz -Nome "$vb\$(Get-Date -Format 'yyyyMMdd-HHmmss')-$tipo" }
    catch { Falha "Sem sítio para o registo do build: $($_.Exception.Message)" }
}
if ($Registos) {
    if (-not [IO.Path]::IsPathRooted($Registos) -or $Registos.StartsWith('\\') -or $Registos -notmatch '^[A-Za-z]:\\') {
        Falha "-Registos tem de ser um caminho absoluto e local (X:\...): $Registos"
    }
    if ((Test-Path -LiteralPath $Registos) -and @(Get-ChildItem -LiteralPath $Registos -Force).Count) {
        Falha "A pasta do registo $Registos já tem ficheiros: não se escreve por cima do registo de outro build."
    }
    New-Item -ItemType Directory -Force -Path $Registos | Out-Null
    Write-Host "  registo do build em $Registos"
}

# Uma pasta neutra: absoluta, num disco local, fora do repositório e do perfil, sem nomes de desenvolvimento.
function Test-PastaNeutra([string]$pasta, [string]$repo, [string]$perfil) {
    if (-not [IO.Path]::IsPathRooted($pasta) -or $pasta.StartsWith('\\')) { return 'tem de ser um caminho absoluto num disco local' }
    $n = [IO.Path]::GetFullPath($pasta).TrimEnd('\').ToLowerInvariant()
    foreach ($proibido in @('projetos', 'worktrees')) {
        if ($n.Contains($proibido)) { return "tem «$proibido» no caminho" }
    }
    foreach ($fora in @($repo, $perfil)) {
        if (-not $fora) { continue }
        $f = [IO.Path]::GetFullPath($fora).TrimEnd('\').ToLowerInvariant()
        if ($n -eq $f -or $n.StartsWith("$f\") -or $f.StartsWith("$n\")) { return "fica dentro de (ou contém) $fora" }
    }
    $null
}

# Os textos de [agulhas] que aparecem nos binários de [pastaRelease] (em ASCII ou UTF-16).
function Find-CaminhosDev([string]$pastaRelease, [string[]]$agulhas) {
    $achados = @()
    $latin = [Text.Encoding]::GetEncoding(28591)
    foreach ($f in Get-ChildItem -LiteralPath $pastaRelease -Recurse -File -Include *.so, *.dll, *.exe) {
        $b = [IO.File]::ReadAllBytes($f.FullName)
        $a = $latin.GetString($b).ToLowerInvariant()
        $u = [Text.Encoding]::Unicode.GetString($b).ToLowerInvariant()
        # O UTF-16 pode começar num byte ímpar: lê-se também a partir do byte 1.
        $u1 = if ($b.Length -gt 1) { [Text.Encoding]::Unicode.GetString($b, 1, $b.Length - 1).ToLowerInvariant() } else { '' }
        foreach ($g in $agulhas) {
            $x = $g.ToLowerInvariant()
            if ($a.Contains($x) -or $u.Contains($x) -or $u1.Contains($x)) { $achados += "$($f.Name): $g" }
        }
    }
    , $achados
}

# A lista de chaves: {repo}, {perfil} e {conta} trocados pelos deste PC; os que têm \ entram também com /.
function Read-Chaves([string]$ficheiro, [string]$nivel) {
    if (-not (Test-Path -LiteralPath $ficheiro)) { Falha "Não há a lista de chaves $ficheiro." }
    try { $j = [IO.File]::ReadAllText($ficheiro) | ConvertFrom-Json } catch { Falha "A lista de chaves $ficheiro não é JSON válido." }
    $lista = @($j.$nivel | Where-Object { $_ -is [string] -and $_.Trim() })
    if ($nivel -eq 'graves' -and $lista.Count -eq 0) { Falha "A lista de chaves $ficheiro não tem 'graves'." }
    $out = @()
    foreach ($c in $lista) {
        $t = $c.Replace('{repo}', $raiz).Replace('{perfil}', $env:USERPROFILE).Replace('{conta}', $env:USERNAME)
        $out += $t
        if ($c.Contains('{') -and $t.Contains('\')) { $out += $t.Replace('\', '/') }
    }
    , @($out | Select-Object -Unique)
}

if ($Pasta) {
    if (-not $SoProcurar) { Falha '-Pasta só com -SoProcurar.' }
    if ($Limpar) { Falha '-Pasta não aceita -Limpar: a pasta não foi feita por este guião.' }
    if (-not [IO.Path]::IsPathRooted($Pasta) -or -not (Test-Path -LiteralPath $Pasta -PathType Container)) {
        Falha "-Pasta tem de ser uma pasta que existe, com caminho absoluto: $Pasta"
    }
    $release = $Pasta
} else {
    $problema = Test-PastaNeutra $Destino $raiz $env:USERPROFILE
    if ($problema) { Falha "A pasta neutra $Destino não serve: $problema." }
    $release = Join-Path $Destino 'build\windows\x64\runner\Release'
}
$agulhas = Read-Chaves $Chaves 'graves'
$avisos = Read-Chaves $Chaves 'avisos'

if (-not $SoProcurar) {
    # ------------------------------------------------------------ 1. Pasta neutra
    Passo "1/5 Pasta neutra: $Destino"
    if (Test-Path -LiteralPath $Destino) {
        if (-not (Test-Path -LiteralPath (Join-Path $Destino $marca))) {
            Falha "$Destino já existe e não foi feita por este guião (falta $marca): não a apago."
        }
        & cmd.exe /d /c rd /s /q "`"$Destino`""
        if (Test-Path -LiteralPath $Destino) { Falha "Não consegui apagar $Destino (algum programa aberto lá?)." }
    }
    New-Item -ItemType Directory -Force -Path $Destino | Out-Null
    # Só esta conta, o SYSTEM e os Administradores escrevem lá (por omissão, em C:\ qualquer conta podia).
    & icacls.exe $Destino /inheritance:r /grant:r "${env:USERDOMAIN}\${env:USERNAME}:(OI)(CI)F" '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-544:(OI)(CI)F' | Out-Null
    if ($LASTEXITCODE -ne 0) { Falha "O icacls não conseguiu fechar $Destino a outras contas (código $LASTEXITCODE)." }
    Set-Content -LiteralPath (Join-Path $Destino $marca) -Value 'Pasta neutra do compilar_pasta_neutra.ps1: pode apagar-se.' -Encoding ascii

    # ------------------------------------------------------------ 2. Cópia limpa do commit
    Passo '2/5 Cópia limpa do commit (git archive HEAD)'
    $commit = (& git -C $raiz rev-parse HEAD).Trim()
    if ($LASTEXITCODE -ne 0) { Falha 'O git rev-parse falhou: isto não é um repositório git?' }
    $tar = Join-Path $Destino 'fonte.tar'
    $codigo = Correr (Get-Command git.exe).Source @('-C', $raiz, 'archive', '--format=tar', '-o', $tar, 'HEAD') 15
    if ($codigo -ne 0) { Falha "O git archive falhou (código $codigo)." }
    $codigo = Correr (Join-Path $env:SystemRoot 'System32\tar.exe') @('-xf', $tar, '-C', $Destino) 15
    if ($codigo -ne 0) { Falha "O tar falhou a extrair $tar (código $codigo)." }
    Remove-Item -LiteralPath $tar -Force
    if ($SemBiblioteca) {
        $bib = Join-Path $PSScriptRoot 'biblioteca'
        if (-not (Test-Path -LiteralPath $bib)) { Falha '-SemBiblioteca sem installer\biblioteca neste repositório.' }
        $codigo = Correr (Join-Path $env:SystemRoot 'System32\robocopy.exe') @($bib, (Join-Path $Destino 'installer\biblioteca'), '/E', '/NFL', '/NDL', '/NJH', '/NJS', '/NP') 30
        if ($codigo -ge 8) { Falha "O robocopy da biblioteca falhou (código $codigo)." }
    }
    Write-Host "  commit $commit em $Destino"

    # ------------------------------------------------------------ 3. Compilar lá
    Passo '3/5 compilar_setup.ps1 na pasta neutra'
    $argsSetup = @('-Flutter', $Flutter, '-Iscc', $Iscc)
    if ($Teste) { $argsSetup += '-Teste' }
    if ($SemClean) { $argsSetup += '-SemClean' }
    if ($SemBiblioteca) { $argsSetup += '-SemBiblioteca' }
    if ($Loja) { $argsSetup += '-Loja' }
    if ($Portatil) { $argsSetup += '-Portatil' }
    if ($Sufixo) { $argsSetup += @('-Sufixo', $Sufixo) }
    if ($Definir.Count) { $argsSetup += @('-Definir', ($Definir -join ',')) }
    if ($Registos) {
        $argsSetup += @('-Registos', $Registos)
        $codigo = Correr (Join-Path $Destino 'installer\compilar_setup.ps1') $argsSetup 240 -Registo (Join-Path $Registos 'compilar_setup.log')
    } else {
        $codigo = Correr (Join-Path $Destino 'installer\compilar_setup.ps1') $argsSetup 240
    }
    if ($codigo -ne 0) { Falha "O compilar_setup.ps1 falhou na pasta neutra (código $codigo)." }
}

# ---------------------------------------------------------------- 4. Procurar caminhos de desenvolvimento
Passo '4/5 Caminhos de desenvolvimento nos binários'
if (-not (Test-Path -LiteralPath $release)) { Falha "Não há ${release}: compila primeiro." }
$achados = Find-CaminhosDev $release $agulhas
if ($achados.Count) { Falha ("Caminhos de desenvolvimento no build:`n  " + ($achados -join "`n  ")) }
Write-Host "  nenhuma das $($agulhas.Count) chaves graves de $(Split-Path -Leaf $Chaves) no app.so, nos exe e nas DLL de $release"
foreach ($w in (Find-CaminhosDev $release $avisos)) { Write-Host "  AVISO: $w" -ForegroundColor Yellow }

if (-not $SoProcurar) {
    # ------------------------------------------------------------ 5. Trazer o setup
    Passo '5/5 Setup e símbolos para este repositório'
    $saida = Join-Path $PSScriptRoot 'Output'
    New-Item -ItemType Directory -Force -Path $saida | Out-Null
    # Com -Loja não há setup Inno (nem installer\Output): só o exe, para o compilar_msix.ps1.
    $outNeutra = Join-Path $Destino 'installer\Output'
    $setups = if (Test-Path -LiteralPath $outNeutra) { @(Get-ChildItem -LiteralPath $outNeutra -Filter '*_setup.exe') } else { @() }
    if (-not $Loja -and -not $Portatil -and $setups.Count -eq 0) { Falha "O compilar_setup.ps1 não deixou nenhum *_setup.exe em $outNeutra." }
    foreach ($s in $setups) {
        $alvo = Join-Path $saida $s.Name
        Copy-Item -LiteralPath $s.FullName -Destination $alvo -Force
        $h = (Get-FileHash -LiteralPath $alvo).Hash
        if ($h -ne (Get-FileHash -LiteralPath $s.FullName).Hash) { Falha "A cópia de $($s.Name) não confere." }
        $h = $h.ToLower()
        Write-Host "  $alvo  SHA-256 $h"
        if ($Registos) {
            # m3-lancamento-14: o HEAD, o setup que saiu e o seu SHA-256; depois confere-se o registo todo.
            $linhas = @("commit=$commit", "setup=$($s.Name)", "setup_bytes=$((Get-Item -LiteralPath $alvo).Length)", "setup_sha256=$h")
            [IO.File]::AppendAllLines((Join-Path $Registos 'registo.txt'), [string[]]$linhas, (New-Object Text.UTF8Encoding $false))
            try { Test-RegistoBuild -Pasta $Registos -Setup $alvo } catch { Falha "Registo do build incompleto: $($_.Exception.Message)" }
            Write-Host "  registo do build conferido em $Registos (listas, compilar_setup.log, iscc.log, registo.txt)"
        }
    }
    if ($Loja -and $Registos) {
        # A loja não tem ISCC: a lista da Release que vai para o MSIX, o HEAD e o SHA-256 do exe. O
        # compilar_msix.ps1 -Registos junta-lhe o SHA-256 do MSIX.
        try {
            $n = Save-ListaEntrada -Pasta $release -Csv (Join-Path $Registos 'lista-loja.csv')
        } catch { Falha "A lista da loja falhou: $($_.Exception.Message)" }
        $hExe = (Get-FileHash -LiteralPath (Join-Path $release 'dartrad_studio.exe')).Hash.ToLower()
        [IO.File]::AppendAllLines((Join-Path $Registos 'registo.txt'), [string[]]@("commit=$commit", "loja_exe_sha256=$hExe"), (New-Object Text.UTF8Encoding $false))
        Write-Host "  lista da loja: $n ficheiros; registo em $Registos (dá -Registos $Registos ao compilar_msix.ps1)"
    }
    if ($Portatil -and $Registos) {
        # Como na loja: a lista da Release, o HEAD e o SHA-256 do exe; o compilar_portatil.ps1 junta o do .exe único.
        try {
            $n = Save-ListaEntrada -Pasta $release -Csv (Join-Path $Registos 'lista-portatil.csv')
        } catch { Falha "A lista da portátil falhou: $($_.Exception.Message)" }
        $hExe = (Get-FileHash -LiteralPath (Join-Path $release 'dartrad_studio.exe')).Hash.ToLower()
        [IO.File]::AppendAllLines((Join-Path $Registos 'registo.txt'), [string[]]@("commit=$commit", "portatil_ide_sha256=$hExe"), (New-Object Text.UTF8Encoding $false))
        Write-Host "  lista da portátil: $n ficheiros; registo em $Registos (dá -Registos $Registos ao compilar_portatil.ps1)"
    }
    $sim = Join-Path $Destino 'installer\Simbolos'
    if (Test-Path -LiteralPath $sim) {
        $codigo = Correr (Join-Path $env:SystemRoot 'System32\robocopy.exe') @($sim, (Join-Path $PSScriptRoot 'Simbolos'), '/E', '/NFL', '/NDL', '/NJH', '/NJS', '/NP') 30
        if ($codigo -ge 8) { Falha "O robocopy dos símbolos falhou (código $codigo)." }
    }
}
if ($Limpar) {
    # Também com -SoProcurar: só se apaga uma pasta que este guião fez.
    if (-not (Test-Path -LiteralPath (Join-Path $Destino $marca))) { Falha "-Limpar: $Destino não tem $marca, não a apago." }
    & cmd.exe /d /c rd /s /q "`"$Destino`""
    Write-Host "  pasta neutra apagada: $Destino"
}
Write-Host ''
Write-Host 'FEITO: build sem caminhos de desenvolvimento.' -ForegroundColor Green
Stop-CorridaTemp
exit 0
