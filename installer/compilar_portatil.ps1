# Faz a versao portatil do DartRAD IDE: um so .exe com a pasta Release dentro.
#
#   powershell -ExecutionPolicy Bypass -File installer\compilar_pasta_neutra.ps1 -Portatil -Destino C:\build\dartrad-portatil
#   powershell -ExecutionPolicy Bypass -File installer\compilar_portatil.ps1 [-Pasta <Release>] [-Registos <pasta>]
#
#   1. confere a marca dartrad_portatil.json (so uma build -Portatil) e copia a pasta Release;
#   2. junta a licenca, as licencas de terceiros e os requisitos, e procura caminhos de desenvolvimento;
#   3. comprime tudo no ide.zip;
#   4. compila o installer\portatil\Arrancador.cs com o csc.exe do .NET Framework, com o ide.zip dentro;
#   5. confere o .exe: a versao, e o zip de dentro igual ao que se fez.
# O .exe fica em installer\Output, SEM assinatura. Nada e publicado nem descarregado.
# Leva so o IDE: o Flutter, as ferramentas do Visual Studio e o LaLa ficam de fora.
# Cada processo corre pelo processo_limitado.ps1 (PROTOCOLO 5.1). Texto em ASCII (PowerShell 5.1).
param(
    [string]$Pasta = 'C:\build\dartrad-portatil\build\windows\x64\runner\Release',
    [string]$Saida = (Join-Path $PSScriptRoot 'Output'),
    [string]$Csc = (Join-Path $env:SystemRoot 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'),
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

# ---------------------------------------------------------------- 1. Copia da pasta Release
Passo "1/5 Pasta Release: $Pasta"
$ideExe = Join-Path $Pasta 'dartrad_studio.exe'
if (-not [IO.Path]::IsPathRooted($Pasta) -or -not (Test-Path -LiteralPath $ideExe)) {
    Falha "Nao ha dartrad_studio.exe em $Pasta (corre antes o compilar_pasta_neutra.ps1 -Portatil)."
}
if (-not (Test-Path -LiteralPath $Csc)) { Falha "Nao encontrei o csc.exe do .NET Framework em $Csc (opcao -Csc)." }
$marca = Join-Path (Split-Path -Parent $Pasta) 'dartrad_portatil.json'
if (-not (Test-Path -LiteralPath $marca)) { Falha "Falta ${marca}: a pasta Release nao e de uma build -Portatil." }
try { $j = [IO.File]::ReadAllText($marca) | ConvertFrom-Json } catch { Falha "A marca $marca nao e JSON valido." }
$hIde = (Get-FileHash -LiteralPath $ideExe -Algorithm SHA256).Hash.ToLower()
if ($j.portatil -ne $true -or $j.sha256_exe -ne $hIde) { Falha "A marca $marca nao e deste dartrad_studio.exe." }
$conteudo = Join-Path $corrida.Pasta 'conteudo'
$codigo = Correr (Join-Path $env:SystemRoot 'System32\robocopy.exe') @($Pasta, $conteudo, '/E', '/NFL', '/NDL', '/NJH', '/NJS', '/NP') 15
if ($codigo -ge 8) { Falha "O robocopy da pasta Release falhou (codigo $codigo)." }
$depuracao = @(Get-ChildItem -LiteralPath $conteudo -Recurse -File | Where-Object { @('.symbols', '.pdb', '.map', '.ilk', '.exp', '.lib') -contains $_.Extension.ToLowerInvariant() })
if ($depuracao.Count) { Falha "Ha ficheiros de depuracao na pasta Release: $($depuracao[0].Name)" }

# ---------------------------------------------------------------- 2. Textos e procura
Passo '2/5 Licencas, requisitos e caminhos de desenvolvimento'
$textos = [ordered]@{
    'LICENCA.pt.txt' = 'LICENCA.txt'; 'LICENSE.en.txt' = 'LICENSE.txt'; 'LICENCAS_TERCEIROS.txt' = 'THIRD-PARTY.txt'
    'requisitos.pt.txt' = 'REQUISITOS.txt'; 'requisitos.en.txt' = 'REQUIREMENTS.txt'
}
foreach ($t in $textos.Keys) { Copy-Item -LiteralPath (Join-Path $PSScriptRoot $t) -Destination (Join-Path $conteudo $textos[$t]) }
$codigo = Correr (Join-Path $PSScriptRoot 'compilar_pasta_neutra.ps1') @('-SoProcurar', '-Pasta', $conteudo) 15
if ($codigo -ne 0) { Falha 'A procura encontrou caminhos de desenvolvimento ou chaves (ver acima).' }

# ---------------------------------------------------------------- 3. ide.zip
Passo '3/5 ide.zip'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$zip = Join-Path $corrida.Pasta 'ide.zip'
[IO.Compression.ZipFile]::CreateFromDirectory($conteudo, $zip, [IO.Compression.CompressionLevel]::Optimal, $false)
$ficheiros = @(Get-ChildItem -LiteralPath $conteudo -Recurse -File).Count
$hZip = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLower()
Write-Host "  $ficheiros ficheiros, $((Get-Item -LiteralPath $zip).Length) bytes, SHA-256 $hZip"

# ---------------------------------------------------------------- 4. O arrancador
Passo '4/5 Arrancador.cs (csc.exe)'
$pubspec = [IO.File]::ReadAllText((Join-Path $raiz 'pubspec.yaml'))
$m = [regex]::Match($pubspec, '(?m)^version:\s*(\d+\.\d+\.\d+)\+(\d+)\s*$')
if (-not $m.Success) { Falha 'O pubspec.yaml nao tem uma "version: x.y.z+n".' }
$versao = $m.Groups[1].Value
$infoCs = Join-Path $corrida.Pasta 'Versao.cs'
[IO.File]::WriteAllText($infoCs, @"
using System.Reflection;
[assembly: AssemblyTitle("DartRAD IDE")]
[assembly: AssemblyProduct("DartRAD IDE")]
[assembly: AssemblyCompany("VBC SoftSuite")]
[assembly: AssemblyCopyright("Copyright (c) 2026 VBC SoftSuite")]
[assembly: AssemblyFileVersion("$versao.$($m.Groups[2].Value)")]
[assembly: AssemblyInformationalVersion("$versao")]
[assembly: AssemblyVersion("$versao.0")]
"@, (New-Object Text.UTF8Encoding $false))
# asInvoker: sem manifesto, o Windows podia tomar o .exe por um instalador e pedir administrador.
$manifesto = Join-Path $PSScriptRoot 'portatil\Arrancador.manifest'
$feito = Join-Path $corrida.Pasta 'portatil.exe'
$codigo = Correr $Csc @('/nologo', '/target:winexe', '/platform:x64', '/optimize+', '/warnaserror+', '/codepage:65001',
    "/out:$feito", "/win32icon:$(Join-Path $raiz 'windows\runner\resources\app_icon.ico')", "/win32manifest:$manifesto",
    "/resource:$zip,ide.zip", '/r:System.dll', '/r:System.Core.dll', '/r:System.Drawing.dll', '/r:System.Windows.Forms.dll',
    '/r:System.IO.Compression.dll', $infoCs, (Join-Path $PSScriptRoot 'portatil\Arrancador.cs')) 10
if ($codigo -ne 0) { Falha "O csc.exe falhou (codigo $codigo)." }

# ---------------------------------------------------------------- 5. Conferir
Passo '5/5 Conferir'
$a = [Reflection.Assembly]::ReflectionOnlyLoad([IO.File]::ReadAllBytes($feito))
$s = $a.GetManifestResourceStream('ide.zip')
if ($null -eq $s) { Falha 'O .exe nao leva o ide.zip.' }
$sha = [Security.Cryptography.SHA256]::Create()
try { $hDentro = ([BitConverter]::ToString($sha.ComputeHash($s)) -replace '-', '').ToLower() } finally { $s.Dispose(); $sha.Dispose() }
if ($hDentro -ne $hZip) { Falha 'O ide.zip de dentro do .exe nao e o que se fez.' }
if ((Get-Item -LiteralPath $feito).VersionInfo.ProductVersion -ne $versao) { Falha "O .exe nao diz a versao $versao." }
New-Item -ItemType Directory -Force $Saida | Out-Null
$alvo = Join-Path $Saida "DartRAD_IDE_${versao}_portatil.exe"
Copy-Item -LiteralPath $feito -Destination $alvo -Force
$hash = (Get-FileHash -LiteralPath $alvo -Algorithm SHA256).Hash.ToLower()
if ($hash -ne (Get-FileHash -LiteralPath $feito -Algorithm SHA256).Hash.ToLower()) { Falha 'A copia para a pasta de saida nao confere.' }
$bytes = (Get-Item -LiteralPath $alvo).Length
if ($Registos) {
    $reg = Join-Path $Registos 'registo.txt'
    if (-not (Test-Path -LiteralPath $reg -PathType Leaf)) { Falha "-Registos: nao ha $reg." }
    [IO.File]::AppendAllLines($reg, [string[]]@("portatil=$(Split-Path -Leaf $alvo)", "portatil_bytes=$bytes", "portatil_sha256=$hash", "portatil_zip_sha256=$hZip"), (New-Object Text.UTF8Encoding $false))
}
Write-Host ''
Write-Host 'FEITO' -ForegroundColor Green
Write-Host "  $alvo"
Write-Host "  $bytes bytes, SHA-256 $hash, sem assinatura"
Stop-CorridaTemp
exit 0
