# Prepara as bibliotecas do LaLa que vão no setup, com os índices já feitos.
#
#   powershell -ExecutionPolicy Bypass -File installer\preparar_biblioteca.ps1
#
# 1. Monta installer\biblioteca\dartrad (manual + referência + runtime) com tool\montar_biblioteca.dart.
# 2. Indexa "DartRAD Studio" e "Flutter e Dart" com o rag.py do Jarvis num perfil À PARTE
#    (OPENJARVIS_HOME = installer\biblioteca\perfil): o ~\.openjarvis do utilizador não é tocado.
#    O índice da "Flutter e Dart" que já existir no perfil do utilizador é aproveitado (só se
#    indexa o que mudou), para não recalcular 7700 trechos.
# 3. Deixa os .sqlite em installer\biblioteca\rag, prontos para o setup copiar para o
#    %USERPROFILE%\.openjarvis\rag de quem instala.
#
# O índice é portável porque o rag.py guarda caminhos relativos e reconhece os ficheiros pelo
# sha256: no outro PC a biblioteca tem de ter o MESMO nome, os MESMOS ficheiros e o modelo de
# embeddings qwen3-embedding:0.6b no Ollama (sem ele, a pesquisa funciona só por palavras).
param(
    [string]$Jarvis = 'C:\Projetos\DartRAD Studio\LaLa',
    [string]$FlutterDart = (Join-Path $env:USERPROFILE '.openjarvis\acervo\flutter-dart')
)
$ErrorActionPreference = 'Stop'
$raiz = Split-Path -Parent $PSScriptRoot
$bib = Join-Path $PSScriptRoot 'biblioteca'
$perfil = Join-Path $bib 'perfil'
$python = Join-Path $Jarvis 'OpenJarvis\.venv\Scripts\python.exe'
$gui = Join-Path $Jarvis 'gui'
if (-not (Test-Path $python)) { throw "Não encontrei o Python do Jarvis em $python" }

Write-Host '1/3 A montar a biblioteca DartRAD Studio...'
$env:Path = "$env:USERPROFILE\flutter\bin;$env:Path"
Push-Location $raiz
try { dart run tool/montar_biblioteca.dart (Join-Path $bib 'dartrad') } finally { Pop-Location }

Write-Host '2/3 A indexar num perfil à parte...'
New-Item -ItemType Directory -Force (Join-Path $perfil 'rag') | Out-Null
$projetos = [ordered]@{
    projetos = @(
        [ordered]@{ nome = 'DartRAD Studio'; caminho = (Join-Path $bib 'dartrad') },
        [ordered]@{ nome = 'Flutter e Dart'; caminho = $FlutterDart }
    )
    raizes   = @($bib, (Split-Path -Parent $FlutterDart))
    ativo    = ''
}
[IO.File]::WriteAllText((Join-Path $perfil 'projetos.json'), ($projetos | ConvertTo-Json -Depth 5), (New-Object Text.UTF8Encoding $false))
# Aproveita o índice da "Flutter e Dart" do utilizador (cópia: o original fica igual).
$fdUser = Join-Path $env:USERPROFILE '.openjarvis\rag\flutter-e-dart.sqlite'
$fdHere = Join-Path $perfil 'rag\flutter-e-dart.sqlite'
if ((Test-Path $fdUser) -and -not (Test-Path $fdHere)) { Copy-Item $fdUser $fdHere }
# O índice da DartRAD Studio é sempre refeito do zero (a biblioteca acabou de ser montada).
Remove-Item (Join-Path $perfil 'rag\dartrad-studio.sqlite') -ErrorAction SilentlyContinue
# A configuração do Jarvis (modelo de embeddings) vem do perfil do utilizador.
foreach ($f in @('rag.json')) {
    $src = Join-Path $env:USERPROFILE ".openjarvis\$f"
    if (Test-Path $src) { Copy-Item $src (Join-Path $perfil $f) -Force }
}
$env:OPENJARVIS_HOME = $perfil
$env:PYTHONIOENCODING = 'utf-8'
& $python -u (Join-Path $raiz 'tool\jarvis_indexar.py') $gui 'DartRAD Studio' 'Flutter e Dart'
if ($LASTEXITCODE -ne 0) { throw 'A indexação falhou.' }
Remove-Item Env:OPENJARVIS_HOME
# m3-lancamento-21: o rag.py engole um erro do Ollama a meio e sai com 0; um índice incompleto pára aqui.
& $python -I (Join-Path $PSScriptRoot 'conferir_indice.py') (Join-Path $perfil 'rag\dartrad-studio.sqlite') $fdHere
if ($LASTEXITCODE -ne 0) { throw "Um índice ficou incompleto (código $LASTEXITCODE): vê se o Ollama está a correr com o modelo de embeddings e repete." }

