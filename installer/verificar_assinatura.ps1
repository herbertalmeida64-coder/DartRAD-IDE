# Confirma que um ficheiro tem uma assinatura Authenticode válida e da Microsoft.
#
# Usado pelo setup do DartRAD Studio antes de executar o instalador das ferramentas C++ do Visual
# Studio (vs_BuildTools.exe), que não pode ter SHA-256 fixo porque a Microsoft o muda sem aviso.
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File verificar_assinatura.ps1 -Ficheiro <exe> [-Saida <txt>]
#
# Código de saída: 0 = assinatura válida e da Microsoft; 1 = recusado.
# Em -Saida (e no ecrã) fica uma linha com o que viu, por exemplo:
#   Valid; CN=Microsoft Corporation, O=Microsoft Corporation, L=Redmond, S=Washington, C=US
#   NotSigned
#   Valid; CN=Outra Empresa, O=Outra Empresa (not Microsoft)
#
# "Válida" quer dizer: o ficheiro não foi alterado depois de assinado e o certificado vem de uma
# autoridade em que este Windows confia. "Da Microsoft": o assinante E quem emitiu o certificado
# têm O=Microsoft Corporation.
param(
    [Parameter(Mandatory)] [string]$Ficheiro,
    [string]$Saida = ''
)
$ok = $false
try {
    $a = Get-AuthenticodeSignature -LiteralPath $Ficheiro -ErrorAction Stop
    $linha = [string]$a.Status
    if ($a.SignerCertificate) {
        $linha += '; ' + $a.SignerCertificate.Subject
        $daMicrosoft = '(^|,\s*)O=Microsoft Corporation(,|$)'
        if ($a.Status -eq 'Valid') {
            if (($a.SignerCertificate.Subject -match $daMicrosoft) -and ($a.SignerCertificate.Issuer -match $daMicrosoft)) {
                $ok = $true
            } else {
                $linha += ' (not Microsoft)'
            }
        }
    }
} catch {
    $linha = 'Error: ' + $_.Exception.Message
}
if ($Saida) { [IO.File]::WriteAllText($Saida, $linha, [Text.Encoding]::ASCII) }
Write-Output $linha
if ($ok) { exit 0 } else { exit 1 }
