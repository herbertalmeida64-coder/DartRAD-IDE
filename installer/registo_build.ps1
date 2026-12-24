# Registo de um build que pode ser publicado (m3-lancamento-14, decisao do Lider de 18/12/2026).
# Carrega-se com ". installer\registo_build.ps1".
#
#  Save-ListaEntrada  escreve a lista completa de uma pasta de entrada (a Release, o LaLa, a loja), ANTES de
#                     o ISCC comprimir: caminho relativo, bytes e SHA-256 de cada ficheiro, por ordem.
#  Test-RegistoBuild  confere que a pasta do registo tem as listas, o registo inteiro do compilar_setup e do
#                     ISCC, e o registo.txt com o SHA-256 do setup que saiu (e que bate com ele).
#
#  Get-PastaRegistos  a pasta do registo quando nao se da -Registos (m3-lancamento-21): a da saidas-portao da
#                     pasta PRINCIPAL do projeto, tambem quando se compila numa worktree (a da worktree
#                     perde-se com ela). Falha, e diz porque, se essa pasta faltar ou nao se puder escrever nela.
#
# Os registos ficam em saidas-portao\builds\<versao>+<build>\..., fora das pastas de build: a limpeza da
# regra 3 (que so apaga pastas de build) nao lhes toca, ate sair a versao seguinte.
# Texto em ASCII: o PowerShell 5.1 le um .ps1 sem BOM na pagina de codigo do sistema.

function Get-PastaRegistos {
    param(
        [Parameter(Mandatory)] [string]$Raiz,
        [Parameter(Mandatory)] [string]$Nome
    )
    $aMao = 'Da a pasta a mao com -Registos.'
    # O .git comum e o da copia principal, tambem visto de uma worktree.
    $ErrorActionPreference = 'Continue'
    $comum = "$(& git.exe -C $Raiz rev-parse --path-format=absolute --git-common-dir 2>$null)".Trim()
    $codigo = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($codigo -ne 0 -or -not $comum) { throw "Nao encontrei o repositorio principal a partir de $Raiz (git $codigo). $aMao" }
    $comum = [IO.Path]::GetFullPath($comum).TrimEnd('\')
    if ((Split-Path -Leaf $comum) -ne '.git') { throw "O repositorio $comum nao tem uma copia de trabalho principal. $aMao" }
    # <projeto>\<copia principal>\.git: a saidas-portao fica ao lado da copia principal.
    $projeto = Split-Path -Parent (Split-Path -Parent $comum)
    if (-not $projeto) { throw "A copia principal de $comum esta na raiz do disco. $aMao" }
    $saidas = Join-Path $projeto 'saidas-portao'
    if (-not (Test-Path -LiteralPath $saidas -PathType Container)) { throw "Nao existe a pasta principal dos registos, $saidas. $aMao" }
    $builds = Join-Path $saidas 'builds'
    $prova = Join-Path $builds ('.prova-' + [guid]::NewGuid().ToString('N'))
    try {
        [void][IO.Directory]::CreateDirectory($builds)
        [IO.File]::WriteAllText($prova, 'prova de escrita')
        [IO.File]::Delete($prova)
    } catch { throw "Nao consigo escrever em ${builds}: $($_.Exception.Message) $aMao" }
    Join-Path $builds $Nome
}

function Save-ListaEntrada {
    param(
        [Parameter(Mandatory)] [string]$Pasta,
        [Parameter(Mandatory)] [string]$Csv
    )
    if (-not (Test-Path -LiteralPath $Pasta -PathType Container)) { throw "A pasta de entrada nao existe: $Pasta" }
    $base = (Resolve-Path -LiteralPath $Pasta).ProviderPath.TrimEnd('\')
    $ficheiros = @(Get-ChildItem -LiteralPath $base -Recurse -Force -File |
            Sort-Object { $_.FullName.Substring($base.Length + 1) } -Culture '')
    if ($ficheiros.Count -eq 0) { throw "A pasta de entrada esta vazia: $Pasta" }
    $linhas = New-Object System.Collections.Generic.List[string]
    $linhas.Add('"Ficheiro","Bytes","Sha256"')
    foreach ($f in $ficheiros) {
        $rel = $f.FullName.Substring($base.Length + 1)
        $sha = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.ToLower()
        $linhas.Add('"' + $rel.Replace('"', '""') + '","' + $f.Length + '","' + $sha + '"')
    }
    $pai = Split-Path -Parent $Csv
    if ($pai -and -not (Test-Path -LiteralPath $pai)) { New-Item -ItemType Directory -Path $pai | Out-Null }
    # UTF-8 sem BOM: a primeira linha fica exatamente o cabecalho.
    [IO.File]::WriteAllLines($Csv, $linhas, (New-Object Text.UTF8Encoding $false))
    $ficheiros.Count
}

function Test-RegistoBuild {
    param(
        [Parameter(Mandatory)] [string]$Pasta,
        [Parameter(Mandatory)] [string]$Setup
    )
    foreach ($nome in 'lista-release.csv', 'lista-lala.csv', 'compilar_setup.log', 'iscc.log', 'registo.txt') {
        $f = Join-Path $Pasta $nome
        if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { throw "Falta $nome no registo do build ($Pasta)." }
        if ((Get-Item -LiteralPath $f).Length -eq 0) { throw "$nome esta vazio no registo do build ($Pasta)." }
    }
    if (-not (Test-Path -LiteralPath $Setup -PathType Leaf)) { throw "O setup nao existe: $Setup" }
    $linha = @(Get-Content -LiteralPath (Join-Path $Pasta 'registo.txt') | Where-Object { $_ -like 'setup_sha256=*' })
    if ($linha.Count -ne 1) { throw 'O registo.txt tem de ter uma (e so uma) linha setup_sha256=.' }
    $noRegisto = $linha[0].Substring('setup_sha256='.Length).Trim().ToLower()
    $real = (Get-FileHash -LiteralPath $Setup -Algorithm SHA256).Hash.ToLower()
    if ($noRegisto -ne $real) { throw "O SHA-256 do setup no registo ($noRegisto) nao bate com o do Output ($real)." }
}
