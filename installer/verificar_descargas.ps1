# Confirma, SEM descarregar os ficheiros, que as descargas do setup existem e são as esperadas.
#
#   powershell -ExecutionPolicy Bypass -File installer\verificar_descargas.ps1 [-Markdown]
#
# Para cada ferramenta com endereço no topo do DartRAD.iss:
#   - um pedido HEAD: o endereço responde 200? Que tamanho anuncia? Está dentro do intervalo plausível?
#   - quando quem publica a ferramenta publica também o SHA-256 (o Flutter em releases_windows.json; o
#     GitHub no campo "digest" de cada ficheiro de um release), compara-o com o do .iss. São pedidos
#     a ficheiros JSON pequenos, não aos binários.
# O Python (python.org) não publica o SHA-256 num sítio que se leia assim: o do .iss foi calculado do
# ficheiro oficial e só se confirma na instalação. O instalador da Microsoft não tem SHA-256 (o setup
# confirma a assinatura dele).
#
# Código de saída: 0 = tudo bem; 1 = algum endereço não respondeu, tem um tamanho fora do intervalo,
# ou um SHA-256 publicado é diferente do do .iss.
param([switch]$Markdown)
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$agente = 'dartrad-setup-check'
$texto = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'DartRAD.iss'), [Text.Encoding]::UTF8)
function Definicao([string]$nome) {
    $m = [regex]::Match($texto, '(?m)^\s*#define\s+' + $nome + '\s+"([^"]*)"')
    if ($m.Success) { $m.Groups[1].Value } else { $null }
}
function Cabecalho([string]$url) {
    $r = [Net.HttpWebRequest]::Create($url)
    $r.Method = 'HEAD'; $r.UserAgent = $agente; $r.Timeout = 30000; $r.AllowAutoRedirect = $true
    try {
        $a = $r.GetResponse()
        $res = @{ Codigo = [int]$a.StatusCode; Tamanho = $a.ContentLength; Final = $a.ResponseUri.Host }
        $a.Close()
        $res
    } catch [Net.WebException] {
        $c = if ($_.Exception.Response) { [int]$_.Exception.Response.StatusCode } else { 0 }
        @{ Codigo = $c; Tamanho = -1; Final = $_.Exception.Message }
    }
}
function Json([string]$url) {
    $c = New-Object Net.WebClient
    $c.Headers['User-Agent'] = $agente
    $c.Encoding = [Text.Encoding]::UTF8
    $c.DownloadString($url) | ConvertFrom-Json
}
# O SHA-256 que quem publica anuncia para este endereço ('' se não anuncia; 'erro: ...' se não se leu).
function HashPublicado([string]$url) {
    try {
        if ($url -match '^https://storage\.googleapis\.com/flutter_infra_release/releases/(.+)$') {
            $caminho = $Matches[1]
            $lista = Json 'https://storage.googleapis.com/flutter_infra_release/releases/releases_windows.json'
            $r = $lista.releases | Where-Object { $_.archive -eq $caminho } | Select-Object -First 1
            if ($r) { return $r.sha256 } else { return 'erro: não está em releases_windows.json' }
        }
        if ($url -match '^https://github\.com/([^/]+)/([^/]+)/releases/download/([^/]+)/([^/]+)$') {
            $rel = Json "https://api.github.com/repos/$($Matches[1])/$($Matches[2])/releases/tags/$($Matches[3])"
            $f = $rel.assets | Where-Object { $_.name -eq $Matches[4] } | Select-Object -First 1
            if (-not $f) { return 'erro: o release não tem esse ficheiro' }
            if ($f.digest -like 'sha256:*') { return $f.digest.Substring(7) }
            return ''
        }
    } catch { return 'erro: ' + $_.Exception.Message }
    ''
}

# Nome, prefixo dos #define, e o intervalo de tamanho plausível em MB.
$ferramentas = @(
    @{ Nome = 'Flutter SDK'; Def = 'Flutter'; Min = 1200; Max = 2600 },
    @{ Nome = 'Git portátil (MinGit)'; Def = 'Git'; Min = 25; Max = 90 },
    @{ Nome = 'Python'; Def = 'Python'; Min = 20; Max = 40 },
    @{ Nome = 'uv'; Def = 'Uv'; Min = 10; Max = 45 },
    @{ Nome = 'Ollama'; Def = 'Ollama'; Min = 400; Max = 2500 },
    @{ Nome = 'VS Build Tools (bootstrapper)'; Def = 'VS'; Min = 1; Max = 15 }
)
$mau = $false
$linhas = foreach ($f in $ferramentas) {
    $url = Definicao ($f.Def + 'Url')
    $versao = Definicao ($f.Def + 'Version')
    $sha = Definicao ($f.Def + 'Sha')
    $h = Cabecalho $url
    $mb = if ($h.Tamanho -gt 0) { [math]::Round($h.Tamanho / 1MB, 1) } else { $null }
    $estado = @()
    if ($h.Codigo -ne 200) { $estado += "NÃO RESPONDE ($($h.Codigo) $($h.Final))"; $mau = $true }
    elseif ($null -eq $mb) { $estado += 'sem tamanho anunciado' }
    elseif (($mb -lt $f.Min) -or ($mb -gt $f.Max)) { $estado += "TAMANHO FORA DE $($f.Min)-$($f.Max) MB"; $mau = $true }
    else { $estado += 'tamanho plausível' }
    $hash = 'sem SHA-256 (assinatura)'
    if ($sha) {
        $pub = HashPublicado $url
        if ($pub -eq '') { $hash = 'não publicado; só na instalação' }
        elseif ($pub -like 'erro:*') { $hash = $pub }
        elseif ($pub -ieq $sha) { $hash = 'igual ao publicado' }
        else { $hash = "DIFERENTE do publicado ($pub)"; $mau = $true }
    }
    [pscustomobject]@{
        Ferramenta = $f.Nome
        Versao     = if ($versao) { $versao } else { '(a mais recente)' }
        HTTP       = $h.Codigo
        MB         = $mb
        Bytes      = if ($h.Tamanho -gt 0) { $h.Tamanho } else { $null }
        Servidor   = if ($h.Codigo -eq 200) { $h.Final } else { '' }
        Estado     = $estado -join '; '
        SHA256     = $hash
    }
}
if ($Markdown) {
    '| Ferramenta | Versão | HTTP | Tamanho anunciado | Servidor final | Estado | SHA-256 do .iss |'
    '|---|---|---:|---:|---|---|---|'
    foreach ($l in $linhas) {
        "| $($l.Ferramenta) | $($l.Versao) | $($l.HTTP) | $($l.MB) MB ($($l.Bytes) bytes) | $($l.Servidor) | $($l.Estado) | $($l.SHA256) |"
    }
} else {
    $linhas | Format-Table Ferramenta, Versao, HTTP, MB, Estado, SHA256 -AutoSize -Wrap
}
if ($mau) { Write-Host 'Há problemas: ver a coluna Estado e a do SHA-256.' -ForegroundColor Red; exit 1 }
Write-Host 'Todas as descargas respondem e têm um tamanho plausível.' -ForegroundColor Green
