## 1. P−1 — Segurança operacional

### 1.1 Backup da R24 (P−1.1) — PASS

`rotordin_frontend/artifacts/primsf-r25-20261127/backup/` (NTFS do C:, fora do VHDX; 241 MB):

| Item | Conteúdo | Verificação |
|---|---|---|
| `prims-f-r25-incremental.bundle` (77 MB) | histórico Git desde o bundle verificado da R24 (pré-requisitos = refs da R24): `9046dd2`, `39c461a`, `ce88f12` e o restante | restauração **R24 + R25** num repositório vazio, `git fsck` sem erro, 16 refs restauradas = refs do backup, 22 HEADs de worktree restauráveis, `module_simulate_pipe_riser.f90@ce88f12` com o mesmo SHA256 |
| `r25-essential.tar.gz` (136 MB) | todos os arquivos < 2 MB da R24, todos os estados de restart/checkpoint/rejeitados de R19–R22 e R24, **todos os 119 binários** `prims_f_*` | 4997/4997 membros comparados com a origem por SHA256 (sem extrair): idênticos |
| `toolchain.txt` | `ldd` do binário final, versões de libgfortran/LAPACK/OpenBLAS/libc, gfortran 13.3 | — (a reprodutibilidade bit a bit dos CSV depende dessas bibliotecas dinâmicas) |
| `worktrees/` | status, diff e não rastreados das worktrees com trabalho não versionado | — |
| `scratchpad-r24-r25.tar.gz` | scripts das rodadas 24–25 (Temp do Windows) | listagem |
| `reference_pdfs_r25.sha256` | Montgomery 2002 (`d5a5db2f…`) | — |
| `UNPROTECTED_RAW_r19_r24.tsv` / `_summary.txt` | inventário classificado (§ 1.3) | — |
| `SHA256SUMS` | 32 arquivos | OK; o backup da R24 continua verificando |

Log: `artifacts/primsf-r25-20261127/logs/verify-*.log` (RESULT PASS).

### 1.2 Armazenamento (P−1.2) — orçamento seguro definido; campanhas pesadas BLOQUEADAS

| Grandeza | Valor (27/11, 16:20–17:15) |
|---|---|
| C: livre | 10,8–12,9 GB, com quedas externas até **3,3 GB** (16:37) |
| pagefile (alocado) | 17,9 → 22,1 GB (pico histórico 27,8 GB) |
| carga comprometida do Windows | 40,7–43,9 de 50,0–53,0 GB |
| VHDX weg-linux | 236 356 MB (inalterado em toda a R24 e R25) |
| ext4 usado | 199,0–199,5 GB → folga do VHDX ≈ 37 GB (as corridas gravam nela sem crescer o C:) |
| memória WSL disponível | 12,4 GB |

Critério de lançamento do guarda (R24, mantido): orçamento = C − 5120 − 512 − max(pico do pagefile − alocado, pior
taxa × 60 s) − crescimento do VHDX. Pior taxa em janela de 2 min aprendida na R24: 106 MB/s → **campanhas pesadas exigem
C: ≥ ≈ 12 GB**; nesta rodada o C: ficou quase sempre abaixo disso e caiu a 3,3 GB num surto externo. Por isso **nenhuma
campanha pesada foi iniciada** (N401, retomada N101 Δt 0,03125, mapas). Classe LIGHT (definida por pegada de disco):
fixtures e corridas de saída compacta (< 100 MB, gravadas na folga do VHDX, sem crescimento do C:), no máximo 2
simultâneas, permitidas enquanto C: > piso + reserva + 2 GB, sempre sob o guarda. Armazenamento alternativo: X:
(`\\brjgs090\development$`, compartilhamento corporativo de desenvolvimento: APPS/BACKUP/ORACLE) e Q: (DFS corporativo)
**não têm pasta pessoal ou do projeto e não foram usados** sem autorização específica. Nenhuma exclusão, fstrim,
diskpart, compactação, shutdown do WSL ou alteração administrativa foi feita. A regularização (compactação do VHDX,
≈ 37 GB recuperáveis, procedimento da R23) depende de autorização do usuário.

### 1.3 CSV brutos (P−1.3) — essenciais protegidos fora do VHDX; meio físico independente BLOCKED

Inventário R19–R24 dos arquivos > 2 MB fora dos estados: 1175 arquivos, **12,2 GB** (r19 2,22; r20 0,58; r21 1,43;
r22 2,90; r23 1,52; r24 3,50 GB); por tipo: fields 5,3 GB, conservation 2,0, boundary_conditions 1,3, global_balance 0,9,
monitor 0,7 GB, demais < 0,5 GB cada. Classificação: **insubstituíveis** = binários, decks/manifestos, estados de restart
e o registro do toolchain (todos no backup); **reproduzíveis** = todos os CSV (cada corrida é determinística e bit a bit
reprodutível a partir de binário + deck + restart, demonstrado nas regressões R20–R25, condicionado às bibliotecas de
`toolchain.txt`); **necessários aos relatórios** = séries de monitor/equipamento das corridas citadas (cópia comprimida
em `evidence/`); **redundantes** = cópias de pack Git do teste de restauração (`*.pack`, 0,12 GB). Os insubstituíveis
estão fora do VHDX, mas no mesmo disco físico: um meio realmente independente exige um destino autorizado (BLOCKED).

### 1.4 Guarda (P−1.4) — PASS

`guard25.sh` (lógica do `guard24d` + teto de campanhas pesadas `MAXHEAVY` = 1 e classe `MAXLIGHT` = 2) e `slot25.sh
HEAVY|LIGHT` (lançamento sob trava compartilhada). Auditoria das duas paradas preventivas da R24 (09:26: três corridas,
retomadas por restart; 13:37: duas corridas, relatadas como parciais) — ambas causadas por picos externos de carga
comprometida (pagefile 12,5 → 18,9 e 17,5 → 23,7 GB), sem crescimento do VHDX. Teste R25 (instância própria, queda
**simulada** 20 000 → 5 400 MB, disco real intocado): parada preventiva, só o solver alvo morto (PID 358197), guarda de
produção ativo; retomada pelo `restart_step6709.dat` atômico **bit a bit** contra a referência ininterrupta da R24
(monitor, conservation, fields, boundary_conditions, junction_transmission, checkpoint). Evento real às 16:37: o
guarda registrou EMERGENCY (C: 3,3 GB; nenhum solver rodando, nada morto) — `incidents/DISK_EMERGENCY_20261127T1637.txt`.
Lições operacionais: um `wsl.exe` que inicia um daemon `setsid` pode não retornar (usar `timeout` ou segundo plano); a
pior taxa deve ser medida na mesma janela (2 min) usada pelo guarda.
