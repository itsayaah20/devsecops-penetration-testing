# DEMONSTRATION PIPELINE FAIL -> PASS (P5)
Preuve que le gate CRITICAL bloque une vuln puis laisse passer la correction.

| Exécution | Commit | PyYAML | Gate CRITICAL | Run |
|---|---|---|---|---|
| 1 FAIL | vulnérable | 5.1 | ECHEC (3 CVE) | 52022796066 |
| 2 PASS | corrigé | 6.0.2 | SUCCES | 52023132303 |

URLs:
- Fail: https://github.com/itsayaah20/devsecops-penetration-testing/actions/runs/52022796066
- Pass: https://github.com/itsayaah20/devsecops-penetration-testing/actions/runs/52023132303
