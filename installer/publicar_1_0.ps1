# Publicação da 1.0.0 (m3-lancamento-4), para o dia do "sim" do utilizador.
# Por omissão é um ENSAIO: confere tudo e mostra o que faria, sem mudar nada.
# Só com -Fazer muda alguma coisa, e isso só se corre depois do "sim" do utilizador.
#
#   powershell -ExecutionPolicy Bypass -File installer\publicar_1_0.ps1 -Commit <hash do master>
#   powershell -ExecutionPolicy Bypass -File installer\publicar_1_0.ps1 -Commit <hash> -Fazer
#
# O que faz, por esta ordem (para ao primeiro problema; nada apaga, nada sobrescreve, sem push):
#   1. confere o setup novo: existe, e o SHA-256 é o esperado;
#   2. confere o git antes de mexer em qualquer coisa: o commit existe e está no master, a etiqueta
#      v1.0.0 está livre (ou já aponta para ele); a etiqueta leva uma identidade local (VBC SoftSuite);
#   3. confere a pasta pública do OneDrive (%OneDrive%\DartRAD) e o que lá está;
#   4. copia o 1.0.0 para lá (por um nome .part, conferido, e só depois o nome final). Se o 1.0.0
#      já lá estiver com o mesmo SHA-256, não copia; com outro SHA-256, para;
#   5. tira o 0.5.4 da pasta pública: move-o para copias\setups-antigos (não o apaga);
#   6. põe a etiqueta local v1.0.0 no commit (sem push);
#   7. corre a cópia de segurança (copia_seguranca.ps1).
param(
    [Parameter(Mandatory = $true)][string]$Commit,
    [string]$Setup = '',
    [string]$Sha256 = 'cf26a0243f1db22027930b0f5bd468ed0d89fb2f31c5cd548e53cb7d51453713',
    [switch]$Fazer
)
$ErrorActionPreference = 'Continue'
# No PowerShell 5.1 o $PSScriptRoot ainda está vazio nos valores por omissão do param().
# Só publica o setup com o nome novo (DartRAD_IDE_). Se só houver o antigo (DartRAD_Studio_), para no passo 1.
if (-not $Setup) { $Setup = Join-Path $PSScriptRoot 'Output\DartRAD_IDE_1.0.0_setup.exe' }
$setupAntigo = Join-Path (Split-Path -Parent $Setup) ((Split-Path -Leaf $Setup) -replace '^DartRAD_IDE_', 'DartRAD_Studio_')
$raiz      = 'C:\Projetos\DartRAD Studio'
$repo      = Join-Path $raiz 'DartRAD'
$antigos   = Join-Path $raiz 'copias\setups-antigos'
$copia     = Join-Path $raiz 'copia_seguranca.ps1'
$etiqueta  = 'v1.0.0'
$velhoNome = 'DartRAD_Studio_0.5.4_setup.exe'

