# R27.8 — Publicação no GitHub

| item | valor |
|---|---|
| repositório | `alegrettiLeonardo/PRIMS-F` |
| branch | `feature/r27-8-upstream-regime-five-regime-stability` |
| base da branch | `1109b26` (HEAD da R27.7) |
| commits da rodada | `1109b26..f601de8`: 39 commits até a publicação dos documentos finais, mais os de acompanhamento da q23 |
| push | 2026-12-06, pelo git do Windows: o WSL não alcança o GitHub (`git -c safe.directory=* -C //wsl.localhost/…`). Branch nova, sem force push |
| Draft PR | **#10** https://github.com/alegrettiLeonardo/PRIMS-F/pull/10 |
| base do PR | `feature/r27-7-burr-dynamic-closure-conservative-junction` (PR #9, Draft, intacto em `1109b26`) |
| estado | Draft. **Sem merge**: nem do #9 nem do #10 |
| CI | PASS (Fortran 2018 operator verification, push 47621549972 e PR 47621595662) |
| bundle | `artifacts/primsf-r278-20261206/backup/r278_commits.bundle` no workspace do usuário (não versionado). Faixa `1109b26..branch`, precisa de `1109b26`. Restauração testada: clone em `1109b26` + fetch do bundle → HEAD idêntico e `git fsck` limpo |
| verificação antes do push | `git diff --check 1109b26..HEAD` limpo; nenhum arquivo > 0,5 MB; nenhuma credencial, referência protegida (PDF) ou dado pessoal além da autoria git; autoria `alegrettiLeonardo` em todos os commits |

## Conteúdo

- `scr/`: os opt-ins da R27.8. O padrão é bit a bit igual ao legado (REGRESSION_REPORT §1, §6, §8, §9).
- `audits/r27_8_upstream_regime_five_regime_stability/`: os 33 entregáveis e os gráficos (`plots/`), todos gerados
  de dados reais.
- `validation/diagnostics/ss1_mesh_20261123/evidence/r278/`: ferramentas, filas, saídas do classificador, recursos,
  linearizações e reprodutores.

Os resultados brutos das corridas (`~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r278`) ficam fora do repositório.
São dados científicos preservados no volume WSL, e nada foi apagado.

## Acompanhamento depois do push

- `67de499`: portão da q23 (7/8 contra a R27.4 por conjunto de referência; 8/8 contra a base da rodada; REGRESSION
  §9.1).
- Commit seguinte: resultados da q23b (KS_T4C07 DT4/N51/DT2: 3/3 COMPLETED, SS1; SS2_T4C07_CONVERGENCE §2.3,
  CRITICAL_FAILURES §3.10, REGRESSION §9).

Os dois foram enviados ao mesmo PR #10, sem force push. O bundle foi regenerado para a nova HEAD.
