# gerar_lista_ide_12x.ps1 - m3-lancamento-9 (Segurança, 18/12): a lista EXATA dos ficheiros que o setup da
# 1.2.x instalava em {app}, gerada (nunca escrita à mão) dos [Files] da release/1.2.3:
#   - Source "{#Release}\*" -> DestDir "{app}" (recursivo): os ficheiros da pasta Release da 1.2.3, lidos do
#     MSIX da mesma build (a mesma pasta Release; tiram-se os ficheiros que só o MSIX tem);
#   - as linhas Source ... DestDir "{app}" com DestName: os nomes desse DestName.
# Escreve installer\lista_ide_12x.txt (um nome relativo por linha) e installer\lista_ide_12x.iss (as duas
# funções do [Code]). O teste setup_pasta_nome_test confere que as duas coisas batem certo.
param(
    [Parameter(Mandatory)] [string]$Msix,                 # o DartRAD_IDE_1.2.3.0.msix da build da release/1.2.3
    [string]$Ref = 'cand/release-1.2.3-d8-build',          # o ramo/commit da release/1.2.3 de onde vêm os [Files]
    [string]$Repo = ''
)
$ErrorActionPreference = 'Stop'
$aqui = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $Repo) { $Repo = Split-Path $aqui -Parent }
Add-Type -AssemblyName System.IO.Compression.FileSystem

$iss = git -C $Repo show "${Ref}:installer/DartRAD.iss"
if ($LASTEXITCODE -ne 0) { throw "não li o DartRAD.iss de $Ref" }
$release = $iss | Where-Object { $_ -match '^Source: "\{#Release\}\\\*"; DestDir: "\{app\}"' }
if (-not $release) { throw 'o [Files] não tem a linha {#Release}\* -> {app}' }
$destNames = $iss | Where-Object { $_ -match '^Source: .*DestDir: "\{app\}".*DestName: "([^"]+)"' } |
    ForEach-Object { [regex]::Match($_, 'DestName: "([^"]+)"').Groups[1].Value }

$soMsix = '^(Assets/|AppxManifest\.xml$|AppxBlockMap\.xml$|AppxSignature\.p7x$|\[Content_Types\]\.xml$)'
$z = [IO.Compression.ZipFile]::OpenRead($Msix)
try {
    $doRelease = $z.Entries | ForEach-Object { $_.FullName } | Where-Object { $_ -notmatch $soMsix } |
        ForEach-Object { [Uri]::UnescapeDataString($_) -replace '/', '\' }
} finally { $z.Dispose() }

$ficheiros = @($doRelease) + @($destNames) | Sort-Object -Unique
foreach ($f in $ficheiros) {
    if ($f -match '\.\.|\*|\?|^\\|:|''') { throw "nome não permitido: $f" }
}
$pastas = $ficheiros | ForEach-Object { Split-Path $_ -Parent } | Where-Object { $_ } |
    ForEach-Object { $p = $_; while ($p) { $p; $p = Split-Path $p -Parent } } |
    Sort-Object -Unique | Sort-Object { ($_ -split '\\').Count } -Descending

$cab = "Gerado por tool\gerar_lista_ide_12x.ps1 de $Ref ($(git -C $Repo rev-parse --short $Ref)) e $(Split-Path $Msix -Leaf); não editar à mão."
$utf8 = New-Object Text.UTF8Encoding($false)
[IO.File]::WriteAllLines((Join-Path (Join-Path $Repo 'installer') 'lista_ide_12x.txt'), [string[]]$ficheiros, $utf8)

$sb = New-Object Text.StringBuilder
[void]$sb.AppendLine("{ $cab }")
[void]$sb.AppendLine('function FicheirosIde12x: TArrayOfString;')
[void]$sb.AppendLine('begin')
[void]$sb.AppendLine("  SetArrayLength(Result, $($ficheiros.Count));")
for ($i = 0; $i -lt $ficheiros.Count; $i++) { [void]$sb.AppendLine("  Result[$i] := '$($ficheiros[$i])';") }
[void]$sb.AppendLine('end;')
[void]$sb.AppendLine('')
[void]$sb.AppendLine('{ As pastas desses ficheiros, das mais fundas para cima. }')
[void]$sb.AppendLine('function PastasIde12x: TArrayOfString;')
[void]$sb.AppendLine('begin')
[void]$sb.AppendLine("  SetArrayLength(Result, $($pastas.Count));")
for ($i = 0; $i -lt $pastas.Count; $i++) { [void]$sb.AppendLine("  Result[$i] := '$($pastas[$i])';") }
[void]$sb.AppendLine('end;')
[IO.File]::WriteAllText((Join-Path (Join-Path $Repo 'installer') 'lista_ide_12x.iss'), $sb.ToString(), (New-Object Text.UTF8Encoding($true)))
"FEITO: $($ficheiros.Count) ficheiros, $($pastas.Count) pastas"
