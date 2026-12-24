# Regista as bibliotecas do assistente ("DartRAD Studio" e "Flutter e Dart") no projetos.json do LaLa do IDE.
# Corre no fim da instalação do componente LaLa.
#
#   registar_biblioteca.ps1 -Acervo <Suite\LaLa\acervo> -Perfil <%LOCALAPPDATA%\DartRAD\lala>
#
# lala-ide-1-3-3: o perfil é o próprio do IDE, isolado do ~\.openjarvis do LaLa completo. Por isso o
# projetos.json dele tem SÓ estas duas bibliotecas e as raízes são só o acervo: é reescrito sempre igual
# (outras entradas, de mão ou de uma versão antiga, saem). O nome tem de ser exatamente este: os índices
# já feitos (.sqlite) chamam-se pelo nome.
# Falha fechado (condição da Segurança): sem -Perfil, com um caminho relativo ou de rede, numa ligação
# (junção) ou no ~\.openjarvis do utilizador, sai com erro sem escrever nada. Não lê o OPENJARVIS_HOME.
# Sem [Parameter(Mandatory)]: com o setup escondido (runhidden) o PowerShell ficava à espera da resposta.
# -Registo: um ficheiro onde fica uma linha por corrida (OK, ou RECUSADO com a razão). Com o setup escondido
# o erro não se via (Segurança, delta-seg1); a VM e o suporte leem-no. Só um caminho local absoluto; recomeça
# acima de 256 KB.
param(
    [string]$Acervo = '',
    [string]$Perfil = '',
    [string]$Registo = ''
)

$ErrorActionPreference = 'Stop'

function Test-CaminhoLocal([string]$caminho) {
    # Absoluto com letra de unidade (C:\...), nunca \\servidor\... nem relativo.
    return $caminho -match '^[A-Za-z]:\\' -and -not $caminho.StartsWith('\\')
}

function Write-Registo([string]$linha) {
    if (-not (Test-CaminhoLocal $Registo)) { return }
    try {
        $f = [IO.Path]::GetFullPath($Registo)
        New-Item -ItemType Directory -Force ([IO.Path]::GetDirectoryName($f)) | Out-Null
        if ((Test-Path -LiteralPath $f) -and (Get-Item -LiteralPath $f).Length -gt 256KB) { Remove-Item -LiteralPath $f -Force }
        $texto = "$((Get-Date).ToString('yyyy-MM-ddTHH:mm:ss')) $linha" -replace '[\r\n]+', ' '
        [IO.File]::AppendAllText($f, "$texto`r`n", (New-Object Text.UTF8Encoding $false))
    } catch {
        # O registo nunca faz falhar a instalação das bibliotecas.
    }
}

try {
if (-not (Test-CaminhoLocal $Acervo)) { throw "registar_biblioteca: -Acervo tem de ser um caminho local absoluto ($Acervo)." }
if (-not (Test-CaminhoLocal $Perfil)) { throw "registar_biblioteca: -Perfil tem de ser um caminho local absoluto ($Perfil)." }
$perfilCompleto = [IO.Path]::GetFullPath($Perfil).TrimEnd('\')
$pessoal = [IO.Path]::GetFullPath((Join-Path $env:USERPROFILE '.openjarvis')).TrimEnd('\')
if ($perfilCompleto -ieq $pessoal -or $perfilCompleto.StartsWith("$pessoal\", [StringComparison]::OrdinalIgnoreCase)) {
    throw "registar_biblioteca: o perfil do IDE nunca é o ~\.openjarvis do LaLa completo ($perfilCompleto)."
}
# Nenhuma junção ou ligação no perfil nem em nenhuma pasta acima dele que já exista (o que se escreve iria parar
# ao alvo). Os nomes curtos 8.3 já vêm expandidos pelo GetFullPath do .NET Framework (PowerShell 5.1, o do setup).
$pasta = $perfilCompleto
while ($pasta) {
    if ((Test-Path -LiteralPath $pasta) -and
        ((Get-Item -LiteralPath $pasta -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "registar_biblioteca: o perfil do IDE passa por uma junção ou ligação ($pasta); fica como está."
    }
    $pasta = [IO.Path]::GetDirectoryName($pasta)
}

$dados = [ordered]@{
    projetos = @(
        [ordered]@{ nome = 'DartRAD Studio'; caminho = (Join-Path $Acervo 'dartrad') },
        [ordered]@{ nome = 'Flutter e Dart'; caminho = (Join-Path $Acervo 'flutter-dart') }
    )
    raizes   = @($Acervo)
    ativo    = ''
}
$json = ConvertTo-Json -InputObject $dados -Depth 6
$ficheiro = Join-Path $perfilCompleto 'projetos.json'
if ((Test-Path -LiteralPath $ficheiro) -and ([IO.File]::ReadAllText($ficheiro) -ceq $json)) {
    Write-Registo "OK sem mudancas: $ficheiro"
    exit 0
}
New-Item -ItemType Directory -Force $perfilCompleto | Out-Null
[IO.File]::WriteAllText($ficheiro, $json, (New-Object Text.UTF8Encoding $false))
Write-Registo "OK escrito: $ficheiro"
exit 0
} catch {
    Write-Registo "RECUSADO $($_.Exception.Message)"
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 1
}
