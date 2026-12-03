# Instalador do motor do Grafo em um clique (Windows 10/11).
# Baixado pela aba Motores do painel (grafo-lab.lovable.app) como "Instalar motor do Grafo.bat".
#
# O que faz, nesta ordem:
#   1. Instala o que faltar pelo winget (o instalador do próprio Windows): Git, Python e ffmpeg.
#   2. Baixa o projeto em %USERPROFILE%\grafo (o GitHub pede login uma vez, no navegador; precisa
#      ter acesso à organização grafo-lab). Se já existir, só atualiza.
#   3. Roda o instalar.ps1 do projeto (ambiente Python, dependências, dados compartilhados, diagnóstico).
#   4. Oferece instalar o Claude Code (usado na leitura dos vídeos e nos roteiros).
#   5. Cria o atalho "Motor do Grafo" na Área de Trabalho e liga o motor.
# Nada de senha passa por aqui: logins são feitos pela própria pessoa no navegador.

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$Pasta = Join-Path $env:USERPROFILE "grafo"
$Repo = "https://github.com/grafo-lab/grafo.git"

function Titulo($t) { Write-Host "`n== $t ==" -ForegroundColor Green }
function Tem($cmd) { $null -ne (Get-Command $cmd -ErrorAction SilentlyContinue) }
function Atualizar-Path {
  $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
}
function Instalar-Winget($id, $nome) {
  if (-not (Tem "winget")) {
    Write-Host "Falta o winget (Instalador de Aplicativos da Microsoft Store). Instale $nome manualmente e rode de novo." -ForegroundColor Yellow
    exit 1
  }
  Write-Host "Instalando $nome…"
  winget install -e --id $id --silent --accept-source-agreements --accept-package-agreements | Out-Null
  Atualizar-Path
}

Write-Host "`n=== Grafo: instalar o motor neste computador ===" -ForegroundColor Green
Write-Host "Pasta: $Pasta"

Titulo "1/5 Programas necessários"
if (-not (Tem "git")) { Instalar-Winget "Git.Git" "Git" }
$py = $null
foreach ($c in @("python", "py")) {
  if (Tem $c) {
    $v = & $c --version 2>&1
    if ("$v" -match "Python 3\.(1[1-9]|[2-9]\d)") { $py = $c; break }
  }
}
if (-not $py) { Instalar-Winget "Python.Python.3.13" "Python 3.13"; $py = "python" }
if (-not (Tem "ffmpeg")) { Instalar-Winget "Gyan.FFmpeg" "ffmpeg" }
foreach ($c in @("git", $py, "ffmpeg")) {
  if (-not (Tem $c)) {
    Write-Host "$c foi instalado, mas o Windows ainda não enxerga. Feche esta janela e rode o instalador de novo." -ForegroundColor Yellow
    exit 1
  }
}
Write-Host "Git, Python e ffmpeg: ok"

Titulo "2/5 Projeto"
if (Test-Path (Join-Path $Pasta ".git")) {
  git -C $Pasta pull -q
  Write-Host "Projeto atualizado."
} else {
  Write-Host "Baixando o projeto. Se o navegador abrir pedindo login no GitHub, entre com a sua conta (com acesso à grafo-lab)."
  git clone -q $Repo $Pasta
  if (-not (Test-Path (Join-Path $Pasta ".git"))) {
    Write-Host "Não deu para baixar: confira se a sua conta do GitHub tem acesso a github.com/grafo-lab/grafo." -ForegroundColor Yellow
    exit 1
  }
}

Titulo "3/5 Motor"
Set-Location $Pasta
powershell -ExecutionPolicy Bypass -File (Join-Path $Pasta "instalar.ps1")

Titulo "4/5 Claude Code"
if (Tem "claude") {
  Write-Host "Claude Code: ok"
} else {
  $r = Read-Host "Instalar o Claude Code agora? Ele faz a leitura dos vídeos e os roteiros (s/n)"
  if ($r -match "^[sS]") {
    Invoke-RestMethod https://claude.ai/install.ps1 | Invoke-Expression
    Atualizar-Path
    Write-Host "Depois, abra um terminal, digite  claude  e faça login uma vez." -ForegroundColor Yellow
  }
}

Titulo "5/5 Atalho e ligar"
$atalho = Join-Path ([Environment]::GetFolderPath("Desktop")) "Motor do Grafo.lnk"
$s = (New-Object -ComObject WScript.Shell).CreateShortcut($atalho)
$s.TargetPath = Join-Path $Pasta "Ligar motor.bat"
$s.WorkingDirectory = $Pasta
$s.Save()
Write-Host "Atalho criado na Área de Trabalho: Motor do Grafo"
Write-Host "`nLigando o motor. Deixe a janela dele aberta enquanto usa o painel.`n" -ForegroundColor Green
Start-Process -FilePath (Join-Path $Pasta "Ligar motor.bat") -WorkingDirectory $Pasta
