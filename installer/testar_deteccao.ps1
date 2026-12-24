# Testa a deteção das ferramentas do setup (1.0.2) com o setup já compilado, em modo de verificação
# (/VERIFICACAO: sem atalhos, registo, PATH nem descargas; pára se tivesse de descarregar alguma coisa).
# Cria SDKs do Flutter FALSOS numa pasta nova do TEMP (só bin\flutter.bat, que o setup nunca executa,
# e os ficheiros de versão) e confirma no registo do setup:
#   A. FLUTTER_ROOT com um Flutter 3.47.8 (flutter.version.json): encontrado, chega, não se descarrega.
#   B. FLUTTER_ROOT com um Flutter 3.10.0 (só o ficheiro "version"): encontrado, não chega, a
#      página-resumo põe o Flutter a descarregar e o modo de verificação pára.
#   C. Sem FLUTTER_ROOT, com o bin do Flutter falso no PATH: encontrado pela pasta-mãe do flutter.bat.
#   D. Um "shim" flutter.bat no PATH sem bin\flutter.bat na pasta-mãe: não conta.
#   E. FLUTTER_ROOT num caminho de rede (\\servidor\...): ignorado, sem lhe tocar.
# O Visual Studio sem Windows SDK não se simula aqui (vswhere e registo da máquina): é o passo V1 da
# LISTA_VERIFICACAO.
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File installer\testar_deteccao.ps1 -Setup <setup.exe>
#
# Sai com 0 se tudo passou e 1 se algum caso falhou. Apaga tudo o que criou.
param(
    [Parameter(Mandatory)] [string]$Setup
)
$ErrorActionPreference = 'Stop'
$Setup = (Resolve-Path -LiteralPath $Setup).Path
$raiz = Join-Path $env:TEMP ("dartrad_deteccao_" + (Get-Date).ToString('yyyyMMdd_HHmmss'))
New-Item -ItemType Directory -Path $raiz | Out-Null
$falhas = New-Object Collections.Generic.List[string]

function Novo-FlutterFalso([string]$Pasta, [string]$Versao, [switch]$SoFicheiroVersion) {
    New-Item -ItemType Directory -Force -Path (Join-Path $Pasta 'bin\cache') | Out-Null
    # Nunca corre: se o setup o executasse, este ficheiro ficaria criado e o caso falha.
    $marca = Join-Path $raiz 'EXECUTADO.txt'
    Set-Content -LiteralPath (Join-Path $Pasta 'bin\flutter.bat') -Encoding ASCII -Value "@echo executado> `"$marca`""
    if ($SoFicheiroVersion) {
        Set-Content -LiteralPath (Join-Path $Pasta 'version') -Encoding ASCII -Value $Versao
    } else {
        $json = '{ "frameworkVersion": "' + $Versao + '", "channel": "stable" }'
        Set-Content -LiteralPath (Join-Path $Pasta 'bin\cache\flutter.version.json') -Encoding ASCII -Value $json
    }
}

# Corre o setup em modo de verificação com este ambiente e devolve o texto do registo.
function Correr-Setup([string]$Nome, [hashtable]$Ambiente) {
    $app = Join-Path $raiz "$Nome\app"
    $log = Join-Path $raiz "$Nome\setup.log"
    New-Item -ItemType Directory -Force -Path (Split-Path $app) | Out-Null
    $antes = @{}
    foreach ($k in $Ambiente.Keys) {
        $antes[$k] = [Environment]::GetEnvironmentVariable($k, 'Process')
        [Environment]::SetEnvironmentVariable($k, $Ambiente[$k], 'Process')
    }
    try {
        $p = Start-Process -FilePath $Setup -PassThru -Wait -ArgumentList @('/VERIFICACAO', '/VERYSILENT',
            '/SUPPRESSMSGBOXES', '/NORESTART', '/NOICONS', "/DIR=`"$app`"", "/LOG=`"$log`"",
            '/COMPONENTS=main,flutter', '/TASKS=')
    } finally {
        foreach ($k in $antes.Keys) { [Environment]::SetEnvironmentVariable($k, $antes[$k], 'Process') }
    }
    $texto = if (Test-Path -LiteralPath $log) { Get-Content -LiteralPath $log -Raw -Encoding UTF8 } else { '' }
    Write-Host ("  {0}: código {1}" -f $Nome, $p.ExitCode)
    return $texto
}