function Parar($msg, $codigo) { Write-Host "PARAR: $msg"; exit $codigo }
function Passo($n, $texto) { Write-Host ''; Write-Host "== $n. $texto" }
function Faria($texto) { if ($Fazer) { Write-Host "  a fazer: $texto" } else { Write-Host "  ENSAIO, faria: $texto" } }
function Sha($f) { (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash.ToLowerInvariant() }
# Um comando git só de leitura; para se o git falhar.
function GitLer($codigo) {
    $saida = & git -C $repo @args 2>$null
    if ($LASTEXITCODE -ne 0) { Parar "git $($args -join ' ') falhou (código $LASTEXITCODE)" $codigo }
    if ($null -eq $saida) { return '' }
    return ($saida | Out-String).Trim()
}

if ($Commit -notmatch '^[0-9a-fA-F]{7,40}$') { Parar "o -Commit tem de ser um hash (7 a 40 algarismos hexadecimais), não '$Commit'" 1 }
Write-Host ($(if ($Fazer) { 'MODO -Fazer: vai mudar a pasta pública, a etiqueta e as cópias.' } else { 'MODO ENSAIO: nada vai ser mudado.' }))

Passo 1 'O setup novo'
if ((Split-Path -Leaf $Setup) -like 'DartRAD_Studio_*') { Parar "o setup $Setup tem o nome antigo (DartRAD_Studio_): compila-o de novo, sai como DartRAD_IDE_" 2 }
if (-not (Test-Path -LiteralPath $Setup -PathType Leaf)) {
    if (Test-Path -LiteralPath $setupAntigo -PathType Leaf) { Parar "só encontro o setup com o nome antigo, ${setupAntigo}: compila-o de novo, sai como DartRAD_IDE_" 2 }
    Parar "não encontro $Setup" 2
}
# O nome e a data do ficheiro, para confirmar antes do «sim».
$itemSetup = Get-Item -LiteralPath $Setup
Write-Host ("  ficheiro: {0}  feito em {1:yyyy-MM-dd HH:mm}" -f $itemSetup.Name, $itemSetup.LastWriteTime)
$shaSetup = Sha $Setup
if ($shaSetup -ne $Sha256.ToLowerInvariant()) { Parar "o SHA-256 de $Setup é $shaSetup, e não $Sha256" 3 }
Write-Host ("  {0}  {1:N0} bytes  SHA-256 confere" -f $Setup, (Get-Item -LiteralPath $Setup).Length)

Passo 2 'O git, antes de mexer em qualquer coisa'
$quer = GitLer 9 rev-parse --verify --quiet "$Commit^{commit}"
& git -C $repo merge-base --is-ancestor $quer master 2>$null
if ($LASTEXITCODE -ne 0) { Parar "o commit $quer não está no master de $repo" 9 }
$etiquetaFeita = $false
if (GitLer 10 tag --list $etiqueta) {
    $aponta = GitLer 10 rev-list -n 1 $etiqueta
    if ($aponta -ne $quer) { Parar "a etiqueta $etiqueta já existe e aponta para $aponta, não para $quer" 10 }
    $etiquetaFeita = $true
    Write-Host "  a etiqueta $etiqueta já existe neste commit"
}
if (-not (Test-Path -LiteralPath $copia -PathType Leaf)) { Parar "não encontro $copia" 12 }
Write-Host "  commit $quer no master; cópia de segurança encontrada"

Passo 3 'A pasta pública do OneDrive'
if (-not $env:OneDrive -or -not (Test-Path -LiteralPath $env:OneDrive)) { Parar 'não encontro a pasta do OneDrive' 4 }
$publica = Join-Path $env:OneDrive 'DartRAD'
if (-not (Test-Path -LiteralPath $publica -PathType Container)) { Parar "não encontro a pasta pública $publica" 5 }
$velho      = Join-Path $publica $velhoNome
$novo       = Join-Path $publica (Split-Path -Leaf $Setup)
$parte      = "$novo.part"
$destAntigo = Join-Path $antigos $velhoNome
Get-ChildItem -LiteralPath $publica -File | ForEach-Object { Write-Host ("  lá está: {0}  {1:N0} bytes" -f $_.Name, $_.Length) }
if (Test-Path -LiteralPath $parte) { Parar "há um $parte de uma corrida anterior: confere-o e tira-o à mão" 6 }
$copiar = $true
if (Test-Path -LiteralPath $novo) {
    if ((Sha $novo) -ne $shaSetup) { Parar "já há um ${novo} com outro SHA-256: não o substituo" 6 }
    $copiar = $false
    Write-Host '  o 1.0.0 já lá está, com o mesmo SHA-256: o passo 4 não copia'
}
if ((Test-Path -LiteralPath $velho) -and (Test-Path -LiteralPath $destAntigo)) { Parar "já existe ${destAntigo}: não o substituo" 8 }
if ((Test-Path -LiteralPath $antigos) -and -not (Test-Path -LiteralPath $antigos -PathType Container)) { Parar "$antigos existe e não é uma pasta" 8 }

Passo 4 'Copiar o 1.0.0 para a pasta pública'
if ($copiar) {
    Faria "copiar $Setup para $parte, conferir o SHA-256 e só então dar-lhe o nome $novo"
    if ($Fazer) {
        try { Copy-Item -LiteralPath $Setup -Destination $parte -ErrorAction Stop } catch { Parar "não copiou: $($_.Exception.Message)" 6 }
        if ((Sha $parte) -ne $shaSetup) { Parar "a cópia $parte não tem o mesmo SHA-256: ficou lá com o nome .part, confere-a e tira-a à mão" 7 }
        try { Move-Item -LiteralPath $parte -Destination $novo -ErrorAction Stop } catch { Parar "não deu o nome final a $parte : $($_.Exception.Message)" 7 }
        Write-Host '  cópia feita, SHA-256 igual'
    }
}

Passo 5 'Tirar o 0.5.4 da pasta pública (move-o, não o apaga)'
if (Test-Path -LiteralPath $velho) {
    Faria "mover $velho para $destAntigo"
    if ($Fazer) {
        if (-not (Test-Path -LiteralPath $antigos)) {
            try { New-Item -ItemType Directory -Path $antigos -ErrorAction Stop | Out-Null } catch { Parar "não criou $antigos : $($_.Exception.Message)" 8 }
        }
        try { Move-Item -LiteralPath $velho -Destination $destAntigo -ErrorAction Stop } catch { Parar "não moveu o 0.5.4: $($_.Exception.Message)" 8 }
        Write-Host '  movido'
    }
} else {
    Write-Host "  o $velhoNome já não está lá: nada a fazer"
}

Passo 6 "Etiqueta local $etiqueta (sem push)"
if ($etiquetaFeita) {
    Write-Host '  já está posta: nada a fazer'
} else {
    Faria "git tag -a $etiqueta $quer -m `"DartRAD Studio 1.0.0`" (só local)"
    if ($Fazer) {
        & git -C $repo -c "user.name=VBC SoftSuite" -c user.email=vbc@localhost tag -a $etiqueta $quer -m 'DartRAD Studio 1.0.0'
        if ($LASTEXITCODE -ne 0) { Parar "git tag saiu com $LASTEXITCODE" 11 }
        Write-Host '  etiqueta posta'
    }
}

Passo 7 'Cópia de segurança'
Faria "correr $copia (bundle de todos os ramos, local e no OneDrive, com SHA-256 conferido)"
if ($Fazer) {
    & powershell -NoProfile -ExecutionPolicy Bypass -File $copia
    if ($LASTEXITCODE -ne 0) { Parar "a cópia de segurança saiu com $LASTEXITCODE" 13 }
}

Write-Host ''
Write-Host ($(if ($Fazer) { 'FEITO.' } else { 'ENSAIO ACABADO: tudo confere. Para fazer, depois do "sim": o mesmo comando com -Fazer.' }))
