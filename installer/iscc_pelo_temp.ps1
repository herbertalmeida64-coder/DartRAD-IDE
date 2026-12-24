# O passo do ISCC do compilar_setup.ps1 (decisão B do Líder, 08/12/2026).
#
# A escrever direto em installer\Output, o ISCC falhou na candidata +16 com "EndUpdateResource failed
# (110)": o antivírus pega no exe acabado de escrever. Numa pasta nova do TEMP não falha. Por isso compila
# sempre numa pasta nova do TEMP, confere o SHA-256 do resultado e só então copia para o destino. Depois
# confere a cópia pelo mesmo hash e apaga a pasta do TEMP que criou, só essa. Nenhuma exclusão no Defender.
#
# O SHA-256 prova só que a cópia é igual ao que o ISCC deixou no TEMP ("hash conferido na cópia"), não a
# origem do setup: essa prova-se com o installer\verificar_candidata.ps1.
#
# Carrega-se com ". installer\iscc_pelo_temp.ps1". Em erro lança uma exceção com o motivo; se o ISCC falhar,
# o destino fica como estava.

# O ISCC corre com limite de tempo, PID guardado e sem stdin (PROTOCOLO 5.1).
. (Join-Path $PSScriptRoot 'processo_limitado.ps1')

function Invoke-IsccPeloTemp {
    param(
        [Parameter(Mandatory)] [string]$Iscc,
        # Os argumentos do ISCC, com o .iss no fim (o /O e o /F põe-nos esta função, antes deles).
        [Parameter(Mandatory)] [string[]]$Argumentos,
        [Parameter(Mandatory)] [string]$Nome,
        [Parameter(Mandatory)] [string]$Destino,
        # m3-lancamento-14: o registo inteiro do ISCC (so no ficheiro), para os builds que podem ser publicados.
        [string]$Registo = ''
    )
    $temp = Join-Path ([IO.Path]::GetTempPath()) ('dartrad_iscc_' + [Guid]::NewGuid().ToString('N'))
    # Nova de certeza: se já existir (não deve), não é nossa e não se usa nem se apaga.
    if (Test-Path -LiteralPath $temp) { throw "A pasta temporaria ja existe: $temp" }
    New-Item -ItemType Directory -Path $temp | Out-Null
    try {
        # Numa variável: um @(...) escrito no próprio comando passaria a lista como um só argumento.
        $todos = @("/O$temp", "/F$Nome") + $Argumentos
        $codigo = if ($Registo) {
            Invoke-Limitado -Exe $Iscc -Argumentos $todos -Minutos 30 -Nome 'ISCC' -Registo $Registo -SoRegisto
        } else {
            Invoke-Limitado -Exe $Iscc -Argumentos $todos -Minutos 30 -Nome 'ISCC'
        }
        if ($codigo -ne 0) { throw "O ISCC falhou (codigo $codigo). A mensagem dele esta acima." }
        $feito = Join-Path $temp "$Nome.exe"
        if (-not (Test-Path -LiteralPath $feito -PathType Leaf)) { throw "O ISCC nao deixou o setup em $feito" }
        $hash = (Get-FileHash -LiteralPath $feito -Algorithm SHA256).Hash.ToLower()

        if (-not (Test-Path -LiteralPath $Destino)) { New-Item -ItemType Directory -Path $Destino | Out-Null }
        $final = Join-Path $Destino "$Nome.exe"
        Copy-Item -LiteralPath $feito -Destination $final -Force
        $hashCopia = (Get-FileHash -LiteralPath $final -Algorithm SHA256).Hash.ToLower()
        if ($hashCopia -ne $hash) { throw "A copia para $final nao confere: SHA-256 $hashCopia, esperado $hash" }
        [pscustomobject]@{ Setup = $final; Sha256 = $hash }
    } finally {
        # Só a pasta que esta função criou. O cmd rd não segue ligações.
        if (Test-Path -LiteralPath $temp) { & cmd.exe /d /c "rd /s /q `"$temp`"" }
    }
}
