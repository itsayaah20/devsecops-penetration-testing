<#
.SYNOPSIS
    Lance Gitleaks / Semgrep / Trivy via Docker sur une cible, puis range le rapport.

.DESCRIPTION
    Contournement d'une limitation de l'environnement : le disque E: n'est PAS partagé
    avec Docker Desktop (WSL2), seul C:\Users\<user> l'est. On copie donc la cible dans
    une zone de transit sous %LOCALAPPDATA%\Temp (disque C:, montable), on scanne, puis on
    rapatrie le rapport JSON vers le dossier de sortie (sur E:, où l'HÔTE écrit sans souci).

.PARAMETER Tool
    gitleaks | semgrep | trivy-fs | trivy-config | trivy-image

.PARAMETER Source
    Dossier à scanner (gitleaks/semgrep/trivy-fs/trivy-config) OU nom d'image (trivy-image).

.PARAMETER OutFile
    Chemin du rapport JSON de sortie (sur E: autorisé).

.EXAMPLE
    .\Invoke-SecurityScan.ps1 -Tool gitleaks -Source "E:\...\vulnerable-environment" -OutFile "E:\...\security\gitleaks\report.json"
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('gitleaks','semgrep','trivy-fs','trivy-config','trivy-image')]
    [string]$Tool,
    [Parameter(Mandatory)][string]$Source,
    [Parameter(Mandatory)][string]$OutFile
)
$ErrorActionPreference = 'Stop'

# Zone de transit sur C: (partagée avec Docker)
$stage = Join-Path $env:LOCALAPPDATA ("Temp\secscan\" + [Guid]::NewGuid().ToString('N').Substring(0,8))
$null = New-Item -ItemType Directory -Force -Path $stage
$outDir = Join-Path $stage 'out'
$null = New-Item -ItemType Directory -Force -Path $outDir
$reportName = 'report.json'

try {
    if ($Tool -ne 'trivy-image') {
        # Copier la cible (hors .git / volumineux) vers la zone de transit
        $srcDir = Join-Path $stage 'src'
        $null = New-Item -ItemType Directory -Force -Path $srcDir
        Write-Host "[*] Staging $Source -> $srcDir" -ForegroundColor Cyan
        robocopy $Source $srcDir /E /XD .git node_modules /NFL /NDL /NJH /NJS /NP | Out-Null
    }

    Write-Host "[*] Exécution de $Tool via Docker..." -ForegroundColor Cyan
    # Les outils écrivent des bannières sur stderr et peuvent sortir en code != 0
    # lorsqu'ils TROUVENT des problèmes. Sous $ErrorActionPreference='Stop', PowerShell
    # traiterait ce stderr comme une erreur fatale et interromprait le scan. On bascule
    # donc en 'Continue' autour de l'appel Docker : le succès est jugé sur la PRÉSENCE
    # du rapport JSON (Test-Path ci-dessous), pas sur stderr.
    $savedEAP = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    switch ($Tool) {
        'gitleaks' {
            docker run --rm -v "${srcDir}:/scan:ro" -v "${outDir}:/out" `
                zricethezav/gitleaks:latest detect --source=/scan --no-git `
                --report-format json --report-path "/out/$reportName" --exit-code 0 | Out-Host
        }
        'semgrep' {
            docker run --rm -v "${srcDir}:/scan:ro" -v "${outDir}:/out" `
                semgrep/semgrep semgrep scan --config=auto --json --output "/out/$reportName" /scan | Out-Host
        }
        'trivy-fs' {
            # -v trivy-cache: cache persistant (base de vulnérabilités téléchargée une seule fois)
            docker run --rm -v "trivy-cache:/root/.cache/trivy" -v "${srcDir}:/scan:ro" -v "${outDir}:/out" `
                aquasec/trivy:latest fs --scanners vuln,secret,misconfig --format json --output "/out/$reportName" /scan | Out-Host
        }
        'trivy-config' {
            docker run --rm -v "trivy-cache:/root/.cache/trivy" -v "${srcDir}:/scan:ro" -v "${outDir}:/out" `
                aquasec/trivy:latest config --format json --output "/out/$reportName" /scan | Out-Host
        }
        'trivy-image' {
            # Scan d'une image Docker : pas de staging, accès au socket Docker
            docker run --rm -v "trivy-cache:/root/.cache/trivy" -v "//var/run/docker.sock:/var/run/docker.sock" -v "${outDir}:/out" `
                aquasec/trivy:latest image --format json --output "/out/$reportName" $Source | Out-Host
        }
    }
    $ErrorActionPreference = $savedEAP

    $produced = Join-Path $outDir $reportName
    if (Test-Path $produced) {
        $null = New-Item -ItemType Directory -Force -Path (Split-Path $OutFile)
        Copy-Item $produced $OutFile -Force
        Write-Host "[+] Rapport : $OutFile" -ForegroundColor Green
    } else {
        Write-Warning "Aucun rapport produit par $Tool."
    }
}
finally {
    Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue
}
