# Portão do texto escondido para a IA (LOW da segurança de IA, 11/12): antes de o pacote das
# bibliotecas do LaLa ir para o setup, o installer\texto_invisivel.py (cópia do
# tools\ai-security\scripts, SHA-256 84b0486d…4cf4, com as correções da Segurança de 11/12:
# SHA-256 be0f9e0f…f8a0) lê os textos e este guião decide. O compilar_setup.ps1 corre-o sempre antes
# do ISCC (também com -SemBiblioteca); o preparar_biblioteca.ps1 corre-o no fim do pacote.
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File installer\portao_texto_invisivel.ps1 -Pasta <pasta> [-Python <python.exe>]
#
# Para (código 3) com caracteres TAG (texto ASCII invisível) ou com frases de injeção de prompt: um
# trecho assim chegaria ao LaLa como instrução. Os controlos bidi e os de largura zero só se
# listam (avisos): os 70 bidi conhecidos são títulos de PRs nos changelogs do Flutter e o exemplo
# "Trojan Source" do blog do Dart (relatório de 11/12). O relatório completo fica em -Relatorio.
# Códigos: 0 limpo (ou só avisos), 3 achados graves, 2 o portão não pôde correr.
param(
    [Parameter(Mandatory)] [string]$Pasta,
    [string]$Python = 'python',
    [string]$Relatorio = (Join-Path $env:TEMP 'dartrad_texto_invisivel.json')
)
$ErrorActionPreference = 'Stop'
$guiao = Join-Path $PSScriptRoot 'texto_invisivel.py'
if (-not (Test-Path -LiteralPath $Pasta -PathType Container)) { Write-Host "Portão: a pasta $Pasta não existe."; exit 2 }
if (Test-Path -LiteralPath $Relatorio) { Remove-Item -LiteralPath $Relatorio -Force }
$env:PYTHONIOENCODING = 'utf-8'
# -I: o Python não carrega nada da pasta atual nem do PYTHONPATH (lê textos de fora).
& $Python -I $guiao $Relatorio $Pasta
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $Relatorio)) {
    Write-Host "Portão: o texto_invisivel.py falhou (código $LASTEXITCODE)."
    exit 2
}
$r = [IO.File]::ReadAllText($Relatorio, [Text.Encoding]::UTF8) | ConvertFrom-Json
if ([int]$r.ficheiros_lidos -lt 1) { Write-Host 'Portão: nenhum ficheiro lido (alvo vazio ou errado).'; exit 2 }
$graves = @($r.achados | Where-Object { $_.tipo -in @('tag', 'frase') })
$avisos = @($r.achados | Where-Object { $_.tipo -in @('bidi', 'largura-zero') })
Write-Host ("Portão do texto escondido: {0} ficheiros lidos; {1} graves (tag, frase), {2} avisos (bidi, largura zero). Relatório: {3}" -f `
    $r.ficheiros_lidos, $graves.Count, $avisos.Count, $Relatorio)
if ($graves.Count -gt 0) {
    $graves | Select-Object -First 20 | ForEach-Object { Write-Host ("  {0} {1}:{2}  {3}" -f $_.tipo, $_.ficheiro, $_.linha, $_.amostra) }
    Write-Host 'Portão FECHADO: tira estes trechos da biblioteca (ou confirma-os com a Segurança) antes de compilar o setup.'
    exit 3
}
exit 0
