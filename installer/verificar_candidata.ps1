# O passo obrigatório antes da tag de uma candidata (decisão do Líder de 08/12, depois da 2.ª
# verificação da 1.0.0+13). Prova os dois espaços, o da instalação e o do projeto:
#   1. copia o Flutter desta máquina para "<Pasta>\DartRAD Studio\flutter" (o setup não descarrega nada);
#   2. instala o setup em modo de verificação (/VERIFICACAO: sem atalhos, associação, registo de
#      desinstalação nem PATH) em "<Pasta>\DartRAD Studio";
#   3. com o Flutter e o runtime instalados, cria em "...\DartRAD Projetos\Olá Mundo" um projeto novo e o
#      de exemplo, faz pub get, compila para Windows e executa 15 s (test\candidata_test.dart);
#   4. corre o Flutter doctor (para ver os acentos) e abre o IDE instalado 10 s, com %APPDATA% à parte;
#   5. apaga só o que criou e confere que a instalação do utilizador (C:\VBC SoftSuite), o registo e o
#      PATH ficaram iguais, com a lista de antes e depois no relatório.
# A tag (-Tag) só se cria com tudo verde.
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File installer\verificar_candidata.ps1 -Setup <setup.exe> [-Tag <nome>]
#
# Códigos de saída: 0 = verde; 1 = vermelho; 2 = recusou (a pasta de verificação já existe).
param(
    [Parameter(Mandatory)] [string]$Setup,
    [string]$Pasta = 'C:\VBC SoftSuite Verificacao',
    [string]$Tag = '',
    [string]$Flutter = (Join-Path $env:USERPROFILE 'flutter')
)

# Continue, não Stop: no PowerShell 5.1 o stderr de um programa nativo (reg.exe de uma chave que não
# existe, o flutter doctor com 2>&1) seria um erro fatal. Cada passo confere o código de saída.
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$raiz = Split-Path -Parent $PSScriptRoot
# O %APPDATA% do utilizador, para a fotografia de antes e depois (o teste e o IDE correm com outro).
$appdataUtilizador = $env:APPDATA
# O IDE aberto 10 s não procura atualizações (nenhum pedido ao vbcsoftsuite.com por verificação):
# o Produto salta a procura com DARTRAD_SEM_ATUALIZACOES preenchida. Restaura-se no finally.
$semAtualizacoesUtilizador = $env:DARTRAD_SEM_ATUALIZACOES

# Os textos do motor de guiões do IDE que não podem estar no AOT do setup (data\app.so). É a única
# lista: o passo do motor só a lê. Fica de fora o 'debugStart' (decisão do Líder, 08/12): é também o
# nome do StudioController.debugStart (lib\ide\controller.dart), que o botão Depurar usa em release, e
# sem --obfuscate esse nome fica no AOT de propósito; achá-lo não prova nada sobre o motor.
# 'DARTRAD_IDE_DRIVE_MOTOR' é a sentinela ideDriveSentinel de lib\ide\ide_drive.dart (primeira linha do
# registo de cada guião, atrás do ideDriveAvailable): só existe no AOT se o motor lá ficar.
$textosMotor = @('--dartrad-drive', 'gitCommit', 'DARTRAD_IDE_DRIVE_MOTOR')

# Regra do Líder (09/12): nenhum teste nem o IDE lançado pelo guião correm com o APPDATA nem o
# LOCALAPPDATA verdadeiros. A cache do pub continua a verdadeira (PUB_CACHE), só para não descarregar tudo.
$localappdataUtilizador = $env:LOCALAPPDATA
$pubCacheUtilizador = $env:PUB_CACHE
$carimbo = (Get-Date).ToString('yyyyMMdd_HHmmss')
$relatorio = Join-Path $env:TEMP "dartrad_candidata_$carimbo.txt"
$falhas = New-Object Collections.Generic.List[string]

function Escrever([string]$Texto) {
    Write-Host $Texto
    Add-Content -LiteralPath $relatorio -Value $Texto -Encoding utf8
}

function Esperar($Processo, [int]$Minutos, [string]$Nome) {
    # Sem ler o Handle cedo, o ExitCode do Start-Process -PassThru fica vazio no PowerShell 5.1.
    $null = $Processo.Handle
    if (-not $Processo.WaitForExit($Minutos * 60000)) {
        $Processo.Kill(); $falhas.Add("$Nome passou de $Minutos min"); return $false
    }
    return $true
}

