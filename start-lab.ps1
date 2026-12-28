<#
.SYNOPSIS
  Demarre et verifie automatiquement le laboratoire CI/CD Goat (stack coeur).

.DESCRIPTION
  1) Verifie que Docker tourne (lance Docker Desktop si besoin).
  2) Demarre les 6 conteneurs via docker compose (projet "cicd-goat").
  3) Controle que les conteneurs attendus sont presents.
  4) Attend que chaque service HTTP reponde (health-check).
  5) Affiche un recapitulatif (statut + URL + identifiants).

.PARAMETER Open
  Ouvre Jenkins, CTFd et Gitea dans le navigateur a la fin.

.PARAMETER Down
  Arrete et supprime le lab (au lieu de le demarrer).

.EXAMPLE
  .\start-lab.ps1
.EXAMPLE
  .\start-lab.ps1 -Open
.EXAMPLE
  .\start-lab.ps1 -Down
#>
param(
  [switch]$Open,
  [switch]$Down
)

$ErrorActionPreference = 'Stop'

# ----------------------- Configuration -----------------------
$Project  = 'cicd-goat'
$Compose  = Join-Path $PSScriptRoot 'infrastructure\docker\docker-compose.core.yaml'
$Expected = @('jenkins-server','jenkins-agent','gitea','ctfd','localstack','prod')
$Services = @(
  @{ Name='Jenkins'; Check='http://localhost:8080/login'; Url='http://localhost:8080'; Login='alice / alice' },
  @{ Name='Gitea';   Check='http://localhost:3000';       Url='http://localhost:3000'; Login='thealice / thealice' },
  @{ Name='CTFd';    Check='http://localhost:8000';       Url='http://localhost:8000'; Login='alice / alice' },
  @{ Name='prod';    Check='http://localhost:8008';       Url='http://localhost:8008'; Login='(cible de deploiement)' }
)

# ----------------------- Helpers d'affichage -----------------
function Write-Step($m){ Write-Host "`n==> $m" -ForegroundColor Cyan }
function Write-Ok($m)  { Write-Host "  [OK] $m" -ForegroundColor Green }
function Write-Warn($m){ Write-Host "  [!!] $m" -ForegroundColor Yellow }
function Write-Err($m) { Write-Host "  [XX] $m" -ForegroundColor Red }

# ----------------------- Verifications de base ---------------
if (-not (Test-Path $Compose)) {
  Write-Err "Fichier compose introuvable: $Compose"
  Write-Err "Lance ce script depuis le dossier du projet (ou garde-le a la racine du depot)."
  exit 1
}

# ----------------------- Mode arret --------------------------
if ($Down) {
  Write-Step "Arret du lab ($Project)"
  docker compose -p $Project -f $Compose down
  if ($LASTEXITCODE -eq 0) { Write-Ok "Lab arrete et supprime." } else { Write-Err "Echec de l'arret." }
  exit $LASTEXITCODE
}

# ----------------------- 1) Docker ---------------------------
Write-Step "Verification de Docker"
$dockerOk = $false
docker info 2>$null | Out-Null
if ($LASTEXITCODE -eq 0) { $dockerOk = $true }

if (-not $dockerOk) {
  Write-Warn "Docker ne repond pas. Tentative de demarrage de Docker Desktop..."
  $dd = "$env:LOCALAPPDATA\Programs\DockerDesktop\Docker Desktop.exe"
  if (-not (Test-Path $dd)) { $dd = "$env:ProgramFiles\Docker\Docker\Docker Desktop.exe" }
  if (Test-Path $dd) {
    Start-Process $dd
    Write-Host "  Attente du moteur Docker (max 120s)" -NoNewline
    for ($i = 0; $i -lt 60; $i++) {
      Start-Sleep 2; Write-Host "." -NoNewline
      docker info 2>$null | Out-Null
      if ($LASTEXITCODE -eq 0) { $dockerOk = $true; break }
    }
    Write-Host ""
  } else {
    Write-Err "Docker Desktop introuvable. Lance-le manuellement puis relance ce script."
    exit 1
  }
}

if (-not $dockerOk) { Write-Err "Docker n'est pas pret. Abandon."; exit 1 }
$ver = (docker version --format '{{.Server.Version}}')
Write-Ok "Docker operationnel (moteur $ver)."

# ----------------------- 2) Demarrage ------------------------
Write-Step "Demarrage du lab CI/CD Goat ($Project)"
docker compose -p $Project -f $Compose up -d
if ($LASTEXITCODE -ne 0) { Write-Err "Echec du 'compose up' (voir les messages ci-dessus)."; exit 1 }

# ----------------------- 3) Conteneurs -----------------------
Write-Step "Controle des conteneurs attendus"
$running = @(docker ps --format '{{.Names}}')
foreach ($c in $Expected) {
  if ($running -contains $c) { Write-Ok "$c en cours d'execution" }
  else { Write-Warn "$c absent (peut etre encore en demarrage)" }
}

# ----------------------- 4) Health-check HTTP ----------------
Write-Step "Verification que les services repondent (jusqu'a ~90s/service)"
$alive = @(200,301,302,401,403)   # tout code = serveur vivant
$results = @()
foreach ($s in $Services) {
  $code = 0; $ok = $false
  for ($i = 0; $i -lt 30; $i++) {
    try {
      $resp = Invoke-WebRequest -Uri $s.Check -UseBasicParsing -TimeoutSec 5
      $code = [int]$resp.StatusCode
    } catch {
      if ($_.Exception.Response) { $code = [int]$_.Exception.Response.StatusCode.value__ } else { $code = 0 }
    }
    if ($alive -contains $code) { $ok = $true; break }
    Start-Sleep 3
  }
  if ($ok) { Write-Ok ("{0,-8} -> HTTP {1}" -f $s.Name, $code) }
  else     { Write-Err ("{0,-8} -> ne repond pas (dernier code: {1})" -f $s.Name, $code) }
  $results += [pscustomobject]@{
    Service = $s.Name
    Statut  = $(if ($ok) { 'OK' } else { 'KO' })
    HTTP    = $code
    URL     = $s.Url
    Login   = $s.Login
  }
}

# ----------------------- 5) Recapitulatif --------------------
Write-Step "Recapitulatif"
$results | Format-Table -AutoSize

$ko = @($results | Where-Object { $_.Statut -eq 'KO' }).Count
if ($ko -eq 0) {
  Write-Host "`nTous les services repondent. Le lab est pret." -ForegroundColor Green
} else {
  Write-Host "`n$ko service(s) ne repond(ent) pas encore." -ForegroundColor Yellow
  Write-Host "Relance le script dans 1 min, ou inspecte: docker logs <conteneur> --tail 50" -ForegroundColor Yellow
}

# ----------------------- 6) Navigateur -----------------------
if ($Open) {
  Write-Step "Ouverture dans le navigateur"
  'http://localhost:8080','http://localhost:8000','http://localhost:3000' | ForEach-Object { Start-Process $_ }
  Write-Ok "Jenkins, CTFd et Gitea ouverts."
}
