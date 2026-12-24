# Instala ou atualiza as bibliotecas do DartRAD no LaLa (lala-1-1-3). Corre no fim do setup.
#
#   atualizar_biblioteca.ps1 -Pacote <pasta> -Acervo <suite\LaLa\acervo> -Rag <~\.openjarvis\rag>
#
# O pacote (feito pelo preparar_biblioteca.ps1) tem acervo\<pasta>\BIBLIOTECA.json e rag\<indice>.sqlite.
# Para cada biblioteca do pacote:
#  - a pasta instalada so e substituida se for do setup: tem BIBLIOTECA.json com origem "dartrad-setup",
#    ou nao tem BIBLIOTECA.json (instalacao 1.0: as duas pastas de nome fixo eram do setup);
#  - so se substitui quando o pacote e mais novo (versao AAAA.MM.DD) ou nao ha nada instalado;
#  - o indice antigo fica ao lado como <indice>.sqlite.anterior (o IDE avisa);
#  - a pasta e apagada antes da copia (tira os ficheiros que a versao nova ja nao traz).
# Nada mais e tocado: outras pastas do acervo e outros .sqlite sao do utilizador.
# Texto em ASCII: o PowerShell 5.1 le um .ps1 sem BOM na pagina de codigo do sistema.
param(
    [Parameter(Mandatory)] [string]$Pacote,
    [Parameter(Mandatory)] [string]$Acervo,
    [Parameter(Mandatory)] [string]$Rag
)
$ErrorActionPreference = 'Stop'
$origemSetup = 'dartrad-setup'
# Seguranca (MEDIUM 2): so estes nomes, os da 1.0, contam como do setup sem BIBLIOTECA.json; e mesmo
# esses nunca se apagam: renomeiam-se para <nome>.anterior-<data>.
$nomesDa10 = @('dartrad', 'flutter-dart')

# Seguranca (MEDIUM 1): o Remove-Item -Recurse do PowerShell 5.1 entra nas juncoes e apaga o alvo.
# Antes de mexer numa pasta, procura-se uma ligacao (ReparsePoint) nela ou em qualquer descendente,
# sem atravessar nenhuma; se houver, a pasta fica como esta.
function Test-TemLigacao([string]$pasta) {
    $raiz = Get-Item -LiteralPath $pasta -Force
    if ($raiz.Attributes -band [IO.FileAttributes]::ReparsePoint) { return $true }
    $porVer = New-Object System.Collections.Generic.Stack[string]
    $porVer.Push($pasta)
    while ($porVer.Count -gt 0) {
        $atual = $porVer.Pop()
        foreach ($e in [IO.Directory]::EnumerateFileSystemEntries($atual)) {
            $a = [IO.File]::GetAttributes($e)
            if ($a -band [IO.FileAttributes]::ReparsePoint) { return $true }
            if ($a -band [IO.FileAttributes]::Directory) { $porVer.Push($e) }
        }
    }
    return $false
}

function Read-Biblioteca([string]$pasta) {
    $f = Join-Path $pasta 'BIBLIOTECA.json'
    if (-not (Test-Path -LiteralPath $f)) { return $null }
    return [IO.File]::ReadAllText($f) | ConvertFrom-Json
}

New-Item -ItemType Directory -Force $Acervo, $Rag | Out-Null
$pastas = Get-ChildItem -LiteralPath (Join-Path $Pacote 'acervo') -Directory
foreach ($origem in $pastas) {
    $novo = Read-Biblioteca $origem.FullName
    if ($null -eq $novo) { Write-Output "SEM_BIBLIOTECA_JSON $($origem.Name): ignorada"; continue }
    $destino = Join-Path $Acervo $origem.Name
    $indiceNovo = Join-Path (Join-Path $Pacote 'rag') $novo.indice
    $indice = Join-Path $Rag $novo.indice

    $existe = Test-Path -LiteralPath $destino
    if ($existe -and (Test-TemLigacao $destino)) {
        Write-Output "LIGACAO_RECUSADA $($origem.Name): a pasta tem uma juncao ou ligacao; fica como esta"
        continue
    }
    $instalada = Read-Biblioteca $destino
    if ($existe -and $null -eq $instalada -and $nomesDa10 -notcontains $origem.Name) {
        Write-Output "NAO_E_DO_SETUP $($origem.Name): pasta sem BIBLIOTECA.json e fora dos nomes da 1.0; fica como esta"
        continue
    }
    if ($null -ne $instalada -and $instalada.origem -ne $origemSetup) {
        Write-Output "NAO_E_DO_SETUP $($origem.Name): a pasta tem origem '$($instalada.origem)'; fica como esta"
        continue
    }
    $versaoInstalada = if ($null -ne $instalada) { [string]$instalada.versao } elseif ($existe) { '0' } else { '' }
    $maisNova = ($versaoInstalada -eq '') -or ([string]::CompareOrdinal([string]$novo.versao, $versaoInstalada) -gt 0)
    if (-not $maisNova -and (Test-Path -LiteralPath $indice)) {
        Write-Output "IGUAL $($origem.Name): instalada $versaoInstalada, setup $($novo.versao); fica"
        continue
    }

    if ($existe -and $null -eq $instalada) {
        # Da 1.0 (sem marca): guarda-se, nao se apaga.
        $guardada = "$($origem.Name).anterior-$((Get-Date).ToString('yyyyMMddHHmmss'))"
        Rename-Item -LiteralPath $destino -NewName $guardada
        Write-Output "GUARDADA $($origem.Name): a pasta da 1.0 ficou em $guardada"
    } elseif ($existe) {
        # rd /s /q tira as juncoes sem entrar nelas, mesmo que alguma apareca depois da procura acima
        # (o Remove-Item -Recurse do PS 5.1 seguia-as).
        & "$env:SystemRoot\System32\cmd.exe" /d /c rd /s /q "$destino"
        if (Test-Path -LiteralPath $destino) { throw "Nao consegui apagar $destino (rd /s /q)." }
    }
    Copy-Item -LiteralPath $origem.FullName -Destination $destino -Recurse -Force
    if (Test-Path -LiteralPath $indiceNovo) {
        if (Test-Path -LiteralPath $indice) { Copy-Item -LiteralPath $indice -Destination "$indice.anterior" -Force }
        Copy-Item -LiteralPath $indiceNovo -Destination $indice -Force
    }
    Write-Output "ATUALIZADA $($origem.Name): $versaoInstalada -> $($novo.versao)"
}
exit 0