# O que é do utilizador e não pode mudar: a instalação, o registo, o PATH, os atalhos e as definições.
# Os nomes das DLL que um ficheiro PE (x64) importa, lidos da tabela de importações (sem ferramentas de fora).
function Importacoes([string]$Ficheiro) {
    $b = [IO.File]::ReadAllBytes($Ficheiro)
    $pe = [BitConverter]::ToInt32($b, 0x3C)
    $nSec = [BitConverter]::ToUInt16($b, $pe + 6)
    $opt = $pe + 24
    if ([BitConverter]::ToUInt16($b, $opt) -ne 0x20B) { throw "nao e um PE x64: $Ficheiro" }
    $secoes = $opt + [BitConverter]::ToUInt16($b, $pe + 20)
    function Rva2Off([uint32]$Rva) {
        for ($i = 0; $i -lt $nSec; $i++) {
            $s = $secoes + 40 * $i
            $va = [BitConverter]::ToUInt32($b, $s + 12); $tam = [BitConverter]::ToUInt32($b, $s + 8)
            if ($Rva -ge $va -and $Rva -lt $va + [Math]::Max($tam, [BitConverter]::ToUInt32($b, $s + 16))) {
                return $Rva - $va + [BitConverter]::ToUInt32($b, $s + 20)
            }
        }
        return -1
    }
    $nomes = New-Object Collections.Generic.List[string]
    # Diretório 1 (importações) e 13 (importações atrasadas).
    foreach ($dir in @(@{ i = 1; passo = 20; campo = 12 }, @{ i = 13; passo = 32; campo = 4 })) {
        $rva = [BitConverter]::ToUInt32($b, $opt + 112 + 8 * $dir.i)
        if ($rva -eq 0) { continue }
        $o = Rva2Off $rva
        while ($o -ge 0) {
            $nomeRva = [BitConverter]::ToUInt32($b, $o + $dir.campo)
            if ($nomeRva -eq 0) { break }
            $n = Rva2Off $nomeRva; $fim = $n
            while ($b[$fim] -ne 0) { $fim++ }
            $nomes.Add([Text.Encoding]::ASCII.GetString($b, $n, $fim - $n).ToLowerInvariant())
            $o += $dir.passo
        }
    }
    return , $nomes.ToArray()
}

function Fotografia {
    $linhas = New-Object Collections.Generic.List[string]
    $inst = 'C:\VBC SoftSuite'
    if (Test-Path -LiteralPath $inst) {
        foreach ($i in Get-ChildItem -LiteralPath $inst -Force) { $linhas.Add("pasta: $($i.Name) $($i.LastWriteTimeUtc.ToString('o'))") }
        $exe = Join-Path $inst 'DartRAD Studio\dartrad_studio.exe'
        if (Test-Path -LiteralPath $exe) { $linhas.Add("exe: $((Get-FileHash -LiteralPath $exe).Hash)") }
    } else { $linhas.Add('pasta: (nao existe)') }
    foreach ($k in @('HKCU\Software\Classes\.radproj', 'HKCU\Software\Classes\DartRAD.Project',
                     'HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\{0111CF2D-0D9E-4368-908D-2CF332DD2A80}_is1')) {
        $f = Join-Path $env:TEMP "dartrad_reg_$carimbo.reg"
        & reg.exe export $k $f /y 2>$null | Out-Null
        if ($LASTEXITCODE -eq 0) {
            foreach ($l in [IO.File]::ReadAllLines($f)) { if ($l.Trim()) { $linhas.Add("reg: $l") } }
            Remove-Item -LiteralPath $f -Force
        } else { $linhas.Add("reg: $k (nao existe)") }
    }
    $linhas.Add("PATH: $((Get-ItemProperty 'HKCU:\Environment').Path)")
    foreach ($d in @((Join-Path $appdataUtilizador 'Microsoft\Windows\Start Menu\Programs\VBC SoftSuite'),
                     [Environment]::GetFolderPath('Desktop'), (Join-Path $appdataUtilizador 'DartRAD'))) {
        if (Test-Path -LiteralPath $d) {
            foreach ($i in Get-ChildItem -LiteralPath $d -Force -File | Where-Object { $d -notlike '*Desktop*' -or $_.Name -like '*DartRAD*' }) {
                $linhas.Add("ficheiro: $($i.FullName) $((Get-FileHash -LiteralPath $i.FullName).Hash)")
            }
        } else { $linhas.Add("ficheiro: $d (nao existe)") }
    }
    return , $linhas.ToArray()
}

