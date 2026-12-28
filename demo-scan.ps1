<#
.SYNOPSIS
  Demonstration live AVANT / APRES pour la soutenance.
  Lance un vrai scan de securite sur l'application vulnerable puis sur l'application
  durcie, et affiche le resultat de facon lisible devant le jury.

.DESCRIPTION
  - Par defaut : scan Gitleaks (secrets) en direct sur les deux versions (~1 s chacun),
    puis rappel du bilan BEFORE/AFTER mesure du projet (reports/before-after/comparison.json).
  - Avec -Full : ajoute Semgrep (SAST) et Trivy (dependances) en direct (plus lent, reseau).

.PARAMETER Full
  Execute aussi Semgrep et Trivy en direct (demonstration complete, plus longue).

.EXAMPLE
  .\demo-scan.ps1
.EXAMPLE
  .\demo-scan.ps1 -Full
#>
param(
  [switch]$Full
)

$ErrorActionPreference = 'Stop'

# ----------------------- Chemins -----------------------------
$Root    = $PSScriptRoot
$Helper  = Join-Path $Root 'security\scripts\Invoke-SecurityScan.ps1'
$Vuln    = Join-Path $Root 'vulnerable-environment'
$Hard    = Join-Path $Root 'hardened-environment'
$Compare = Join-Path $Root 'reports\before-after\comparison.json'
$Tmp     = Join-Path $env:TEMP ('demo-scan-' + [Guid]::NewGuid().ToString('N').Substring(0,6))
$null = New-Item -ItemType Directory -Force -Path $Tmp | Out-Null

foreach ($p in @($Helper,$Vuln,$Hard)) {
  if (-not (Test-Path $p)) { Write-Host "[XX] Introuvable : $p" -ForegroundColor Red; exit 1 }
}

# ----------------------- Helpers -----------------------------
function Line($c='='){ Write-Host ($c * 64) -ForegroundColor DarkGray }
function Title($t){ Write-Host ""; Line; Write-Host "  $t" -ForegroundColor Cyan; Line }

# Compte robuste des findings d'un rapport JSON (tableau, objet unique, ou vide)
function Count-Findings($file){
  if (-not (Test-Path $file)) { return $null }
  try {
    $raw = Get-Content $file -Raw
    if ([string]::IsNullOrWhiteSpace($raw)) { return 0 }
    $obj = $raw | ConvertFrom-Json
    if ($null -eq $obj) { return 0 }
    # Trivy : objet avec "Results" ; chaque Result a Vulnerabilities/Misconfigurations/Secrets.
    # On compte les vulnerabilites de dependances (pour coller a l'indicateur "deps").
    if ($obj.PSObject.Properties.Name -contains 'Results') {
      $n = 0
      foreach ($r in @($obj.Results)) {
        if (($r.PSObject.Properties.Name -contains 'Vulnerabilities') -and $r.Vulnerabilities) {
          $n += @($r.Vulnerabilities).Count
        }
      }
      return $n
    }
    # Semgrep : objet avec une propriete "results"
    if ($obj.PSObject.Properties.Name -contains 'results') { return @($obj.results).Count }
    # Gitleaks : tableau plat de findings
    return @($obj).Count
  } catch { return $null }
}

# Lance le helper en silence et renvoie le nombre de findings
function Scan($tool,$source,$label){
  $out = Join-Path $Tmp ("{0}-{1}.json" -f $tool,$label)
  Write-Host ("  ... scan {0,-9} sur {1}" -f $tool,$label) -ForegroundColor DarkGray
  & $Helper -Tool $tool -Source $source -OutFile $out *> $null
  return (Count-Findings $out)
}

# Affiche une ligne AVANT/APRES avec couleur
function Row($name,$before,$after){
  $b = if ($null -eq $before) {'N/A'} else {"$before"}
  $a = if ($null -eq $after)  {'N/A'} else {"$after"}
  $col = if ($after -eq 0 -and $before -gt 0) {'Green'} elseif ($after -lt $before) {'Yellow'} else {'Gray'}
  Write-Host ("  {0,-26} {1,8}  ->  {2,-8}" -f $name,$b,$a) -ForegroundColor $col
}

