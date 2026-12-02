# R27.6 — Qualificação de backups, restauração e identidade binária (P0)

(Consolida também `OPERATIONAL_SAFETY.md`.)

## 1. Bundles R27 → R27.5

Restauração num clone isolado e descartável (`/tmp`, clone de `main` df7f201), sem tocar no repositório de trabalho:

| verificação | resultado |
|---|---|
| `git bundle verify` + `fetch` de todos os bundles (r27_start … r275) | todos aplicados |
| HEAD restaurado | 8c6bccf (= `feature/r27-5…` original) |
| árvore | ea439af0 — **idêntica** à do worktree original |
| `git fsck --full` | rc 0 |
| commits acima de `main` | 28 |
| manifestos sha256 dos backups | OK (uma linha com formato irregular gera aviso de `sha256sum -c`, sem falha de arquivo) |
| tarball R26 | 773 entradas listáveis |

Status: `BACKUP_RESTORE = PASS`.

## 2. Identidade binária

Recompilação limpa de f6309fa (gfortran 13.3.0, flags de release `-O2`, sem fast-math) → sha256 `b7f3b261c8c2c146…`
= `prims_f_r275_i` usado nas corridas R27.5. Status: `BINARY_IDENTITY = PROVEN`.

Binários desta rodada (fora do repositório, `$RES/bin`): `prims_f_r276_k` (código final: opções `stratified_stability`
e `interfacial_velocity_transition`), sha256 `7a4db93d9611b43f…`. (`build_j`, intermediário sem a variante MONOTONE,
não foi usado em corridas.)

## 3. Segurança operacional

| controle | implementação |
|---|---|
| supervisor | `evidence/r276/tools/guard276.sh` em segundo plano; arquivos `STOP_PREVENTIVE`/`STOP_EMERGENCY`; `MAXHEAVY` |
| limiares C: | alerta 10 GiB (nenhum lançamento novo), emergência 5 GiB (parada) — `env276.sh: may_launch` |
| uma corrida pesada por vez | `may_launch` recusa se outro `prims_f` está ativo; filas `qreg276.sh`, `q8.sh` |
| corridas | sempre via `run_preflight.sh` (manifesto + `run_guarded.py` com janela de avanço mínimo e limite de parede) |
| scripts | arquivos versionados executados com `bash` (sem heredoc aninhado em `wsl.exe`), CRLF removido |
| proibições respeitadas | sem compactação de VHDX, `fstrim`, `diskpart`, `wsl --shutdown`, mudança de pagefile, `grep -o` em arquivos grandes |
| eventos | C: mínimo observado ≈ 13 GiB (acima do alerta); nenhuma parada de emergência |

Status: `OPERATIONAL_SAFETY = PASS`.
