# R27.6 — Publicação no GitHub

| item | valor |
|---|---|
| repositório | `alegrettiLeonardo/PRIMS-F` (público) |
| `git pull`/`fetch` | `origin/main` = df7f201 (merge do PR #6), ancestral da branch; nada a integrar |
| branch publicada | `feature/r27-6-stratified-stability-intermittent-transition` (com upstream, sem force) |
| commits acima de `main` | R27 → R27.6 (as branches R27.1–R27.5 nunca foram publicadas; vão nesta branch) |
| verificação pré-push | `git diff --check` limpo; sem PDFs, executáveis, objetos de compilação, credenciais ou e-mails no diff; binários = figuras PNG e evidências `.gz` pequenas |
| SHA local = remoto | sim, a cada push (ver abaixo) |
| PR | #7 (https://github.com/alegrettiLeonardo/PRIMS-F/pull/7): aberto como Draft; **mergeado pelo dono do repositório** em 2026-12-02 16:02:45 UTC (merge 0824aa3, head 756d259). #8 (https://github.com/alegrettiLeonardo/PRIMS-F/pull/8): Draft de acompanhamento com os commits posteriores |
| CI | 756d259: FAIL (TIMEOUT de teste, abaixo); 7366ee8: **PASS** |
| merge | **não realizado pelo agente**; o PR #7 foi mergeado pela conta do dono do repositório; o PR #8 permanece Draft |

## Resultado

1. **Primeiro push** (`756d259`, local = remoto = `756d2599c6f9ac15bd990cc00a68f0ec01ce991f`), PR Draft #7 aberto
   para `main`. CI (runs 46920726662 push e 46920800546 pull_request): **48/49** — `test_kinematic_reservoir` com
   TIMEOUT. O teste (870 339 verificações, ≈ 270 s locais) existe desde a R27.2 e excede o orçamento padrão de
   180 s do `run_unit_tests.py` no runner. Esta é a primeira publicação das rodadas R27.1–R27.6 no CI.
2. **Correção** (`7366ee8`): `make test` passa `--timeout 600`, o mesmo orçamento das qualificações locais. É um
   orçamento de parede; nenhuma tolerância numérica muda. Push sem force (local = remoto =
   `7366ee8cd7ac8db359208a647c4c4cf9d18c2b20`). CI run 46922470318: **PASS** (49/49 com verificações de execução,
   123 testes de salvaguardas OK).
3. **Fechamento da rodada** (commit seguinte: janela estendida T3C11, detector de fases, documentos, manifesto): push
   sem force. O SHA final e o estado do CI estão no relatório da sessão e em `docs/CODEX_HANDOFF_STATE.md`.
4. **Merge do PR #7**: feito pela conta do dono do repositório (`alegrettiLeonardo`) em 2026-12-02 16:02:45 UTC, com o
   head em 756d259 (merge 0824aa3 em `main`), **não pelo agente**. Por isso o CI da `main` em 0824aa3 falha pelo mesmo
   TIMEOUT de teste do item 1: a correção 7366ee8 é posterior ao merge.
5. **PR #8** (https://github.com/alegrettiLeonardo/PRIMS-F/pull/8, Draft, base `main`): leva 7366ee8, 9687d83 e esta
   correção documental. O CI da branch em 9687d83 é PASS (run 46925702331, 49/49). **Sem merge pelo agente.**