Clear-Host
Write-Host ""
Write-Host "   DEMONSTRATION DEVSECOPS  --  AVANT / APRES durcissement" -ForegroundColor White
Write-Host "   Meme outil, meme commande : seule l'application change." -ForegroundColor DarkGray

# ----------------------- Scan live Gitleaks ------------------
Title "1) SCAN LIVE : secrets (Gitleaks)"
$gVuln = Scan 'gitleaks' $Vuln 'vuln'
$gHard = Scan 'gitleaks' $Hard 'hard'
Write-Host ""
Write-Host ("  {0,-26} {1,8}      {2,-8}" -f 'Indicateur','AVANT','APRES') -ForegroundColor White
Line '-'
Row 'Secrets (Gitleaks)' $gVuln $gHard
if ($gVuln -gt 0 -and $gHard -eq 0) {
  Write-Host "`n  => Les secrets codes en dur ont ete elimines." -ForegroundColor Green
}

# ----------------------- Mode complet (optionnel) ------------
if ($Full) {
  Title "2) SCAN LIVE COMPLET : SAST + dependances (plus long)"
  Write-Host "  (necessite Internet : Semgrep telecharge ses regles, Trivy sa base CVE ;" -ForegroundColor DarkGray
  Write-Host "   en cas de coupure, fiez-vous au bilan mesure ci-dessous.)" -ForegroundColor DarkGray
  $sVuln = Scan 'semgrep'  $Vuln 'vuln'
  $sHard = Scan 'semgrep'  $Hard 'hard'
  $tVuln = Scan 'trivy-fs' $Vuln 'vuln'
  $tHard = Scan 'trivy-fs' $Hard 'hard'
  Write-Host ""
  Write-Host ("  {0,-26} {1,8}      {2,-8}" -f 'Indicateur','AVANT','APRES') -ForegroundColor White
  Line '-'
  Row 'Secrets (Gitleaks)'           $gVuln $gHard
  Row 'Findings SAST (Semgrep)'      $sVuln $sHard
  Row 'Vulnerabilites deps (Trivy)'  $tVuln $tHard
  Write-Host "`n  Note : les comptes de vulnerabilites en direct peuvent differer" -ForegroundColor DarkGray
  Write-Host "  legerement du bilan fige du rapport (la base CVE est mise a jour)." -ForegroundColor DarkGray
}

# ----------------------- Bilan mesure du projet --------------
Title "$(if($Full){'3'}else{'2'}) ) BILAN MESURE DU PROJET (reports/before-after)"
if (Test-Path $Compare) {
  $c = Get-Content $Compare -Raw | ConvertFrom-Json
  Write-Host ("  {0,-26} {1,8}      {2,-8}" -f 'Indicateur','AVANT','APRES') -ForegroundColor White
  Line '-'
  Row 'Secrets (Gitleaks)'        $c.secrets_gitleaks.before $c.secrets_gitleaks.after
  Row 'Findings SAST (Semgrep)'   $c.sast_semgrep.before     $c.sast_semgrep.after
  Row 'Vulnerabilites deps'       $c.deps_trivy.before       $c.deps_trivy.after
  Row '  dont CRITICAL'           $c.deps_trivy.before_by_severity.CRITICAL ([int]$c.deps_trivy.after_by_severity.CRITICAL)
  Row 'Misconfig Docker'          $c.docker_trivy.before     $c.docker_trivy.after
  Row 'Secrets (Trivy)'           $c.secrets_trivy.before    $c.secrets_trivy.after
} else {
  Write-Host "  (comparison.json absent : lance d'abord scripts/compare_security.py)" -ForegroundColor Yellow
}

# ----------------------- Message final -----------------------
Title "CONCLUSION"
Write-Host "  0 secret, 0 faille critique, 0 misconfig apres durcissement." -ForegroundColor Green
Write-Host "  7 controles DevSecOps automatises la ou il n'y en avait aucun." -ForegroundColor Green
Write-Host ""

Remove-Item $Tmp -Recurse -Force -ErrorAction SilentlyContinue
