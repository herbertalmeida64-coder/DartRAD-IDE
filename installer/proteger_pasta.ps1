# Limita o acesso à pasta de instalação: só a conta que instala, o SYSTEM e os Administradores.
#
# Usado pelo setup do DartRAD Studio antes de copiar qualquer ficheiro. Sem isto, uma pasta criada
# sem administrador na raiz do disco (C:\VBC SoftSuite) herda da raiz "Utilizadores Autenticados:
# Modificar": qualquer conta do PC poderia trocar o exe, as DLL, o Flutter ou o Git (que ficam no
# PATH) por programas dela.
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File proteger_pasta.ps1 -Pasta <pasta> [-Saida <txt>] [-SoVerificar] [-InstalacaoCompleta]
#
# Códigos de saída:
#   0 = pasta protegida (ou, com -SoVerificar, o dono é aceitável);
#   2 = a pasta já existe e o dono é outra conta: não se mexe em nada (em -Saida fica o SID do dono);
#   1 = falhou (em -Saida fica o motivo).
# Os grupos identificam-se pelo SID, nunca pelo nome, que muda com a língua do Windows. O icacls
# corre sempre com /L (nunca segue ligações) e o resultado é conferido ficheiro a ficheiro.
#
# m3-lancamento-25: uma ligação (junction ou link) dentro da pasta recusa-se ANTES de mudar seja o que for, e volta a
# procurar-se no fim (uma subpasta que esta conta não lia só então se vê). O atalho «já protegida» só vale com
# -InstalacaoCompleta, que o setup dá quando a chave de desinstalação aponta para a mesma pasta: uma corrida recusada
# ou cortada a meio deixa a raiz protegida, e isso não prova o que está lá dentro.
param(
    [Parameter(Mandatory)] [string]$Pasta,
    [string]$Saida = '',
    [switch]$SoVerificar,
    [switch]$InstalacaoCompleta
)

$ErrorActionPreference = 'Stop'
$icacls = "$env:SystemRoot\System32\icacls.exe"

function Terminar([int]$Codigo, [string]$Texto) {
    # UTF-8 sem BOM (o do PowerShell 5.1 leva BOM): o setup lê os bytes e passa-os pelo UTF8Decode,
    # e assim o log do setup tem os acentos certos ("já protegida").
    if ($Saida) { [IO.File]::WriteAllText($Saida, $Texto, (New-Object Text.UTF8Encoding($false))) }
    Write-Output $Texto
    exit $Codigo
}

function E-Ligacao([string]$Caminho) {
    return ([IO.File]::GetAttributes($Caminho) -band [IO.FileAttributes]::ReparsePoint) -ne 0
}