Write-Host '3/3 A juntar os índices...'
$rag = Join-Path $bib 'rag'
New-Item -ItemType Directory -Force $rag | Out-Null
Copy-Item (Join-Path $perfil 'rag\dartrad-studio.sqlite'), $fdHere $rag -Force
Get-ChildItem $rag | Format-Table Name, @{ n = 'MB'; e = { [math]::Round($_.Length / 1MB, 1) } }

# 4. lala-1-1-3: o pacote à parte (installer\biblioteca\pacote) que o setup copia e o
#    atualizar_biblioteca.ps1 instala. Cada acervo leva um BIBLIOTECA.json com a versão (a data de
#    hoje, AAAA.MM.DD), a origem "dartrad-setup" (só estas pastas o setup substitui) e as fontes,
#    tiradas de FONTES_DA_BIBLIOTECA.json (as datas que o teste dos 60 dias confere).
Write-Host '4/4 A montar o pacote das bibliotecas...'
$pacote = Join-Path $bib 'pacote'
if (Test-Path $pacote) { Remove-Item $pacote -Recurse -Force }
$fontes = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'FONTES_DA_BIBLIOTECA.json')) | ConvertFrom-Json
$hoje = Get-Date
$versao = $hoje.ToString('yyyy.MM.dd')
$feita = $hoje.ToString('yyyy-MM-dd')
$acervos = @(
    @{ pasta = 'dartrad'; nome = 'DartRAD Studio'; indice = 'dartrad-studio.sqlite'; de = (Join-Path $bib 'dartrad')
       fontes = @(@{ repo = 'DartRAD Studio (manual, componentes, runtime)'; commit = ''; data = $feita }) },
    @{ pasta = 'flutter-dart'; nome = 'Flutter e Dart'; indice = 'flutter-e-dart.sqlite'; de = $FlutterDart
       fontes = @($fontes.fontes) }
)
foreach ($a in $acervos) {
    $destino = Join-Path $pacote "acervo\$($a.pasta)"
    New-Item -ItemType Directory -Force $destino | Out-Null
    robocopy $a.de $destino /E /XD .git /NFL /NDL /NJH /NJS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "A cópia de $($a.de) falhou (robocopy $LASTEXITCODE)." }
    $info = [ordered]@{
        nome = $a.nome; origem = 'dartrad-setup'; versao = $versao; feita_em = $feita
        flutter = $fontes.flutter; indice = $a.indice
        sha256_indice = (Get-FileHash (Join-Path $rag $a.indice) -Algorithm SHA256).Hash.ToLower()
        fontes = $a.fontes
    }
    [IO.File]::WriteAllText((Join-Path $destino 'BIBLIOTECA.json'), ($info | ConvertTo-Json -Depth 5), (New-Object Text.UTF8Encoding $false))
}
New-Item -ItemType Directory -Force (Join-Path $pacote 'rag') | Out-Null
Copy-Item (Join-Path $rag '*.sqlite') (Join-Path $pacote 'rag') -Force
Write-Host "Pacote das bibliotecas: $pacote (versão $versao)"

# 5. Portão do texto escondido para a IA (segurança de IA, 11/12): o que vai no pacote chega ao LaLa
#    como trechos de documentação. Caracteres TAG ou frases de injeção param a preparação (e com ela o
#    compilar_setup.ps1, antes do ISCC); bidi e largura zero ficam como avisos no relatório.
Write-Host '5/5 Portão do texto escondido...'
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'portao_texto_invisivel.ps1') `
    -Pasta (Join-Path $pacote 'acervo') -Python $python -Relatorio (Join-Path $bib 'texto_invisivel.json')
if ($LASTEXITCODE -ne 0) { throw "O portão do texto escondido fechou (código $LASTEXITCODE): ver $(Join-Path $bib 'texto_invisivel.json')." }
