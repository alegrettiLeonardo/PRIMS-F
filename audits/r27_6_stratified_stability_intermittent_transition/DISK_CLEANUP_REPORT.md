# R27.6 — Limpeza segura do disco (P0)

Autorização: limpeza segura de temporários e obsoletos do PRIMS-F (enunciado R27.6). Nenhuma remoção de código-fonte,
`.git`, commits/branches/worktrees, bundles, checkpoints únicos, resultados não reproduzidos, baselines R26–R27.5,
T3C02, fixtures, decks, referências, scripts, documentos pessoais ou arquivos de outros projetos. Sem `git clean`,
`git reset --hard`, `git prune`, compactação de VHDX, `fstrim`, `diskpart`, desligamento do WSL ou mudança de pagefile.

## 1. Inventário e ação

Inventários completos: `evidence/cleanup/inventory_objects.tsv.gz` (6889 arquivos, tamanho e caminho) e
`evidence/cleanup/inventory_pycache_dirs.txt` (60 diretórios).

| CAMINHO | TAMANHO | CLASSIFICAÇÃO | JUSTIFICATIVA | AÇÃO | ESPAÇO RECUPERADO |
|---|---|---|---|---|---|
| `~/Documentos/PRIMS-F-ss1-mesh-results-20261123/**/build*/tmp/**/*.o, *.mod` (diretórios de compilação das rodadas R20–R27.5) | 188,4 MB (4385 arquivos) | TEMPORÁRIO REPRODUZÍVEL | objetos intermediários de compilação; os binários (`bin/`) e as fontes foram mantidos; recompiláveis bit a bit (identidade provada para f6309fa) | removidos | 188,4 MB (ext4) |
| `~/Documentos/PRIMS-F-ss1-mesh-20261123/tmp/**/*.o, *.mod` | 18,7 MB (405) | TEMPORÁRIO REPRODUZÍVEL | `make` recria | removidos | 18,7 MB |
| `tmp/**/*.o, *.mod` de 27 worktrees antigos (`PRIMS-F-r20-regr`, `-p0p1-*`, `-numerics-*`, `-burr15-*`, `-boundary-*`, `-qualification*`, `-chexal`, `-baseline-*`, `-comparison*`, …) | 46,0 MB (2099) | TEMPORÁRIO REPRODUZÍVEL | idem; worktrees, fontes e `.git` intactos | removidos | 46,0 MB |
| 60 diretórios `__pycache__` nesses worktrees | ≈ 22 MB | CACHE | recriados pelo Python | removidos | ≈ 22 MB |
| VHDX `ext4.vhdx` do weg-linux (236 356 MB) | — | ESSENCIAL WSL | proibido compactar | mantido | 0 |
| `pagefile.sys` (18 719 MB) | — | ESSENCIAL WINDOWS | proibido | mantido | 0 |
| bundles R27–R27.5, baselines, resultados das rodadas, PDFs de referência | — | PROTEGIDO | enunciado | mantidos | 0 |

Total liberado no ext4: **275 239 424 bytes** (225 364 197 376 → 225 088 958 464 bytes usados;
`evidence/cleanup/ext4_before.txt`, `ext4_after.txt`) = 0,275 GB = 0,256 GiB.

## 2. Efeito no C:

| momento | C: livre (GiB) | C: livre (GB) | VHDX | pagefile |
|---|---|---|---|---|
| após o reinício, antes da limpeza (09:5x) | 20,95 | 22,49 | 236 356 MB | 18 719 MB |
| após a limpeza (10:00) | sem ganho mensurável | — | 236 356 MB | 18 719 MB |
| 10:36 | 14,27 | 15,32 | 236 356 MB | 18 719 MB |
| 10:45 | 13,44 | 14,43 | 236 356 MB | 18 719 MB |

* **Espaço recuperado no C: = 0** (esperado e documentado desde a R22: remoções dentro do WSL não encolhem o VHDX
  dinâmico; o espaço liberado no ext4 é reutilizado pelo próprio WSL).
* A queda de ≈ 7,5 GiB entre 09:56 e 10:45 ocorreu com VHDX e pagefile **constantes**: consumo do lado do Windows,
  fora do PRIMS-F. Arquivos grandes recentes encontrados no perfil: instaladores em `AppData\Local\Temp\1`
  (KiroSetup 352 MB, CodeSetup 270 MB), `.ost` do Outlook (2,1 GB), histórico de outra ferramenta; o restante não é
  visível sem privilégio (cópias de sombra/`vssadmin` exigem administrador — não executado, por restrição).
  Medição posterior (2 min): o WSL gravou 11 MiB e o C: perdeu 18 MiB (≈ 0,5 GiB/h), taxa compatível com operação
  normal.
* Metas: 20 GiB livres **não atingida**; acima do alerta de 10 GiB durante toda a rodada (supervisor `guard276.sh`
  impede novos lançamentos abaixo do alerta e para tudo abaixo de 5 GiB).

Recomendação ao usuário (ação administrativa, não executada): verificar no Windows o crescimento de cópias de sombra/
pontos de restauração e de caches de atualização; liberar instaladores antigos de `AppData\Local\Temp`.

Status: `DISK_CLEANUP = PASS (seguro; ganho no C: nulo por construção)`; `DISK_TARGET_20GIB = NOT_MET`.
