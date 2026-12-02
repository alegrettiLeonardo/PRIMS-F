# R27.5 — Reconciliação da coleta do pytest (P0.4)

## Fatos (`pytest --collect-only`, árvore `1adae47`)

| execução | coletados | erros de coleta | resultado |
|---|---|---|---|
| `python3 -m pytest tests` (como na R27.4) | 134 | **3** (`test_apparent_order`, `test_boundary_series_audit`, `test_burr15_campaign_analysis`) | — |
| `PYTHONPATH=scripts python3 -m pytest tests` | **150** | 0 | **150 passed** |
| `validation/diagnostics/ss1_mesh_20261123` (`test_make_deck`, `test_preflight`) sem `PRIMS_BIN`/`PRIMS_BASE` | 22 | 0 | 21 passed, 1 skipped (`PRIMS_BIN/PRIMS_BASE not set`) |
| idem com `PRIMS_BIN` e `PRIMS_BASE` | 22 | 0 | ver `REGRESSION_REPORT.md` |

## Causa

Os três módulos de teste importam `apparent_order`, `audit_boundary_series` e `analyze_burr15_campaign`, que **existem**
em `scripts/` (adicionados nos commits `9c8a1c86`, `1db6ec53`, `e607eafc`). Os testes supõem `scripts/` no caminho de
importação; as rodadas anteriores executavam com esse caminho (R27.2: "150 passed" e "22 passed",
`audits/r27_2_…/evidence/regression/pytest.log`).

**Correção do relato da R27.4**: a afirmação "os módulos importados não existem nesta árvore" estava **errada**; a R27.4
rodou sem `PYTHONPATH=scripts` e excluiu os três módulos com `--ignore`. Nenhum teste foi removido, renomeado ou
marcado; a contagem 150 + 22 é a mesma da R27.2.

## Procedimento adotado (sem alterar testes)

`PYTHONPATH=scripts python3 -m pytest -q tests` e, no diretório de diagnóstico, `PRIMS_BIN=<binário> PRIMS_BASE=<deck>
python3 -m pytest -q .`. Uma solução permanente (um `conftest.py` que adicione `scripts/` ao caminho) mudaria a
organização do repositório; não foi feita.

`PYTHON_COLLECTION_GATE = PASS` (150/150 coletados e aprovados; 22/22 coletados).