# A primeira ligação dentro da pasta, sem entrar em nenhuma, ou $null.
# O dir sai com 0 quando encontra alguma e com 1 ("File Not Found") quando não há nenhuma.
function Find-Ligacao([string]$Raiz) {
    $ligacoes = & cmd.exe /d /c "dir /AL /S /B `"$Raiz`" 2>nul"
    if ($LASTEXITCODE -eq 0 -and $ligacoes) { return @($ligacoes)[0] }
    return $null
}

try {
    $eu = [Security.Principal.WindowsIdentity]::GetCurrent().User
    $sistema = New-Object Security.Principal.SecurityIdentifier 'S-1-5-18'
    $admins = New-Object Security.Principal.SecurityIdentifier 'S-1-5-32-544'
    $aceites = @($eu.Value, $sistema.Value, $admins.Value)
    # Siglas do SDDL para os mesmos SID.
    $siglas = @{ 'SY' = $sistema.Value; 'BA' = $admins.Value }

    $cheia = [IO.Path]::GetFullPath($Pasta).TrimEnd('\')
    if ($cheia -eq [IO.Path]::GetPathRoot($cheia).TrimEnd('\')) { Terminar 1 "recusa proteger a raiz de um disco: $cheia" }

    if (Test-Path -LiteralPath $cheia) {
        if (-not (Test-Path -LiteralPath $cheia -PathType Container)) { Terminar 1 "nao e uma pasta: $cheia" }
        # Uma ligação (junction ou link simbólico) apontaria a proteção para outro sítio.
        if (E-Ligacao $cheia) { Terminar 1 "e uma ligacao (junction ou link), nao uma pasta: $cheia" }
        $dono = (Get-Acl -LiteralPath $cheia).GetOwner([Security.Principal.SecurityIdentifier]).Value
        if ($aceites -notcontains $dono) { Terminar 2 $dono }
        if ($SoVerificar) { Terminar 0 "dono aceite: $dono" }
        # Já protegida (reinstalar por cima de uma nossa completa): confere só a raiz e sai, sem repor ficheiro a ficheiro
        # (eram 55 s em 23 596 ficheiros, verificação E8 de 08/12).
        $acl = Get-Acl -LiteralPath $cheia
        $regras = @($acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier]))
        $alheias = @($regras | Where-Object { $aceites -notcontains $_.IdentityReference.Value })
        $total = [Security.AccessControl.FileSystemRights]::FullControl
        $minha = @($regras | Where-Object { $_.IdentityReference.Value -eq $eu.Value -and
            $_.AccessControlType -eq 'Allow' -and -not $_.IsInherited -and
            ($_.FileSystemRights -band $total) -eq $total -and ([int]$_.InheritanceFlags -band 3) -eq 3 })
        if ($InstalacaoCompleta -and $dono -eq $eu.Value -and $acl.AreAccessRulesProtected -and $alheias.Count -eq 0 -and $minha.Count -gt 0) {
            Terminar 0 "já protegida: $cheia (raiz conferida)"
        }
        $ligacao = Find-Ligacao $cheia
        if ($ligacao) { Terminar 1 "ha uma ligacao (junction ou link) dentro da pasta, nada foi mudado: $ligacao" }
    } else {
        if ($SoVerificar) { Terminar 0 'a pasta ainda nao existe' }
        # Nasce já protegida: não há um instante em que herde as permissões da pasta-mãe.
        $seg = New-Object Security.AccessControl.DirectorySecurity
        $seg.SetAccessRuleProtection($true, $false)
        foreach ($sid in @($eu, $sistema, $admins)) {
            $seg.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule($sid, 'FullControl',
                'ContainerInherit, ObjectInherit', 'None', 'Allow')))
        }
        [IO.Directory]::CreateDirectory($cheia, $seg) | Out-Null
    }

    & $icacls $cheia /inheritance:r /grant:r "*$($eu.Value):(OI)(CI)F" '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-544:(OI)(CI)F' /L /Q | Out-Null
    if ($LASTEXITCODE -ne 0) { Terminar 1 "icacls /inheritance:r saiu com $LASTEXITCODE" }
    if (E-Ligacao $cheia) { Terminar 1 "a pasta passou a ser uma ligacao durante a protecao: $cheia" }

    # O que já lá estava (uma 0.5.x instalada por cima) passa a herdar só da pasta protegida e a ser
    # desta conta: um ficheiro de outra conta continuaria a poder mudar as permissões dele.
    if (Get-ChildItem -LiteralPath $cheia -Force | Select-Object -First 1) {
        & $icacls (Join-Path $cheia '*') /reset /T /C /L /Q | Out-Null
        if ($LASTEXITCODE -ne 0) { Terminar 1 "icacls /reset saiu com $LASTEXITCODE" }
    }
    & $icacls $cheia /setowner "*$($eu.Value)" /T /C /L /Q | Out-Null
    if ($LASTEXITCODE -ne 0) { Terminar 1 "icacls /setowner saiu com $LASTEXITCODE" }

    # Confirma o resultado, ficheiro a ficheiro, em SDDL (não depende da língua do Windows).
    $sddl = Join-Path $env:TEMP ("dartrad_acl_" + [Guid]::NewGuid().ToString('N') + '.txt')
    & $icacls $cheia /save $sddl /T /C /L /Q | Out-Null
    if ($LASTEXITCODE -ne 0) { Terminar 1 "icacls /save saiu com $LASTEXITCODE" }
    $linhas = [IO.File]::ReadAllLines($sddl, [Text.Encoding]::Unicode)
    Remove-Item -LiteralPath $sddl -Force
    for ($i = 0; $i + 1 -lt $linhas.Count; $i += 2) {
        $nome = $linhas[$i]; $d = $linhas[$i + 1]
        $topo = $i -eq 0
        # O /save só traz a DACL; o dono de cada item ficou garantido pelo /setowner /T acima
        # (sai com erro se falhar num só item) e o da pasta é conferido a seguir.
        $dacl = ($d -split 'D:', 2)[1]
        if ($null -eq $dacl) { Terminar 1 "sem DACL: $nome" }
        if ($topo -and $dacl -notmatch '^P') { Terminar 1 'a heranca continua ligada na pasta' }
        if (-not $topo -and $dacl -match '^P') { Terminar 1 "a heranca esta desligada em $nome" }
        foreach ($ace in [regex]::Matches($dacl, '\(([^)]*)\)')) {
            $partes = $ace.Groups[1].Value -split ';'
            $sid = $partes[5]; if ($siglas.ContainsKey($sid)) { $sid = $siglas[$sid] }
            if ($aceites -notcontains $sid) { Terminar 1 "permissao para $sid em $nome" }
            if (-not $topo -and $partes[1] -notmatch 'ID') { Terminar 1 "permissao propria (nao herdada) em $nome" }
        }
    }
    $donoFinal = (Get-Acl -LiteralPath $cheia).GetOwner([Security.Principal.SecurityIdentifier]).Value
    if ($donoFinal -ne $eu.Value) { Terminar 1 "o dono da pasta ficou $donoFinal" }
    # Nenhuma ligação lá dentro (o icacls /L não a segue; o setup não as cria).
    $ligacao = Find-Ligacao $cheia
    if ($ligacao) { Terminar 1 "ha uma ligacao (junction ou link) dentro da pasta: $ligacao" }
    Terminar 0 "protegida: $cheia ($([int]($linhas.Count / 2)) itens conferidos)"
} catch {
    Terminar 1 $_.Exception.Message
}