function Esperar([string]$Caso, [string]$Texto, [string]$Padrao, [bool]$Deve) {
    $tem = $Texto -match $Padrao
    if ($tem -ne $Deve) {
        $o = if ($Deve) { 'falta' } else { 'aparece' }
        $falhas.Add("$Caso`: $o no registo: $Padrao")
    }
}

try {
    $pathLimpo = (($env:PATH -split ';') | Where-Object { $_ -and -not (Test-Path (Join-Path $_ 'flutter.bat')) }) -join ';'

    # A. FLUTTER_ROOT com a versão recomendada.
    $a = Join-Path $raiz 'flutter A'
    Novo-FlutterFalso $a '3.47.8'
    $t = Correr-Setup 'A' @{ FLUTTER_ROOT = $a; PATH = $pathLimpo }
    Esperar 'A' $t ([regex]::Escape("Flutter encontrado: $a (versão 3.47.8") + '.*chega: 1') $true
    Esperar 'A' $t 'ia descarregar Flutter' $false

    # B. FLUTTER_ROOT com uma versão antiga, só com o ficheiro "version".
    $b = Join-Path $raiz 'flutter B'
    Novo-FlutterFalso $b '3.10.0' -SoFicheiroVersion
    $t = Correr-Setup 'B' @{ FLUTTER_ROOT = $b; PATH = $pathLimpo }
    Esperar 'B' $t ([regex]::Escape("Flutter encontrado: $b (versão 3.10.0") + '.*chega: 0') $true
    Esperar 'B' $t 'pára, ia descarregar Flutter SDK' $true

    # C. Só no PATH.
    $c = Join-Path $raiz 'flutter C'
    Novo-FlutterFalso $c '3.47.8'
    $t = Correr-Setup 'C' @{ FLUTTER_ROOT = $null; PATH = "$c\bin;$pathLimpo" }
    Esperar 'C' $t ([regex]::Escape("Flutter encontrado: $c (versão 3.47.8")) $true

    # D. Um shim no PATH (flutter.bat sem bin\flutter.bat na pasta-mãe) não conta.
    $d = Join-Path $raiz 'shims'
    New-Item -ItemType Directory -Force -Path $d | Out-Null
    Set-Content -LiteralPath (Join-Path $d 'flutter.bat') -Encoding ASCII -Value '@echo shim'
    $t = Correr-Setup 'D' @{ FLUTTER_ROOT = $null; PATH = "$d;$pathLimpo"; USERPROFILE = (Join-Path $raiz 'perfil') }
    Esperar 'D' $t ([regex]::Escape("Flutter encontrado: $raiz")) $false

    # E. FLUTTER_ROOT num caminho de rede (UNC) não conta, e o setup nem lhe toca.
    $t = Correr-Setup 'E' @{ FLUTTER_ROOT = '\\dartrad-nao-existe\partilha\flutter'; PATH = $pathLimpo; USERPROFILE = (Join-Path $raiz 'perfil') }
    Esperar 'E' $t ([regex]::Escape('caminho de rede ignorado: \\dartrad-nao-existe\partilha\flutter')) $true
    Esperar 'E' $t 'Flutter encontrado: \\\\' $false

    if (Test-Path (Join-Path $raiz 'EXECUTADO.txt')) { $falhas.Add('o setup EXECUTOU um flutter.bat encontrado') }
} finally {
    # Só a pasta que este guião criou; o rd do cmd não segue ligações (como no iscc_pelo_temp.ps1).
    if (Test-Path -LiteralPath $raiz) { & cmd.exe /d /c "rd /s /q `"$raiz`"" }
}

if ($falhas.Count -eq 0) {
    Write-Host 'VERDE: A, B, C, D e E passaram.' -ForegroundColor Green
    exit 0
}
Write-Host 'VERMELHO:' -ForegroundColor Red
$falhas | ForEach-Object { Write-Host "  $_" }
exit 1
