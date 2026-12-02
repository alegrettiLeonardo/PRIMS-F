# R27.5 — STATUS (memória persistente da rodada)

Atualizado: 02/12/2026, fim da rodada (encerrada por parada de emergência de espaço em C:).

## Git

- Worktree `~/Documentos/PRIMS-F-ss1-mesh-20261123`, branch `feature/r27-5-stratified-closure-acoustic-wave`, de
  `1adae47` (R27.4).
- `f6309fa` código (opt-in: `INTEGRAL`, decisão G0, recurso do Jacobiano reverso, `MIXTURE`, cronômetros).
- Documentos e gráficos no commit seguinte; handoff (`docs/CODEX_HANDOFF_STATE.md`) no último.
- Bundle `artifacts/primsf-r27-20261130/backup/r275_commits.bundle` (repositório Windows `rotordin_frontend`; precisa
  de `1adae47`). Sem push, sem merge.

## Binários e resultados

- Raiz: `~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r275/` (`runs/`, `logs/`, `build_*`).
- `build_h/bin/prims_f`: binário das corridas desta rodada (recurso unilateral sempre ligado).
- `build_i/bin/prims_f`: código final (`f6309fa`), recurso só com opções R27.5. **Usar este daqui em diante.**
- Scripts auxiliares de lançamento estavam no *scratchpad* da sessão e foram apagados pela limpeza automática do
  Windows; os comandos estão descritos nos documentos (`qchk`: `cmp` de todos os arquivos de dados + filtro das linhas
  novas de `run_status`).

## Gates

| gate | estado |
|---|---|
| P0 recursos / baseline / T3C02 / pytest | feito; `STORAGE_CAPACITY = FAIL`; pytest 150 + 22 |
| P1 causa de 102,165 s | `PROVEN` (quadratura `PIECEWISE`); `INTEGRAL` implementada |
| P1 atrito C¹ / Churchill | não causais → `NOT_RUN` |
| P2 H7R BDF2 | `MIXTURE`: 167/320 → 4/86 falhas; T3C05 BDF2 9624 em 44,703 s |
| P2 Jacobianos quad / λ₂ / MUSCL gás | `PARTIAL` (sem testes dirigidos) |
| P3 cronômetros por configuração | medidos (T3C05); otimizações e N401 `NOT_RUN` |
| P4 corridas desde t = 0 | T3C02 `INTEGRAL` trava em 231,8 s; demais `NOT_RUN` |
| P5 regressão | 7/8 idênticos; 1 proposta recusada diferente → corrigido no código; **confirmação pendente** |
| testes unitários | 47/47 (código final, `--timeout 600`) |

## Bloqueio físico identificado

Perda de hiperbolicidade do fechamento estratificado ao longo de ondas de compressão fortes com gás escoando para
montante junto à junção (T3C11 102,404 s; T3C05 41,084 s). Decisão do usuário: representar a transição estratificado →
intermitente no oleoduto junto à junção (p. ex. estratégia C com critério físico) ou restringir o domínio.

## Próxima sessão — primeira coisa a fazer

1. Confirmar que o Windows foi reiniciado e C: ≥ 5 GiB com folga.
2. `QR_i_GFH_T3C05`: deck de `r274/runs/X_T3C05_GFH` com `build_i/bin/prims_f`; comparar com `cmp` todos os arquivos
   de dados com a referência; esperado: idênticos.
3. Não repetir: causa de 102,165 s; varreduras de raízes; custo da curva integral.
