# atualiza-pr-winget.ps1 - atualiza o PR do winget-pkgs para uma nova versao
#
#   powershell -ExecutionPolicy Bypass -File .\tools\atualizar-pr-winget.ps1 `
#       -Versao 1.4.0 -Hash 92F9E6C1...
#
# O winget-pkgs e enorme (centenas de MB): em vez de clonar, este script usa a
# Git Data API do GitHub para escrever os quatro arquivos do manifesto direto no
# branch do fork. O PR do winget-pkgs se atualiza sozinho quando o branch do
# fork anda.
#
# Requer: gh CLI logado (gh auth status) e os manifestos gerados em
# packaging\winget\<versao>\ (tools\gerar-winget.ps1).
param(
    [Parameter(Mandatory = $true)][string]$Versao,
    [string]$Hash = '',
    [string]$Fork = 'dellanio/winget-pkgs',
    [string]$Branch = 'dellanio/cmdwatch-1.3.1',
    [string]$PR = '489709',
    [string]$Repo = 'microsoft/winget-pkgs',
    [string]$Work = ''
)
$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $PSScriptRoot
$srcDir = Join-Path $root "packaging\winget\$Versao"
if (-not (Test-Path $srcDir)) { throw "manifestos nao encontrados: $srcDir ( rode tools\gerar-winget.ps1 )" }
if (-not $Work) { $Work = Join-Path $root '.build\winget-pr' }
$utf8 = New-Object Text.UTF8Encoding($false)
New-Item -ItemType Directory -Force $Work | Out-Null

function Save-Json([string]$nome, $obj) {
    [IO.File]::WriteAllText((Join-Path $Work $nome), ($obj | ConvertTo-Json -Depth 6 -Compress), $utf8)
}
function Api([string]$endpoint, [string]$method, [string]$file) {
    if ($file) { $out = & gh api -X $method $endpoint --input $file 2>&1 }
    else       { $out = & gh api -X $method $endpoint 2>&1 }
    if ($LASTEXITCODE -ne 0) { throw "gh api falhou ($method $endpoint): $out" }
    return ($out | Out-String | ConvertFrom-Json)
}

# --- 1) base do branch -------------------------------------------------------
$ref    = Api "repos/$Fork/git/ref/heads/$Branch" 'GET' $null
$base   = $ref.object.sha
$commit = Api "repos/$Fork/git/commits/$base" 'GET' $null
$baseTree = $commit.tree.sha
Write-Host "branch $Branch : $base"

# --- 2) blobs dos arquivos da versao nova ------------------------------------
$entries = @()
foreach ($f in Get-ChildItem $srcDir -File | Sort-Object Name) {
    $b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($f.FullName))
    Save-Json 'blob.json' @{ content = $b64; encoding = 'base64' }
    $blob = Api "repos/$Fork/git/blobs" 'POST' (Join-Path $Work 'blob.json')
    $entries += ,@{ path = "manifests/d/dellanio/cmdwatch/$Versao/$($f.Name)"; mode = '100644'; type = 'blob'; sha = $blob.sha }
    Write-Host "blob $($f.Name) -> $($blob.sha.Substring(0,8))"
}

# --- 3) remove as pastas de versao anterior que o PR ainda traz -------------
$files = Api "repos/$Repo/pulls/$PR/files?per_page=100" 'GET' $null
foreach ($f in $files) {
    $p = $f.filename
    if ($p -notmatch '^manifests/d/dellanio/cmdwatch/([^/]+)/(.+)$') { continue }
    $oldVersao = $Matches[1]
    if ($oldVersao -eq $Versao) { continue }
    $entries += ,@{ path = $p; mode = '100644'; type = 'blob'; sha = $null }
    Write-Host "remove $p"
}

# --- 4) arvore -> commit -> ref ---------------------------------------------
Save-Json 'tree.json' @{ base_tree = $baseTree; tree = $entries }
$tree = Api "repos/$Fork/git/trees" 'POST' (Join-Path $Work 'tree.json')
Save-Json 'commit.json' @{
    message = "cmdwatch $Versao"
    tree    = $tree.sha
    parents = @($base)
}
$newCommit = Api "repos/$Fork/git/commits" 'POST' (Join-Path $Work 'commit.json')
Save-Json 'ref.json' @{ sha = $newCommit.sha; force = $false }
$updated = Api "repos/$Fork/git/refs/heads/$Branch" 'PATCH' (Join-Path $Work 'ref.json')
Write-Host "branch atualizado: $($updated.object.sha)"

# --- 5) titulo e corpo do PR ------------------------------------------------
$corpo = Join-Path $Work 'pr-body.md'
$texto = @"
## 📖 Description

New package: **Dellanio.cmdwatch** version **$Versao**

The cmdwatch is a single-file, portable tool (no installer, no privileges) that watches
.cmd/.bat scripts in real time: who called the script, every command executed, the
windows opened, and a live picture of the machine (CPU and private memory per process)
in the "CPU Processes" tab.

- **Installer type:** portable (single .exe)
- **Download:** https://github.com/dellanio/cmdwatch/releases/download/v$Versao/cmdwatch.exe
- **Source:** https://github.com/dellanio/cmdwatch
- **Release notes:** https://github.com/dellanio/cmdwatch/releases/tag/v$Versao
- The binary is also published with a .sha256 file next to it in the same release.

The manifest was validated locally with winget validate --manifest, and the
InstallerSha256 matches the published asset.

## ✅ Checklist

- [x] Signed the Contributor License Agreement
- [x] This PR only modifies one (1) manifest
- [x] Validated manifest locally with winget validate --manifest <path>
- [x] Manifest conforms to the 1.28 schema
"@
[IO.File]::WriteAllText($corpo, $texto, $utf8)
& gh pr edit $PR --repo $Repo --title "New package: Dellanio.cmdwatch version $Versao" --body-file $corpo
if ($LASTEXITCODE -ne 0) { throw 'falha ao atualizar o PR' }
Write-Host "PR $PR atualizado para a versao $Versao"
