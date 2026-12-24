# Processos dos guioes do installer pelo PROTOCOLO 5.1 ("nada fica pendurado").
# Carrega-se com ". installer\processo_limitado.ps1".
#
#  Start-CorridaTemp  cria um TEMP/TMP proprio da corrida (como o APPDATA dos testes) e passa-o aos
#                     processos que se lancarem depois; Stop-CorridaTemp repoe o TEMP/TMP, confere que
#                     nenhum PID registado ficou vivo e apaga so essa pasta.
#  Invoke-Limitado    lanca um processo com limite de tempo, guarda o PID, fecha logo o stdin (nada fica
#                     a espera de uma resposta) e espera so por ELE: nunca pelos descendentes (o
#                     Start-Process -Wait esperava por eles e deixou portoes a viver 40 min). Se passar do
#                     limite, para a arvore toda (taskkill /T). Os descendentes que ficarem vivos depois de
#                     ele sair sao parados e escritos como AVISO. Devolve o codigo de saida.
# Texto em ASCII: o PowerShell 5.1 le um .ps1 sem BOM na pagina de codigo do sistema.

# Carregado de novo a meio (o iscc_pelo_temp.ps1 tambem o carrega), nao perde a corrida que ja existe.
if (-not (Test-Path variable:script:CorridaAtual)) { $script:CorridaAtual = $null }