$Setup = [IO.Path]::GetFullPath($Setup)
$Pasta = [IO.Path]::GetFullPath($Pasta).TrimEnd('\')
$app = Join-Path $Pasta 'DartRAD Studio'
$tmp = Join-Path $env:TEMP "DartRAD verificacao $carimbo"
$projetos = Join-Path $tmp 'DartRAD Projetos\Olá Mundo'
$appdata = Join-Path $tmp 'AppData'
$localappdata = Join-Path $tmp 'LocalAppData'
if (-not (Test-Path -LiteralPath $Setup -PathType Leaf)) { Write-Host "Falta o setup: $Setup"; exit 1 }
if (-not (Test-Path -LiteralPath (Join-Path $Flutter 'bin\flutter.bat'))) { Write-Host "Falta o Flutter desta maquina em $Flutter"; exit 1 }
if ($Pasta -notmatch ' ') { Write-Host "A pasta tem de ter um espaco: $Pasta"; exit 1 }
if ($Pasta -ieq 'C:\VBC SoftSuite') { Write-Host 'Nunca na pasta do utilizador.'; exit 2 }
foreach ($d in @($Pasta, $tmp)) { if (Test-Path -LiteralPath $d) { Write-Host "A pasta ja existe e nao e desta verificacao: $d"; exit 2 } }

$inicio = Get-Date
Escrever "Verificacao da candidata, $($inicio.ToString('u')), setup $Setup ($((Get-FileHash -LiteralPath $Setup).Hash))"
Escrever "Commit: $(git -C $raiz rev-parse --short HEAD)"
$antes = Fotografia
New-Item -ItemType Directory -Path $projetos, $appdata, $localappdata -Force | Out-Null
$logSetup = Join-Path $env:TEMP "dartrad_candidata_setup_$carimbo.log"

try {
    Escrever "1/5 A copiar o Flutter de $Flutter para $app\flutter"
    $r = Start-Process robocopy.exe -ArgumentList @("`"$Flutter`"", "`"$app\flutter`"", '/E', '/MT:8', '/NFL', '/NDL', '/NJH', '/NJS', '/NP') -NoNewWindow -PassThru
    if ((Esperar $r 30 'a copia do Flutter') -and $r.ExitCode -ge 8) { $falhas.Add("robocopy saiu com $($r.ExitCode)") }
    if ($falhas.Count) { throw 'copia' }

    Escrever "2/5 A instalar em modo de verificacao em $app (registo: $logSetup)"
    $s = Start-Process -FilePath $Setup -PassThru -ArgumentList @('/VERIFICACAO', '/VERYSILENT', '/SUPPRESSMSGBOXES',
        '/NORESTART', '/NOICONS', "/DIR=`"$app`"", "/LOG=`"$logSetup`"", '/COMPONENTS=main,flutter,git', '/TASKS=')
    if ((Esperar $s 30 'o setup') -and $s.ExitCode -ne 0) { $falhas.Add("o setup saiu com $($s.ExitCode)") }
    $log = if (Test-Path -LiteralPath $logSetup) { Get-Content -LiteralPath $logSetup -Raw } else { '' }
    if ($log -notmatch 'MODO DE VERIFICA') { $falhas.Add('o registo do setup nao diz MODO DE VERIFICACAO') }
    # -cmatch: a linha do próprio modo diz "nem descargas" e não conta.
    if ($log -cmatch 'DESCARGA FALHOU|ia descarregar') { $falhas.Add('o setup tentou descarregar') }
    if (Test-Path -LiteralPath (Join-Path $app 'unins000.exe')) { $falhas.Add('o setup criou um desinstalador') }
    if (-not (Test-Path -LiteralPath (Join-Path $app 'dartrad_studio.exe'))) { $falhas.Add("falta o dartrad_studio.exe em $app") }
    if ($falhas.Count) { throw 'setup' }

    Escrever 'CRT: as tres DLL do Visual C++ ao lado do exe, iguais as do THIRD-PARTY.txt'
    $terceiros = Get-Content -LiteralPath (Join-Path $app 'THIRD-PARTY.txt') -Raw -Encoding utf8
    foreach ($dll in 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll') {
        $f = Join-Path $app $dll
        if (-not (Test-Path -LiteralPath $f)) { $falhas.Add("falta o $dll ao lado do exe"); continue }
        $h = (Get-FileHash -LiteralPath $f).Hash
        $v = (Get-Item -LiteralPath $f).VersionInfo.FileVersion
        $a = (Get-AuthenticodeSignature -LiteralPath $f).Status
        Escrever "   $dll $v $h assinatura $a"
        if ($terceiros -notmatch "$([regex]::Escape($dll)) +$([regex]::Escape($v)) +SHA-256 $h") { $falhas.Add("o $dll nao e o do THIRD-PARTY.txt") }
        if ($a -ne 'Valid') { $falhas.Add("o $dll nao tem assinatura valida") }
    }

    # "So o DartRAD arranca sem redistribuivel": cada DLL que o exe e os plugins importam tem de estar
    # na pasta do programa ou ser do Windows (System32 ou api-ms-/ext-ms-). As do CRT do Visual C++
    # contam so na pasta do programa: em System32 so existem se alguem instalou o redistribuivel.
    Escrever 'Importacoes do exe e dos plugins, conferidas contra a pasta do programa'
    $naPasta = @(Get-ChildItem -LiteralPath $app -Filter *.dll -File | ForEach-Object { $_.Name.ToLowerInvariant() })
    $sistema = Join-Path $env:SystemRoot 'System32'
    foreach ($bin in @(Get-Item -LiteralPath (Join-Path $app 'dartrad_studio.exe')) + @(Get-ChildItem -LiteralPath $app -Filter *.dll -File)) {
        if ($bin.Name -match '^(msvcp|vcruntime)') { continue }
        $faltam = @(foreach ($imp in Importacoes $bin.FullName) {
            if ($naPasta -contains $imp -or $imp -match '^(api|ext)-ms-') { continue }
            # O dartjni.dll (pacote jni) não é importado pelo exe: só se carrega por FFI quando se usa a
            # JVM (Android), e o jvm.dll vem do JDK de quem o usa.
            if ($bin.Name -eq 'dartjni.dll' -and $imp -eq 'jvm.dll') { Escrever '   dartjni.dll: jvm.dll fica de fora de proposito (so com a JVM do JDK)'; continue }
            if ($imp -match '^(msvcp|vcruntime|concrt|vccorlib)\d') { $imp; continue }
            if (-not (Test-Path -LiteralPath (Join-Path $sistema $imp))) { $imp }
        })
        if ($faltam.Count) { $falhas.Add("$($bin.Name) importa o que nao vai na pasta: $($faltam -join ', ')") }
        else { Escrever "   $($bin.Name): tudo na pasta ou no Windows" }
    }
    if ($falhas.Count) { throw 'setup' }

    # O motor de guiões do IDE (lib\ide\ide_drive.dart) só existe fora de release: nenhum dos seus
    # textos pode estar no AOT do setup. O AOT guarda os textos ASCII num byte e os outros em UTF-16,
    # por isso procura-se das três maneiras. (O --dartrad-drive do runtime das apps dos utilizadores vai
    # em data\flutter_assets\lib\runtime\dartrad.dart, como texto, e esse não conta.)
    Escrever 'Motor de guioes do IDE fora do release (data\app.so)'
    $aot = [IO.File]::ReadAllBytes((Join-Path $app 'data\app.so'))
    $textos = @([Text.Encoding]::GetEncoding(28591).GetString($aot), [Text.Encoding]::Unicode.GetString($aot),
                [Text.Encoding]::Unicode.GetString($aot, 1, $aot.Length - 1))
    foreach ($s in $textosMotor) {
        if (@($textos | Where-Object { $_.IndexOf($s, [StringComparison]::Ordinal) -ge 0 }).Count) {
            $falhas.Add("o app.so do setup tem o texto '$s' do motor de guioes")
        } else { Escrever "   '$s': ausente" }
    }
    if ($falhas.Count) { throw 'setup' }

    Escrever "3/5 Projeto novo e exemplo em ${projetos}: criar, pub get, compilar Windows, executar 15 s"
    $env:DARTRAD_CANDIDATA_APP = $app
    $env:DARTRAD_CANDIDATA_PROJETOS = $projetos
    $env:APPDATA = $appdata
    if (-not $env:PUB_CACHE) { $env:PUB_CACHE = Join-Path $localappdataUtilizador 'Pub\Cache' }
    $env:LOCALAPPDATA = $localappdata
    $saidaTeste = Join-Path $tmp 'teste.txt'
    $t = Start-Process -FilePath (Join-Path $env:USERPROFILE 'flutter\bin\flutter.bat') -WorkingDirectory $raiz `
        -ArgumentList @('test', 'test\candidata_test.dart', '-r', 'expanded') -NoNewWindow -PassThru -RedirectStandardOutput $saidaTeste
    if ((Esperar $t 70 'o teste') -and $t.ExitCode -ne 0) { $falhas.Add("o teste saiu com $($t.ExitCode)") }
    Get-Content -LiteralPath $saidaTeste -Encoding utf8 | Select-Object -Last 25 | ForEach-Object { Escrever "   $_" }

    Escrever '4/5 Flutter doctor (acentos) e o IDE instalado aberto 10 s'
    $doctor = & cmd.exe /d /c "chcp 65001 >nul & `"$app\flutter\bin\flutter.bat`" doctor -v 2>&1"
    $doctor | Select-Object -First 12 | ForEach-Object { Escrever "   $_" }
    if (($doctor -join "`n") -notlike "*$app\flutter*") { $falhas.Add('o doctor nao mostra o Flutter na pasta com espaco') }
    if (($doctor -join "`n") -match [char]0xFFFD) { $falhas.Add('o doctor tem caracteres trocados (acentos)') }
    $env:DARTRAD_SEM_ATUALIZACOES = '1'
    $ide = Start-Process -FilePath (Join-Path $app 'dartrad_studio.exe') -PassThru
    if ($ide.WaitForExit(10000)) { $falhas.Add("o IDE fechou sozinho (codigo $($ide.ExitCode))") } else { $ide.Kill() }
} catch {
    if ($_.Exception.Message -notin @('copia', 'setup')) { $falhas.Add("erro: $($_.Exception.Message)") }
} finally {
    $env:APPDATA = $appdataUtilizador
    $env:LOCALAPPDATA = $localappdataUtilizador
    $env:PUB_CACHE = $pubCacheUtilizador
    $env:DARTRAD_SEM_ATUALIZACOES = $semAtualizacoesUtilizador
    Escrever '5/5 A apagar o que esta verificacao criou'
    Get-Process | Where-Object { $_.Path -and ($_.Path -like "$Pasta\*" -or $_.Path -like "$tmp\*") } | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    foreach ($d in @($Pasta, $tmp)) {
        # cmd rd: não segue ligações e aguenta caminhos compridos melhor que o Remove-Item do 5.1.
        if (Test-Path -LiteralPath $d) { & cmd.exe /d /c "rd /s /q `"$d`"" }
        if (Test-Path -LiteralPath $d) { $falhas.Add("nao foi possivel apagar $d") }
    }
}

$depois = Fotografia
Escrever 'Antes e depois (instalacao do utilizador, registo, PATH, atalhos, %APPDATA%\DartRAD):'
foreach ($l in $antes) { Escrever "   antes:  $l" }
$dif = Compare-Object $antes $depois
if ($dif) {
    foreach ($x in $dif) { Escrever "   MUDOU ($($x.SideIndicator)): $($x.InputObject)" }
    $falhas.Add('a instalacao, o registo ou o PATH do utilizador mudaram')
} else { Escrever '   depois: igual.' }

$min = [math]::Round(((Get-Date) - $inicio).TotalMinutes, 1)
if ($falhas.Count) {
    foreach ($f in $falhas) { Escrever "FALHA: $f" }
    Escrever "VERMELHO em $min min: sem candidata. Relatorio: $relatorio"
    exit 1
}
if ($Tag) {
    & git -C $raiz tag $Tag
    if ($LASTEXITCODE -ne 0) { Escrever "Verde, mas a tag $Tag falhou."; exit 1 }
    Escrever "VERDE em $min min: tag $Tag em $(git -C $raiz rev-parse --short HEAD). Relatorio: $relatorio"
} else {
    Escrever "VERDE em $min min: pode-se criar a tag da candidata. Relatorio: $relatorio"
}
exit 0
