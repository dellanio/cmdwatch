# testar-rotacao.ps1 - teste da rotacao do log JSONL
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\testar-rotacao.ps1
#
# Compila o teste (tests\TesteRotacao.cs + src\LogFile.cs + src\Lang.cs) com o
# Roslyn que o build.ps1 ja baixou e roda. Sai com codigo 0 quando tudo passa.
param(
    [string]$Saida = ''
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $Saida) { $Saida = Join-Path $root 'out\testes' }

$csc = Join-Path $root '.build\roslyn\tasks\net472\csc.exe'
if (-not (Test-Path $csc)) {
    Write-Host "compilador ausente: $csc" -ForegroundColor Red
    Write-Host "rode build.ps1 uma vez para baixar o Roslyn."
    exit 2
}

New-Item -ItemType Directory -Force $Saida | Out-Null
$exe = Join-Path $Saida 'teste-rotacao.exe'
$dest = Join-Path $Saida 'rotacao'

& $csc /nologo /target:exe "/out:$exe" /r:System.dll `
    (Join-Path $root 'tests\TesteRotacao.cs') `
    (Join-Path $root 'src\LogFile.cs') `
    (Join-Path $root 'src\Lang.cs')
if ($LASTEXITCODE -ne 0) { Write-Host "falha na compilacao do teste" -ForegroundColor Red; exit 1 }

& $exe $dest
$code = $LASTEXITCODE
if ($code -eq 0) { Write-Host "rotacao: ok" -ForegroundColor Green } else { Write-Host "rotacao: FALHOU" -ForegroundColor Red }
exit $code