# Um argumento na linha de comando do Windows (regras do CommandLineToArgvW).
function ConvertTo-ArgWin([string]$a) {
    if ($a -ne '' -and $a -notmatch '[\s"]') { return $a }
    $r = '"'; $barras = 0
    foreach ($ch in $a.ToCharArray()) {
        if ($ch -eq '\') { $barras++; continue }
        if ($ch -eq '"') { $r += ('\' * (2 * $barras + 1)) + '"'; $barras = 0; continue }
        $r += ('\' * $barras) + $ch; $barras = 0
    }
    $r + ('\' * (2 * $barras)) + '"'
}

# Um guiao lancado dentro de outra corrida (o compilar_setup pelo compilar_pasta_neutra, o
# compilar_pasta_neutra -SoProcurar pelo compilar_msix) HERDA a pasta dela, pela variavel DARTRAD_CORRIDA:
# corridas encaixadas faziam um TEMP com mais de 260 caracteres e o cl.exe deixava de abrir os .rsp
# do MSBuild ("No CMAKE_CXX_COMPILER could be found", build da Store de 12/12). Nomes curtos pela mesma razao.
function Start-CorridaTemp {
    $id = [Guid]::NewGuid().ToString('N').Substring(0, 8)
    $mae = $env:DARTRAD_CORRIDA
    # So se herda de uma mae viva: o dono.txt tem o PID do guiao que criou a pasta. Uma mae que morreu sem
    # limpar deixa a variavel e a pasta (lixo); a corrida nova faz entao a sua (Seguranca, LOW).
    $donoVivo = $false
    if ($mae -and (Test-Path -LiteralPath (Join-Path $mae 'dono.txt'))) {
        $dono = 0
        if ([int]::TryParse([IO.File]::ReadAllText((Join-Path $mae 'dono.txt')).Trim(), [ref]$dono)) {
            $donoVivo = $null -ne (Get-Process -Id $dono -ErrorAction SilentlyContinue)
        }
    }
    if ($donoVivo -and (Split-Path -Leaf $mae) -like 'dartrad_corrida_*' -and (Test-Path -LiteralPath (Join-Path $mae 'tmp'))) {
        $c = [pscustomobject]@{
            Pasta = $mae; Temp = (Join-Path $mae 'tmp'); Pids = (Join-Path $mae "pids_$id.txt"); Herdada = $true
            TempAntes = $env:TEMP; TmpAntes = $env:TMP; CorridaAntes = $mae
        }
    } else {
        $pasta = Join-Path ([IO.Path]::GetTempPath()) ('dartrad_corrida_' + $id)
        if (Test-Path -LiteralPath $pasta) { throw "A pasta da corrida ja existe: $pasta" }
        New-Item -ItemType Directory -Path (Join-Path $pasta 'tmp') | Out-Null
        [IO.File]::WriteAllText((Join-Path $pasta 'dono.txt'), "$PID")
        $c = [pscustomobject]@{
            Pasta = $pasta; Temp = (Join-Path $pasta 'tmp'); Pids = (Join-Path $pasta "pids_$id.txt"); Herdada = $false
            TempAntes = $env:TEMP; TmpAntes = $env:TMP; CorridaAntes = $mae
        }
    }
    $env:TEMP = $c.Temp
    $env:TMP = $c.Temp
    $env:DARTRAD_CORRIDA = $c.Pasta
    $script:CorridaAtual = $c
    $c
}

function Stop-CorridaTemp {
    $c = $script:CorridaAtual
    if ($null -eq $c) { return }
    $script:CorridaAtual = $null
    $env:TEMP = $c.TempAntes
    $env:TMP = $c.TmpAntes
    $env:DARTRAD_CORRIDA = $c.CorridaAntes
    if (Test-Path -LiteralPath $c.Pids) {
        foreach ($linha in [IO.File]::ReadAllLines($c.Pids)) {
            $campos = $linha.Split(' ')
            $id = [int]$campos[0]
            $inicio = [datetime]::Parse($campos[2])
            $vivo = Get-CimInstance Win32_Process -Filter "ProcessId = $id" -ErrorAction SilentlyContinue
            # O mesmo PID pode ser de outro programa que nasceu depois: so conta se nasceu antes do registo.
            if ($vivo -and $vivo.CreationDate -le $inicio.AddSeconds(5)) {
                Write-Host "  AVISO: o PID $id ($($campos[1])) ainda corria no fim; parado com a arvore" -ForegroundColor Yellow
                & taskkill.exe /PID $id /T /F | Out-Null
            }
        }
    }
    # So a pasta desta corrida (o nome confirma-o), e so quem a criou: uma herdada fica para a mae.
    # O cmd rd nao segue ligacoes.
    if (-not $c.Herdada -and (Split-Path -Leaf $c.Pasta) -like 'dartrad_corrida_*' -and (Test-Path -LiteralPath $c.Pasta)) {
        & cmd.exe /d /c "rd /s /q `"$($c.Pasta)`""
    }
}

# Os descendentes de [raiz] nascidos depois de [desde]. O PID de um pai morto pode ter sido reusado: no
# 1.o nivel so conta quem nasceu ate [ate] (a saida do pai, +1 s); os filhos de quem reusou o PID nascem
# depois (Seguranca, LOW 1 do e338ec46).
function Get-Descendentes([int]$raiz, [datetime]$desde, [datetime]$ate) {
    $todos = @(Get-CimInstance Win32_Process -Property ProcessId, ParentProcessId, Name, CreationDate)
    $achados = @()
    $fila = New-Object System.Collections.Generic.Queue[int]
    $fila.Enqueue($raiz)
    while ($fila.Count -gt 0) {
        $pai = $fila.Dequeue()
        foreach ($x in $todos) {
            if ($x.ParentProcessId -eq $pai -and $x.ProcessId -ne $pai -and $x.CreationDate -ge $desde.AddSeconds(-1) -and
                ($pai -ne $raiz -or $x.CreationDate -le $ate.AddSeconds(1)) -and
                -not ($achados | Where-Object { $_.ProcessId -eq $x.ProcessId })) {
                $achados += $x
                $fila.Enqueue([int]$x.ProcessId)
            }
        }
    }
    , $achados
}

function Invoke-Limitado {
    param(
        [Parameter(Mandatory)] [string]$Exe,
        [string[]]$Argumentos = @(),
        [Parameter(Mandatory)] [ValidateRange(0.01, 600)] [double]$Minutos,
        [string]$Nome = '',
        # m3-lancamento-14: com -Registo, a saida inteira (stdout e stderr) fica nesse ficheiro, sem cortes, e
        # aparece no ecra no fim; com -SoRegisto so fica no ficheiro (o ISCC sem /Qp fala centenas de KB).
        [string]$Registo = '',
        [switch]$SoRegisto
    )
    if (-not $Nome) { $Nome = Split-Path -Leaf $Exe }
    $ficheiro = $Exe
    $lista = @($Argumentos)
    if ($Exe -like '*.ps1') {
        # Um guiao .ps1 corre num powershell a parte, para que tambem tenha limite e PID.
        $ficheiro = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        $lista = @('-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', $Exe) + $lista
    }
    # Um .bat/.cmd corre pelo cmd, que interpretaria & | ^ < > % num argumento: recusa-se (Seguranca, LOW 2).
    if ($ficheiro -match '\.(bat|cmd)$') {
        foreach ($a in $lista) {
            if ($a -match '[&|^<>%]') { throw "$Nome`: o argumento '$a' tem um caracter que o cmd interpretaria (& | ^ < > %)." }
        }
    }
    $psi = New-Object System.Diagnostics.ProcessStartInfo $ficheiro
    $psi.Arguments = (@($lista | ForEach-Object { ConvertTo-ArgWin $_ }) -join ' ')
    $psi.UseShellExecute = $false
    $psi.RedirectStandardInput = $true
    $psi.WorkingDirectory = (Get-Location).ProviderPath
    if ($Registo) {
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
    }
    $inicio = Get-Date
    $p = [System.Diagnostics.Process]::Start($psi)
    $p.StandardInput.Close()
    # Leitura assincrona dos dois canais: um canal cheio nao bloqueia o processo.
    $leituraOut = $null; $leituraErr = $null
    if ($Registo) {
        $leituraOut = $p.StandardOutput.ReadToEndAsync()
        $leituraErr = $p.StandardError.ReadToEndAsync()
    }
    if ($script:CorridaAtual) {
        Add-Content -LiteralPath $script:CorridaAtual.Pids -Value "$($p.Id) $($Nome -replace '\s', '_') $($inicio.ToString('s'))" -Encoding ascii
    }
    Write-Host "  [$Nome] PID $($p.Id), limite $Minutos min"
    if (-not $p.WaitForExit([int]($Minutos * 60000))) {
        & taskkill.exe /PID $p.Id /T /F | Out-Null
        throw "$Nome passou do limite de $Minutos min (PID $($p.Id)): parado com a arvore de processos."
    }
    foreach ($d in (Get-Descendentes $p.Id $inicio $p.ExitTime)) {
        Write-Host "  AVISO: $Nome deixou o PID $($d.ProcessId) ($($d.Name)) a correr; parado" -ForegroundColor Yellow
        & taskkill.exe /PID $d.ProcessId /T /F | Out-Null
    }
    if ($Registo) {
        # Os descendentes ja foram parados: os canais fecham. Mesmo assim, no maximo 60 s.
        $null = [System.Threading.Tasks.Task]::WaitAll(@($leituraOut, $leituraErr), 60000)
        $texto = ''
        if ($leituraOut.IsCompleted) { $texto += $leituraOut.Result }
        if ($leituraErr.IsCompleted -and $leituraErr.Result) { $texto += "`r`n[stderr]`r`n" + $leituraErr.Result }
        $pai = Split-Path -Parent $Registo
        if ($pai -and -not (Test-Path -LiteralPath $pai)) { New-Item -ItemType Directory -Path $pai | Out-Null }
        [IO.File]::WriteAllText($Registo, $texto, (New-Object Text.UTF8Encoding $false))
        if (-not $SoRegisto -and $texto) { Write-Host $texto }
        Write-Host "  [$Nome] registo inteiro em $Registo ($((Get-Item -LiteralPath $Registo).Length) bytes)"
    }
    $p.ExitCode
}
