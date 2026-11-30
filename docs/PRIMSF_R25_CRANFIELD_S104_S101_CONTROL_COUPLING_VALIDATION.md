# PRIMS-F — Rodada 25: reconstrução da instalação de Cranfield, controle S104/S101 acoplado e validação física do SS1

Data: 27/11/2026. Worktree `~/Documentos/PRIMS-F-ss1-mesh-20261123`, branch
`implementation/ss1-mesh-muscl-countercurrent-20261123`. Sem push, merge ou alteração da `main` (`f3717dd`) e do PR #5.
Commits locais: `52c2936` (modelo `separator_model='CRANFIELD'`, opt-in, com teste unitário e
`baselines/R24_SS1_BASELINE.json`) e o commit deste relatório. Binário final `prims_f_r25_final` (SHA256 `5dc7636c…`,
recompilado do HEAD `52c2936` com árvore limpa: **idêntico** ao binário de campanha `prims_f_r25b`). Resultados brutos em
`RES/r25` (`RES = ~/Documentos/PRIMS-F-ss1-mesh-results-20261123`); evidências versionadas em
`validation/diagnostics/ss1_mesh_20261123/evidence/r25/` (`SHA256SUMS`). Referência principal: Montgomery, J. A. (2002),
tese de doutorado, Cranfield University (PDF local, SHA256 `d5a5db2f…`; página impressa = índice do PDF − 18), lida
diretamente; nenhum trecho extenso transcrito. `AGENTS.md` não existe na worktree (verificado); valem as restrições do
pedido e as das rodadas anteriores.

## 0. Resumo

1. **Instalação reconstruída a partir da tese (P1).** Tabela de 43 parâmetros com fonte, página, incerteza e status: S104 (cilindro de
   0,5 × 0,5 m com tampos semielípticos de 76,2 mm, V_s = 0,11812 m³, span de nível 0,50 m derivado do d/p 0–4,905 kPa,
   controlador PID 452+ na Camflex V126), S101 (trifásico, pressão por Masoneilan 2700 + Camflex no vent de ar, volume
   não publicado), linha de gás S104 → FG3 → recombinação → S101, alimentação (C101 → T103 2,54 m³ → V113 estrangulada
   pela Eq. 3.32 → medição). A instalação é a mesma do BBN/Wordsworth (oleoduto de 57,4 m a −2°, D 52,5 mm, separador de
   topo com d/p de nível e válvula atuada), mas a alimentação **não** é transferível: Montgomery impõe o estrangulamento;
   no BBN as vazões de entrada oscilaram. Volumes do S101, ganhos, tempos integrais, curvas das válvulas e excesso de gás
   V_EG: **UNKNOWN**.
2. **Modelo acoplado S104 + S101 com controle de nível e de pressão implementado (P2.1–P2.3, opt-in).** Estados por vaso,
   relação nível–volume exata, linha de gás isentrópica reversível, PID com anti-windup por back-calculation, curso
   físico e atuador; resolvido **dentro** da condensação estática do fluxo de saída (nenhum desacoplamento), com o
   esquema do passo (Euler/BDF2). Teste unitário de 136 417 verificações (ordem 1,00 / 2,00–2,03, conservação 3·10⁻¹⁶),
   balanço acoplado ≤ 2,6·10⁻¹² kg, Jacobiano auditado (1,2·10⁻⁶), restart **bit a bit** em Euler e BDF2, inclusive
   através de um ciclo completo com blowdown e remapeamento de saída.
3. **DOE incremental (P2.5, parâmetros sintéticos, nada ajustado).** Cada equipamento de topo encurta o ciclo em
   relação à pressão constante (77,2 s): colchão do S104 −1,7 s, S101 de 2 m³ −4,6 s, PI de nível +2,2 s, PI de
   pressão ≈ 0; com eles 65,5 ≤ T ≤ 75,6 s, ΔP_b 0,17–0,20 bar, P_s p-p 0,002–0,015 bar (medido: 0,112). Só uma
   combinação (volume do S101, ganho de nível, perda da linha de gás) é identificável pelas observáveis do ciclo; o
   controle de pressão não é. A alimentação estrangulada (Eq. 3.32) é bit a bit igual à vazão constante.
4. **Achado principal: o volume da alimentação.** Um volume entre a V113 crítica e o oleoduto (sintético: 0,01 m³,
   10 kPa) alonga o ciclo para 82,07 s (+12,3 %), e a vazão de gás de entrada passa a oscilar com a fase medida no BBN
   (máximo +42 % 1,7 s antes do mínimo de P_b, contra +26…+41 % a 2,5–5,7 s; mínimo 14,1 s depois, contra 12,6–15,8 s).
   A hipótese de capacidade aditiva foi **refutada** pelas previsões registradas antes das corridas: 0,02 m³ dá
   82,96 s (previsto ≈ 90) e 20 kPa dá 77,82 s (previsto ≈ 82). O acréscimo de período acompanha a massa trocada pelo
   volume através da restrição em cada ciclo; nenhum ponto reproduz período e amplitude da vazão ao mesmo tempo (E7e
   tem a amplitude medida, +27 %/−16 %, com 77,8 s).
5. **SS1 autônomo × experimento (P2.6): FAIL quantitativo / EXPLORATORY.** E6: T = 73,05 s (exp. 85,6; BBN 80,4),
   ΔP_b = 0,190 bar (0,51; 0,22); E7c: 82,07 s, 0,207 bar. A fração de líquido perdida pelo riser no blowdown é
   0,13–0,20 em todos os 17 casos (≈ 0,47 no experimento): o déficit de amplitude está no oleoduto–riser, não nos
   equipamentos; a proximidade do período de E7c/E7d não é validação.
6. **P0.** Baseline R24 em 7 grupos (38 corridas, casos BBN identificados); acoplamento conservativo; P0.4: a armadilha
   de underflow mostra o primeiro underflow em 55,94 s com `WAVE` e nenhum em 70 s com `GAS`; do estado da falha, o
   primeiro é α² no Jacobiano de Bendiksen; correção da R24 (U2 = 4,5·10⁻²⁹³ é normal, não denormal).
7. **P4.1 Chexal: BLOCKED com evidência nova.** O estado crítico é a fronteira j_l → 0⁻ com j > 0; Bhagwat–Ghajar (2014)
   é bem definido e monótono do lado cocorrente e **indefinido** para j_l < 0 (potência (1 − x)^1,5 com x > 1), como o
   Chexal; pelo critério de Laplace do próprio B&G, 52,5 e 19 mm estão no mesmo regime de Froude (corrige a R24). Lazy-S
   (P4.4): Caso A extraído; NOT_IMPLEMENTED (geometria por polilinha e frentes múltiplas). P3.2–P3.5, P4.5:
   NOT_VERIFIED/NOT_IMPLEMENTED — campanhas pesadas bloqueadas pelo critério de disco (C: entre 3,3 e 12,9 GB).
8. **Operação (P−1).** Backup verificado (restauração Git R24 + R25, 4997 membros, 119 binários); 12,2 GB de CSV brutos
   classificados (reproduzíveis); meio independente BLOCKED (só compartilhamentos corporativos); guarda qualificada
   por queda simulada com retomada bit a bit; surto externo real às 16:37 (C: 3,3 GB) sem perda.
9. **Regressões PASS:** binário final idêntico ao de campanha; 40/40 testes Fortran, pytest 123 + 22; caminho padrão
   byte-idêntico; opções R13–R24 (inclusive `DYNAMIC`, `VALVE` e `GAS` da R24), baseline R18, restart Euler/BDF2 e
   livro-razão dos remapeamentos bit a bit.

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

## 2. P0 — Consolidação da R24

### 2.1 R24_SS1_BASELINE (P0.1) — PASS

`baselines/R24_SS1_BASELINE.json` (gerado por `tools/p01_r24_baseline.py`, sem corrida nova): commits `9046dd2`,
`39c461a`, `ce88f12` e `main` intocada; SHA256 completo de todos os binários `prims_f_r24*`; toolchain (gfortran 13.3,
OpenBLAS/LAPACK); sete grupos com 38 corridas de referência, todas com manifesto (SHA256 do manifesto, run_uid, git
sha, binário e seu SHA256, SHA256 do deck e do corpo do deck, deck base, parâmetros efetivos lidos pelo solver,
opções, estado inicial/restart, término e tempo alcançado):

| Grupo | Corridas | Observação |
|---|---|---|
| 1 EOS histórica | R4w_DEFAULT, R4w_SUB17, R4w_LIM18, R4w_BEN_T30 | regressão final R24 (R18/R22 robusto) |
| 2 Burr, contornos constantes | BCREF_E_N51, T2_F_dt0.0625, T4_E/F_dt0.015625, S3_F/H_N201, P04_9621_EXT | estado de 414 s e convergência |
| 3 contornos tabelados R23 | DOE_C1…C4 | Fig. 10 digitalizada |
| 4 equipamentos genéricos R24 | S_SEP_*, S_FEED_*, SM_* | sensibilidade sintética |
| 5 DOE D1–D4 | D1_CONST, D2_SEP, D3_FEED, D4_BOTH | |
| 6 FLUX/GAS | P11W_FLUX_GAS, P11W_EXT, P11X_FG, P11X_FW, G1_BCREF_GAS | |
| 7 casos BBN adicionais | IND_T4C8 (+_R), IND_T4C11 | **Tabela 4 do BBN 2010, casos 8 e 11** (catenária de Wordsworth) |

### 2.2 EQUIPv01 e o novo registro CRANv001 (P0.2) — PASS

O restart dos equipamentos guarda os estados n e n−1 (histórico BDF2), as pressões aceitas, os acumuladores do balanço
acoplado e os coeficientes (recusa arquivo de outro modelo ou parâmetros diferentes). O modelo novo acrescenta o
registro `CRANv001` (estados n e n−1 de M_g104, M_l104, M_g101, integral e filtro do PID de nível, posição da V126,
integral do PI de pressão, posição da válvula de vent, p_S101 aceita; coeficientes K_v, C_g, C_v, p_sp, V_s, z₀),
gravado depois do `EQUIPv01` e exigido quando `separator_model='CRANFIELD'` (um arquivo `DYNAMIC` é recusado pela
diferença de coeficiente; um arquivo `CRANFIELD` lido por outro modelo é recusado pela marca de fim). Verificação com
o binário r25b (`analysis/q25_summary.txt`):

| Caso | Retomada | Resultado |
|---|---|---|
| Euler, 414 → 444 s | do 3º arquivo de restart (passo 6805) | monitor, equipment, **cranfield**, conservation, fields, boundary, junction, checkpoint **bit a bit** |
| BDF2 + RESTART, 414 → 444 s | idem | idem **bit a bit** (inclui histórico BDF2 dos controladores) |
| ciclo completo com blowdown e remapeamento de saída | de vários arquivos da corrida E6 | ver § 4.5 |

### 2.3 Acoplamento conservativo (P0.3) — PASS

Balanço acoplado (sistema = oleoduto–riser + S104 + S101; entradas: alimentação; saídas: vent e V126) com o esquema do
passo: máx. |erro| 6,8·10⁻¹³ kg (líquido) e 1,4·10⁻¹³ kg (gás) em Euler; 2,6·10⁻¹² / 5,4·10⁻¹⁴ kg em BDF2 (30 s com
golfada). Fluxo da face de saída = entrada do S104 (mesmo número, condensação estática); linha S104 → S101 e
S101 → vent com sinais opostos nos dois vasos; teste unitário: inventário = Σ(entrada − saída) discreto a 3·10⁻¹⁶
(Euler) e 7·10⁻¹⁶ (BDF2) relativos. Jacobiano por DF do resíduo completo a 436 s (306 colunas, nenhuma falha): máx.
relativo 1,24·10⁻⁶ (erro da própria referência 3,3·10⁻⁵), células de contorno 4,1·10⁻¹⁰ — mesma ordem da R24
(8,3·10⁻⁷ com o separador genérico, 1,4·10⁻⁶ com contorno constante). O momento distribuído não é alterado: os
equipamentos atuam só na pressão de saída e nos fluxos de massa da face (o remapeamento de saída transfere massa
para o S104, contabilizada).

### 2.4 Opção GAS (P0.4) — mecanismo documentado; correção da R24

1. **Correção da R24.** Na falha 3625 da fixture P11V (66,5668 s) a primeira célula do riser tem U2 = 4,5·10⁻²⁹³ e
   α ≈ 1,2·10⁻²⁸⁹: são números binary64 **normais** (mínimo normal 2,2·10⁻³⁰⁸); a R24 os chamou de "denormal" e
   atribuiu a falha ao "underflow" do estado — impreciso. O estado é representável; o que perde representabilidade
   são grandezas derivadas, proporcionais a α vezes outras grandezas pequenas.
2. **Experimento de armadilha (novo).** Variante de diagnóstico (cópia dos fontes; a worktree não foi tocada) com
   `ieee_set_halting_mode(ieee_underflow, .true.)` ativado só no início do laço temporal (uma armadilha global dispara
   no `exp(−x²)` benigno da perturbação inicial, `main.f90:768`):

   | Corrida (P11V desde t = 0, EOS histórica, FLUX + 4 correções da R23) | Primeiro underflow do laço | Resultado |
   |---|---|---|
   | limite `WAVE` (padrão) | **55,94 s**, `module_jacobian.f90:53` (`DFduj` ← `point_state` ← `t1_eig` ← solver da junção T1 com líquido à esquerda): produto m_g·rhs_f com m_g = αρ_g | (a falha 3625/9625 ocorre 10,6 s depois) |
   | limite `GAS` | **nenhum até 70 s** | completa 70 s |

   O underflow é a assinatura da drenagem numérica do limite acústico: com `GAS` nenhuma operação de ponto
   flutuante do laço sai da faixa normal em 70 s; com `WAVE` os produtos das grandezas do gás da junção começam a
   cair abaixo de 2,2·10⁻³⁰⁸ ainda durante a vedação e a avaliação da face falha (1625) quando a própria massa de gás
   está a ≈ 15 ordens dos subnormais.
3. **Retomada do estado aceito da falha** (`restart.dat` da P11V em 66,5668 s) com a mesma armadilha: o **primeiro
   underflow é α²** na derivada do fechamento de Bendiksen, `module_closure_law.f90:491` (dF/du_g = −α + α²C0),
   chamado por `DFduj` (`module_jacobian.f90:64`) ← `point_state` ← face do riser ← `prepare_dissipation`
   (`module_simulate_pipe_riser.f90:229`), isto é, exatamente na etapa em que a corrida morre com 9625 = 8000 + 1625.
   Com α ≈ 1,2·10⁻²⁸⁹, α² ≈ 10⁻⁵⁷⁸ não é representável; em valor o termo é desprezível (α C0 ≈ 10⁻²⁸⁹ relativo), de modo
   que **a perda de representabilidade começa pelos termos de 2ª ordem em α do Jacobiano e da estrutura característica**.
   A operação que de fato produz a recusa 1625 está a jusante na mesma cadeia (montagem do Jacobiano de face /
   decomposição característica com entradas entre 10⁻²⁸⁹ e 10³) e **não foi isolada** pelo método da primeira armadilha
   (exigiria continuar após armadilhas benignas): NOT_VERIFIED para esse sub-item.
4. **Drenagem por passo** (derivação, § 5.1): numa célula sem entrada de gás e com o limite ativo numa face,
   U2ⁿ⁺¹ = U2ⁿ/(1 + βΔt/Δx); com β = WAVE ≈ 380 Δx/Δt o gás cai 10²¹ a cada 0,5 s (R24) — 1/380 por passo é uma
   velocidade de esvaziamento ~ acústica sem significado físico; com β = GAS a mesma razão usa a velocidade do gás.
5. Deck e discretização da corrida T = 72,79 s (R24, `P11W_FLUX_GAS`): EOS **histórica** (barotrópica, C_g = 343 m/s),
   Euler, N51, Δt_max 0,0625 s, Roe, SUBCELL + HEAD, as quatro correções da R23 — não é a referência isotérmica de Burr
   (A/B isotérmico: 78,46 contra 77,19 s, R24 G1). `GAS` permanece experimental (§ 5.1).

## 3. P1 — Reconstrução da instalação experimental

### 3.1 Auditoria bibliográfica (P1.1) — PASS

Fonte lida diretamente: Montgomery, J. A. (2002), *Severe Slugging and Unstable Flows in an S-Shaped Riser*, tese de
doutorado, Cranfield University. Arquivo `Downloads/Montgomery_Thesis_2002.pdf` (e cópia idêntica "(1)"), SHA256
`d5a5db2f701e28437cd67a4571d8f5b338b8f3d358dc350d082bbbb3105aaaf0`, 270 páginas. **Página impressa = índice do PDF − 18**
(p. 47 = PDF 65). Texto extraído com pypdf (camada de OCR; tabelas rotacionadas do Ap. D1 ilegíveis); figuras 3.1,
3.6 e a Tabela 6.1 conferidas na imagem da página. Seções lidas integralmente: 2.7 (p. 45–46), 3.1–3.4 (p. 47–74),
6.1 (p. 161–163), observações e recomendações do cap. 6 (p. 185–186), 7.4 (p. 191–193), Ap. C (p. 226–228), Ap. F
(p. 250–252). Documentação de fabricantes: o manual do controlador Masoneilan 2700 não está publicado (o próprio
fórum control.com registra a indisponibilidade); o "Control and Readout 452+" não foi localizado. Nenhum valor nominal
de catálogo foi usado como ajuste da campanha.

**Tabela de parâmetros e proveniência** (CONFIRMED = lido na fonte; DERIVED = calculado de valores confirmados;
TRANSFER_HYPOTHESIS = valor de Montgomery cuja validade na campanha de Wordsworth/BBN não está provada; UNKNOWN):

| Parâmetro | Valor | Unidade | Fonte/página | Incerteza | Status |
|---|---|---|---|---|---|
| Three Phase Facility: pressão máxima | 25 | bar(g) | Mont. p. 47 | — | CONFIRMED |
| fluidos | ar, água (biocida), óleo BP 7269 | — | p. 47 | — | CONFIRMED |
| oleoduto: comprimento, inclinação | 57,4; −2 | m; ° | p. 52; BBN p. 652 | — | CONFIRMED (iguais nas duas fontes) |
| diâmetro interno | 52,5018 | mm | Ap. F p. 251 (2" sch 40, p. 52) | — | CONFIRMED |
| rugosidade | 0,1 (modelo de Mont.) / 4,6·10⁻⁵ (BBN) | mm / m | p. 251 / BBN p. 654 | fontes divergem | CONFIRMED (cada uma na sua fonte) |
| riser Lazy-S: altura, comprimento, perfil | 9,982; 18; Tab. 3.2 (31 pontos) | m | p. 52–53 | — | CONFIRMED (Lazy-S); **não** é a catenária do BBN (9,886/6,435 m) |
| topo: curva 90° + trecho horizontal | 3 | m | p. 53 | — | CONFIRMED (Lazy-S); catenária: UNKNOWN |
| S104: vertical, diâmetro interno | 0,5 | m | p. 53 | arredondado na fonte | CONFIRMED |
| S104: altura cilíndrica; altura de cada tampo semielipsoidal | 0,5; 0,0762 | m | p. 53 | — | CONFIRMED |
| S104: volume total πa²(H + 4b/3) | 0,11812 | m³ | § 3.3 | ±2 % se D e H arredondados ao cm | DERIVED |
| S104: entrada do riser | lateral, metade superior | — | Fig. 3.6 p. 52 | cota exata não informada | CONFIRMED (posição: UNKNOWN) |
| S104: medição de nível | d/p cell IDP10, 0–4,905 kPa | — | Tab. 3.3 p. 54 | — | CONFIRMED |
| S104: span de nível = 4,905 kPa/(ρ g) | 0,50 (= altura cilíndrica) | m água | — | — | DERIVED |
| S104: posição das tomadas, V_EG (eq. 3.30) | — | m, m³ | p. 68 (só simbólico) | — | UNKNOWN (hipótese: tomadas nas costuras do cilindro) |
| S104: controlador de nível | Control and Readout 452+, PID | — | p. 53 | — | CONFIRMED (modelo); ganhos, setpoint, ação: UNKNOWN |
| S104: válvula de líquido V126 | Masoneilan série 35002 Camflex, atuada | — | p. 53, 55, Fig. 3.6 | — | CONFIRMED; Cv, característica, atuador: UNKNOWN |
| FL4 (líquido de saída, a montante de V126) | ABB MagMaster, 0–21,6 / 0,36–36 m³/h | — | Tab. 3.3 / p. 55 | faixas divergem na fonte | CONFIRMED |
| FG3 (gás de saída) | Quadrina QFG/25B, 6–60 m³/h | — | p. 54–55 | abaixo da faixa a leitura é errática (p. 69) | CONFIRMED; balanço de gás só qualitativo (p. 69) |
| linha de gás S104 → recombinação → S101 | topologia | — | Fig. 3.6, Fig. 3.1, p. 53 | — | CONFIRMED |
| perda de carga da linha de gás na vazão média | ≈ 1–10 | Pa | estimativa: FG3 (≈ 25 mbar a Q_max) escalado com Q² | ordem de grandeza | DERIVED (estimativa) |
| desnível S104 → entrada do S101 | ≈ 8–10 | m | S104 no topo do riser (9,98 m); cota do S101: não informada | — | UNKNOWN (faixa DERIVED) |
| S101: separador trifásico horizontal com vertedouro | — | — | Fig. 3.1–3.3 p. 48–49 | — | CONFIRMED |
| S101: volume, volume de gás | — | m³ | não informado | — | UNKNOWN |
| S101: controle de pressão | Masoneilan 2700 + Camflex 35002 na saída de ar para a atmosfera | — | p. 49 | — | CONFIRMED (estrutura P ou PI: UNKNOWN) |
| S101: controle de pressão "lento" | ajuste prévio da válvula para a vazão esperada | — | p. 72 (passo 7) | qualitativo | CONFIRMED |
| S101: controle de nível | 2 × Masoneilan 12000 (interface e nível total) | — | p. 49 | — | CONFIRMED; dinâmica UNKNOWN |
| S101: pressão mínima de operação | 0,5 | bar(g) | p. 50 | — | CONFIRMED |
| acoplamento S101 → S104 | > 15 bar(g): atuação do nível do S101 perturba P_S104 até provocar blowdown | — | p. 73 | — | CONFIRMED (evidência de acoplamento) |
| variação de P_s em SS1 (Lazy-S) | ≈ −0,1 (5 % da média) | bar | Fig. 3.9 p. 60 | leitura de figura | CONFIRMED |
| causa declarada da variação de P_s | entregas rápidas de líquido/gás + controle de nível S104 + controle de pressão S101 | — | p. 59–60 | interpretação do autor | CONFIRMED |
| compressor C101 | Atlas Copco DR4, 600 m³/h FAD, 18 bar(g) | — | p. 47 (BBN: 350 ft³/min ≈ 595 m³/h) | — | CONFIRMED |
| reservatório T103 | 2,54 (Mont.) / 2,57 (BBN) | m³ | p. 47 / BBN p. 652 | 1,2 % entre fontes | CONFIRMED (cada valor na sua fonte) |
| válvula agulha V113 a montante da medição | estrangula até condição crítica (procedimento de Mont.) | — | p. 48, 73 | — | CONFIRMED (Lazy-S) |
| regra da pressão do reservatório | P_REC = 2 (P_S + 1,2) | bar(a) | Eq. (3.32) p. 73 | — | CONFIRMED |
| razão crítica do ar (γ = 1,4) e margem da regra | 0,528; razão de projeto 0,5 | — | Eq. (3.32) | margem de 5 % | DERIVED |
| configuração "buffer" (T103 após a medição) | alternativa de ensaio | — | p. 48 | qual configuração no SS1 do BBN: não informado | CONFIRMED (existência) |
| medição de gás de entrada | FG1 1–8, FG2 6–60 m³/h; P1/P2, T1/T2 | — | p. 50–51 | — | CONFIRMED |
| hipótese da medição de entrada | sem acumulação entre medição e entrada (eq. 3.12) | — | p. 63 | — | CONFIRMED (hipótese do autor) |
| bomba de água P102 | Worthington D-Line volumétrica, 35 m³/h, 6 bar(g), by-pass V107 de volta à sucção | — | p. 47 | — | CONFIRMED; vazão líquida líquida dependente da pressão: mecanismo DERIVED, magnitude UNKNOWN |
| aquisição | 10 Hz; 25 min por ensaio | — | p. 55–56, 73 | — | CONFIRMED |
| programa | 140 ensaios a 2, 4 e 7 bar(a) | — | p. 74 | — | CONFIRMED |
| Caso A (SS1, 2 bar(a)) | U_GS 0,99; U_LS 0,2 m/s; T 195,9 s [184,2–207,5]; blowdown 12,8 s; golfada 85,3 L | — | Tab. 6.1 p. 163 | IC 99 % da fonte | CONFIRMED |
| Caso A, modelo genérico | líquido 0,422 kg/s; gás 7,423·10⁻⁴ kg/s; 2,064 bar(a); 20,77 °C | — | Ap. F p. 252 | gás ≈ 7× menor que U_GS = 0,99 m/s a 2,064 bar(a) | **inconsistência da fonte (UNRESOLVED)** |

### 3.2 Wordsworth × Montgomery × BBN (P1.2) — PASS (correspondência fundamentada, com hipóteses explícitas)

- **Wordsworth et al. (1998)**: campanha em riser **catenária** na Three Phase Facility de Cranfield; é a fonte dos
  dados usados por BBN (2010). Não lido (não acessível); Montgomery não descreve essa campanha (Wordsworth aparece
  só nas referências e no Ap. C, como documentação da operação da Facility).
- **Montgomery (2002)**: riser **Lazy-S** (Caltec, 1999) na mesma Facility; descreve o S104, o S101, a alimentação e
  os controles.
- **BBN (2010)**: modelo e comparação com Wordsworth; descreve a bancada (p. 650–653) sem dados de equipamento.

| Equipamento | Wordsworth/BBN (catenária) | Montgomery (Lazy-S) | Classificação |
|---|---|---|---|
| Three Phase Facility (C101, T103, V113, medição FG1/FG2, P102, S101) | mesma Facility (BBN p. 650–652; Ap. C de Mont.) | idem | **CONFIRMED comum** (valores do T103 preservados por fonte: 2,57 / 2,54 m³) |
| oleoduto 57,4 m, −2°, 2" | BBN p. 652–654 | p. 52 | **CONFIRMED comum** |
| riser | catenária 9,886/6,435 m | Lazy-S 9,982 m, 18 m | **modificado** (não transferir geometria) |
| separador de topo | gás pelo topo medido por FG3; nível por d/p → controlador → válvula atuada (BBN p. 652) | S104 com a mesma instrumentação (FG3, d/p, válvula atuada) | **TRANSFER_HYPOTHESIS** (mesma função e tags; identidade física e ajustes não provados) |
| controle de pressão do S101 | "oscilação de P_s devida à atuação do sistema de controle" (BBN p. 653) | Masoneilan 2700 (p. 49) | estrutura CONFIRMED comum; ajuste UNKNOWN |
| operação da V113 | BBN p. 653: "pressure oscillations ... interacted with the inlet flow systems, causing oscillations in the flowrate of air and water" | escoamento crítico imposto pela Eq. (3.32) | **não transferível**: a evidência do BBN contradiz uma V113 crítica na campanha de Wordsworth |
| bomba de água com by-pass | oscilação da vazão de água relatada (BBN p. 653) | P102 + by-pass V107 (p. 47) | mecanismo CONFIRMED comum; magnitude UNKNOWN |

### 3.3 Separador superior S104 (P1.3) — PASS

Geometria conferida na fonte (p. 53): cilindro vertical de diâmetro interno 0,5 m (a = 0,25 m), altura do corpo
H = 0,5 m e dois tampos semielipsoidais de altura b = 0,0762 m (3"). Com z medido do fundo do tampo inferior:

V(z) = πa²(z²/b − z³/(3b²)) para 0 ≤ z ≤ b; V(z) = πa²(2b/3 + z − b) para b ≤ z ≤ b + H;
V(z) = πa²(2b/3 + H + w − w³/(3b²)), w = z − b − H, para b + H ≤ z ≤ 2b + H.

A área A(z) = dV/dz = πa²(2z/b − z²/b²) / πa² / πa²(1 − w²/b²) é contínua nas costuras (πa² dos dois lados) e se anula
no fundo e no topo (a derivada de A é descontínua nas costuras: tampo curvo × cilindro). V_s = πa²(H + 4b/3) =
**0,11812 m³** (verificado no teste a 4ε). Nível–volume: V_l(h) = V(z₀ + h), V_g = V_s − V_l; o span do d/p (0–4,905 kPa
= 0,50 m de água) coincide com a altura do corpo cilíndrico, de modo que a hipótese adotada é z₀ = b (tomadas nas
costuras); com o setpoint a meio span, V_l = 0,05906 m³ e V_g = 0,05906 m³ (metade do vaso). O volume gasoso
operacional é portanto ≈ 0,06 m³, não 0,118 m³. Setpoint, posição exata das tomadas, cota da entrada do riser e V_EG
não são publicados (UNKNOWN). A inversa h(V) é resolvida por Newton salvaguardado por bisseção (teste: |h(V(h)) − h|
≤ 10⁻¹³ m em 37 pontos dos três trechos).

### 3.4 Separador principal S101 (P1.4) — PASS (topologia) / parâmetros UNKNOWN

Topologia (Fig. 3.1, 3.6; p. 48–49, 53): o gás do S104 (topo → FG3) e o líquido (fundo → FL4 → V126) são
recombinados a jusante das medições e retornam pela linha de retorno da seção de testes ao S101 (entrada por V117).
No S101 o ar é separado, filtrado e ventado à atmosfera através da válvula Camflex comandada pelo controlador de
pressão Masoneilan 2700 (V118, com by-pass manual V119); a pressão do S101 "controla a pressão da Facility e da seção
de testes como um todo" (p. 49). O nível total e a interface são controlados por dois Masoneilan 12000 com válvulas
Camflex (V120/V121). Não há volume, setpoint ou ajuste publicados. **Hipótese de pressão constante do S101: rejeitada
como fundamentação** — a própria fonte atribui a variação de P_s (−0,1 bar, 5 %) ao controle de pressão do S101 e ao
controle de nível do S104 (p. 59–60) e registra acoplamento S101 → S104 em alta pressão (p. 73). O modelo adotado
(§ 4.1) mantém o S101 como inventário de gás com controle de pressão e, como hipótese explícita, o nível do S101
ideal (volume de gás constante).

### 3.5 Controladores (P1.5) — estrutura identificada, parâmetros UNKNOWN

| Malha | Controlador (fonte) | Sensor | Atuador | Ação | Estrutura adotada no modelo | Parâmetros |
|---|---|---|---|---|---|---|
| nível S104 | Control and Readout 452+ PID (p. 53) | d/p IDP10 0–4,905 kPa (Tab. 3.3) | V126 Camflex 35002 | direta (nível ↑ → abre) | PID ISA, filtro derivativo, anti-windup por back-calculation, curso [0,1], atuador de 1ª ordem | Kp, Ti, Td, setpoint, Cv, característica, τ do atuador: UNKNOWN |
| pressão S101 | Masoneilan 2700 (p. 49) | — (pneumático) | Camflex 35002 na saída de ar | direta (p ↑ → abre) | P ou PI (Ti = 0 desliga a integral), mesmas não linearidades | banda, reset, setpoint, Cv: UNKNOWN; "resposta lenta" (p. 72): qualitativo |
| nível S101 | 2 × Masoneilan 12000 (p. 49) | — | Camflex 35002 | — | ideal (hipótese: V_g do S101 constante) | UNKNOWN |

A saturação do curso da válvula (0 ≤ u ≤ 1) é uma limitação física do atuador; não há recorte de massa ou de estado.
O controle "ideal" da R24 (τ_L = 0, inventário de líquido constante) é uma restrição algébrica distinta de um PID real
e continua disponível no modelo `DYNAMIC`.

### 3.6 Alimentação T103/V113 (P1.6) — PASS (Lazy-S) / não transferível para Wordsworth

Configuração padrão (p. 48): C101 → T103 (2,54 m³) → V113 → medição (FG1/FG2, P1/P2, T1/T2) → ponto de mistura →
seção de testes (com válvulas de retenção NRV103/NRV104 junto à mistura, Fig. 3.1). Montgomery impõe a V113 crítica
com P_REC = 2(P_S + 1,2) bar(a) (Eq. 3.32): a 2,064 bar(a), P_REC = 6,53 bar(a) e a razão máxima p_med/P_REC = 0,5 está
abaixo da crítica ideal 0,528 (γ = 1,4) por apenas 5 %; o escoamento só deixaria de ser crítico se a pressão de
entrada passasse de 0,528 P_REC = 3,45 bar(a). A característica real da agulha (coeficiente de descarga, regime de
transição) não é publicada; o modelo usa a restrição isentrópica ideal. A pressão máxima do compressor (18 bar g) não
é a pressão de operação. **Vazão medida × injetada:** com a V113 crítica, a vazão através dela é constante; a
diferença instantânea entre a medição e a entrada vem da acumulação no volume entre a medição e o ponto de mistura
(eq. 3.12 a ignora); esse volume é tubulação (UNKNOWN, ordem de litros) e já é o `VOLUME_VALVE` da R24 — não há
outro volume de buffer no domínio (o oleoduto de 57,4 m é o volume compressível modelado), portanto não há dupla
contagem. Para a campanha de Wordsworth/BBN, o relato de oscilação das vazões de ar e água (BBN p. 653) é evidência
de que a V113 **não** estava crítica e de que a bomba volumétrica com by-pass entregava vazão dependente da pressão:
parâmetros UNKNOWN; ver § 4.4 (identificabilidade). Efeito medido no modelo (§ 4.5, item 5): um volume a montante da
V113 crítica não altera nada (E7 bit a bit = vazão constante); um volume **entre** a restrição crítica e o oleoduto
troca gás com ele através da restrição, alonga o ciclo (+4,8 a +9,9 s) e faz a vazão de entrada oscilar com a fase da
Q_g medida.

### 3.7 Tubulações externas (P1.7) — PASS (arquitetura) / dinâmica estimada

| Trecho | Geometria | Inventário | Efeito estimado | Tratamento |
|---|---|---|---|---|
| curva 90° + 3 m horizontais até o S104 (Lazy-S) | 2", 3 m | 6,5 L (11 % do V_g do S104) | atrito na produção da golfada ≈ 0,01 bar; atraso ≈ 1–3 s | não modelado (fora do domínio; hipótese declarada); P7/P8 medem a curva (p. 55) |
| linha de gás S104 → S101 (FG3, recombinação) | não publicada | pequeno | Δp ≈ 1–10 Pa na vazão média, ∝ ṁ² no blowdown | restrição isentrópica concentrada (`cran_gasline_dp_Pa`) |
| linha de líquido V126 → S101 | desnível ≈ 8–10 m | cheia de líquido + gás recombinado | domina o Δp da V126 (≈ 0,8–1 bar) | carga hidrostática concentrada (`cran_ret_dz_m`) |
| medição de gás → ponto de mistura | não publicada | litros | ver § 3.6 | `VOLUME_VALVE` (R24) |

Nenhum trecho externo com dinâmica distribuída relevante foi identificado com dados que permitam uma malha 1D; os
trechos são concentrados e declarados como hipóteses.

### 3.8 P&ID reconstruído e correspondência com o modelo

Tags da tese (Fig. 3.1 e 3.6; p. 47–55); entre colchetes, o elemento do PRIMS-F. Só o trecho entre o ponto de mistura
e o topo do riser é resolvido pelas EDPs de Burr (domínio contínuo único); todo o resto é concentrado.

```
 AR:   C101 (18 bar g) ─► T103 (2,54 m³) ─► V113 agulha, crítica pela Eq. 3.32 ─► FG1/FG2, P1/P2, T1/T2
          ─► tubulação de medição → mistura (volume UNKNOWN)            [gas_feed_model='VOLUME_VALVE' ou vazão constante]
          ─► NRV103 ─┐
 ÁGUA: S101 ─► P102 (by-pass V107) ─► medição ─► NRV104 ─┤                        [vazão de líquido imposta]
                                                         ▼
          ponto de mistura ═► oleoduto 57,4 m, −2°, D 52,5 mm ═► riser            [EDPs de Burr, volumes finitos, SUBCELL]
          (catenária no BBN/Wordsworth; Lazy-S em Montgomery) ═► curva 90° + 3 m ─► S104 (entrada lateral superior)
                                                                                  [face de saída: condensação estática]
 S104 (D 0,5 × H 0,5 m + tampos 0,0762 m, V_s 0,11812 m³)                         [cran_s104_*, nível por V⁻¹ exata]
   ├─ d/p IDP10 (0–4,905 kPa) ─► LC 452+ PID ─► V126 Camflex 35002 (FL4 a montante)   [cran_lc_*, cran_lv_*]
   │      líquido ─► V126 ─► linha de retorno (desnível) ──────────────┐             [cran_ret_dz_m]
   └─ gás pelo topo ─► FG3 ─► recombinação a jusante da V126 ──────────┤             [linha isentrópica reversível,
                                                                       ▼              cran_gasline_dp_Pa]
 S101 trifásico (entrada por V117)                                               [cran_s101_gas_m3; nível ideal]
   ├─ PC Masoneilan 2700 ─► Camflex V118 (+ by-pass manual V119) ─► ar para a atmosfera   [cran_pc_*, vent crítico]
   └─ LC Masoneilan 12000 × 2 ─► V120/V121 (interface e nível total)              [não modelados: nível ideal]
```

Nenhuma válvula de retenção foi identificada na linha de gás S104 → S101 nas Fig. 3.1/3.6 (as retenções NRV103/104
estão no ponto de mistura). Por isso o modelo permite o refluxo de gás do S101 para o S104 (§ 4.1), que de fato ocorre
nos casos do § 4.5; uma retenção não documentada mudaria esse comportamento (hipótese a confirmar).

## 4. P2 — Modelagem dinâmica acoplada

### 4.1 Sistema S104/S101 (P2.1) — PASS (implementado e conservativo; parâmetros de controle sintéticos)

Opção nova `separator_model='CRANFIELD'` (commit `52c2936`), ao lado dos modelos `CONSTANT` e `DYNAMIC` da R24, que não
mudaram (padrão byte-idêntico; § 7). Estados por vaso, SI, gás ideal isotérmico a T_s, líquido com a EOS do deck:

- S104: Ṁ_g4 = ṁ_g,riser − ṁ_gl; Ṁ_l4 = ṁ_l,riser − ṁ_V126; V_l4 = M_l4/ρ_l(p4); V_g4 = V_s − V_l4;
  p4 = M_g4 R T/V_g4; nível z = V⁻¹(V_l4) pela relação exata do § 3.3.
- Linha de gás S104 → S101: ṁ_gl = C_g Φ(p4, p1) (restrição isentrópica, crítica/subcrítica, antissimétrica: o gás pode
  voltar do S101 para o S104).
- S101: Ṁ_g1 = ṁ_gl − ṁ_vent; p1 = M_g1 R T/V_1 (V_1 constante: nível do S101 ideal, hipótese); vent para a
  atmosfera ṁ_vent = C_v y_P Φ(p1, p_atm).
- V126: ṁ_V126 = K_v y_L sgn(Δp) √(ρ_l |Δp|), Δp = p4 + ρ_l g (z + Δz) − p1 (Δz: fundo do S104 acima da entrada do S101).

Fluxos compartilhados com sinais opostos (face de saída ↔ S104, linha S104 ↔ S101); o pipe-riser vê o inventário do
sistema (M_g4 + M_g1, M_l4) e as descargas (vent e V126 — esta passada adiante pelo nível ideal do S101), de modo que o
balanço acoplado do solver não muda. Equilíbrio do deck (p4 = P_s, vazões médias, nível no setpoint, válvulas nas
aberturas dadas) fixa K_v, C_g, C_v e p_sp = P_s − Δp_linha: nada ajustado. Todos os parâmetros de controle, válvula e
volume são obrigatórios no deck (sem valores padrão escondidos).

**Acoplamento implícito.** Para uma pressão tentativa p4 (secante externa já existente da condensação estática da R24),
o resíduo resolve (1) o balanço de gás do S101 em p1 — estritamente crescente em p1 (inventário, abertura e vazão do vent
crescem; a vazão da linha diminui) — e (2) o balanço de líquido do S104 em M_l4 — estritamente crescente (nível → abertura
e carga) —, ambos por regula falsi de Illinois com salvaguarda de bisseção, e devolve o balanço de gás do S104. Todas as
EDOs (massas e estados dos controladores) usam o esquema do passo, x − xⁿ − γ(xⁿ − xⁿ⁻¹) − Δt_ef F(xⁿ⁺¹) = 0 (Euler: γ = 0).
O Jacobiano de contorno por DF contém dp4/dU (§ 2.3). Saídas: `cranfield.csv` (26 colunas por passo aceito), linha
`cranfield_final_*` no run_status, registro `CRANv001` no restart.

**Verificação** (`tests/test_cranfield_equipment.f90`, 136 417 verificações, 40/40 testes Fortran): volume exato a 4ε,
área = dV/dz, inversa nível(V) a 10⁻¹³ m; equilíbrio do deck como ponto fixo (resíduo a 64ε, p1 = p_sp, vazões das
válvulas = vazões do deck a 10⁻¹², persiste 50 passos); conservação do inventário a 3·10⁻¹⁶ (Euler) e 7·10⁻¹⁶ (BDF2)
durante golfada de 2,5× e surto de gás de 12×; ordem temporal com forçamento suave: Euler 0,996/0,92/1,00 e BDF2
2,03/2,00/2,01 (p4, p1, nível; erro do Euler em p1 troca de sinal em Δt ≈ 5 s); anti-windup (§ 4.2); inundação
reportada como `EQ_SEP_FLOODED` (nunca recortada); remapeamento de saída. **Achado:** quando o nível do S104 desce, o
colchão de gás expande, p4 cai abaixo de p1 e a linha de gás **inverte** (o gás volta do S101); a lei de orifício
(∝ √Δp) não é diferenciável em vazão nula e a ordem temporal das variáveis do gás degrada através dessas inversões —
não suavidade física, não regularizada. Na escala da bancada, uma golfada comprime o colchão do S104
(V_g ≈ 0,06 m³) a ≈ 1,2 kPa/s por cada 0,34 L/s de líquido acumulado, comparável à perda de carga da linha de gás.

### 4.2 Controle de nível PID (P2.2) — PASS

v = u₀ + K_p (e + x_I/T_i + T_d dε/dt), dε/dt = (e − ε)/T_f, e = (z − z₀ − sp·span)/span (ação direta);
u = min(1, max(0, v)) (curso físico da válvula); dx_I/dt = e + T_i/(K_p T_t)(u − v) (anti-windup por back-calculation,
T_t = T_i por padrão); dy/dt = (u − y)/τ (atuador; τ = 0: y = u). A equação implícita da integral é estritamente
crescente em x_I: sua raiz é a do ramo não saturado ou, se esse satura, a do ramo saturado — consistência provada e
verificada (resíduo a 8ε, v ≥ 1 ou ≤ 0 no ramo, continuidade de x_I através da fronteira de saturação a 10⁻⁸ relativo).
Anti-windup: 150 s com a válvula totalmente aberta deixam v = 1,025 contra o equilíbrio de back-calculation 1,020
(sem anti-windup a integral de e ≈ 0,3 em 150 s levaria v muito acima de 1). τ_L = 0 (controle ideal, restrição
algébrica da R24) não é um PID: continua disponível no modelo `DYNAMIC` e é distinto.

### 4.3 Controle de pressão do S101 (P2.3) — PASS (implementação e resposta) / fase: § 4.5

PI do mesmo tipo (T_i = 0: proporcional puro, alternativa compatível com um Masoneilan 2700 sem reset), ação direta
(p1 ↑ → abre o vent), erro em bar, curso [0,1], atuador de 1ª ordem; vent crítico/subcrítico para a atmosfera
(a 2,06 bar(a) a razão p_atm/p1 = 0,49 < 0,528: crítico). Interação S101–S104 pela linha de gás e pela carga da V126.

### 4.4 Identificabilidade (P2.4) — limitações demonstradas

1. **Conhecidos diretamente:** geometria do S104, topologia, modelos comerciais dos controladores e válvulas.
2. **Derivados da geometria:** V_s, relação nível–volume, span (0,50 m).
3. **Determinados pelo equilíbrio:** K_v y_eq, C_g (dado Δp_linha), C_v y_P,eq, p_sp. **Não** determinam a dinâmica.
4. **Resultado analítico (novo):** com válvula linear e sem saturação, ṁ_V126 = ṁ_ref (y/y_eq) √(Δp/Δp_eq) e
   y = y_eq + K_p(e + …) (u₀ = y_eq) dão ṁ_V126 = ṁ_ref [1 + (K_p/y_eq)(e + x_I/T_i + …)] √(Δp/Δp_eq): **só a razão
   K_p/y_eq entra** na dinâmica fora da saturação; K_p e y_eq são separáveis apenas por eventos de saturação
   (ṁ_max = ṁ_ref/y_eq √(…)). O mesmo vale para K_c/y_P,eq no vent. Logo, mesmo com séries perfeitas de nível e vazão,
   ganho e abertura de equilíbrio não são identificáveis separadamente sem saturação.
5. **Identificáveis por ensaios independentes (não publicados):** resposta ao degrau das malhas (Montgomery faz um
   teste de 10 min do controlador de pressão, p. 72, não registrado), decaimento de pressão do S101 (V_1), curva da V126.
6. **Não identificáveis com os dados disponíveis:** T_i, T_d, τ dos atuadores, V_1, Δz, Δp_linha, V_EG, setpoints. As
   séries da Fig. 10 do BBN (P_b, P_s, Q_g) não medem as entradas do S104 (vazões de saída do riser): identificar o
   S104/S101 por elas exigiria o próprio modelo do riser (circular). A matriz de sensibilidade dos § 4.5 (SVD) mostra
   quais combinações as saídas observadas distinguem.

### 4.5 DOE incremental E1–E7 e sensibilidades (P2.5) — EXPLORATORY (parâmetros sintéticos; nada ajustado)

**Montagem.** Todos os casos partem do mesmo estado (passo 6642, t = 414 s, corrida R23 `BCREF_E_N51`: EOS isotérmica
de Burr, N51, Euler, Δt ≤ 0,0625 s, `SUBCELL` + `LIMITED`, sem `GAS`) e vão até 1014 s; métricas na janela 600–1014 s
(5 mínimos de P_b, 4 períodos completos; 414–600 s descartados como transitório do acoplamento). Saídas compactas
(campos a cada 5 s), classe LIGHT do guarda, no máximo 2 corridas simultâneas, binário `prims_f_r25b`. Parâmetros-base
sintéticos, escolhidos por ordem de grandeza física e **não** por comparação com o experimento: setpoint de nível 0,5
do span, V126 com abertura de equilíbrio 0,5 e atuador τ = 2 s, Δz = 8 m, PI de nível K_p = 2, T_i = 60 s; linha de gás
Δp = 5 Pa na vazão média; S101 com V_1 = 2 m³ de gás, vent com abertura de equilíbrio 0,4 e τ = 5 s, PI de pressão
K_c = 1 /bar, T_i = 300 s (controle lento, como descrito por Montgomery, p. 72). Métricas por `r25_doe.py`
(`analysis/doe25.json`).

| Caso | Incremento | T (s) | ΔP_b (bar) | P_b mín (bar) | P_s p-p (bar) | defas. P_s máx / mín (s) | p_S101 p-p (bar) | líquido perdido no riser | linha de gás invertida |
|---|---|---|---|---|---|---|---|---|---|
| E1 | P_s constante (R24 D1) | 77,21 ± 0,05 | 0,204 | 2,853 | 0 | — | — | 0,189 | — |
| E2 | separador genérico da R24 (τ_L = 30 s) | 50,75 ± 0,00 | 0,117 | 2,936 | 0,024 | +0,2 / −14,7 | — | 0,130 | — |
| E3 | S104 real (geometria, colchão) + V126 fixa; S101 "infinito" (10⁴ m³) | 75,48 ± 0,05 | 0,198 | 2,859 | 0,002 | −6,2 / +9,6 | 0,000 | 0,183 | 20 % |
| E4 | + S101 com V_1 = 2 m³, vent fixo | 70,85 ± 0,04 | 0,184 | 2,874 | 0,006 | −1,4 / −16,7 | 0,005 | 0,174 | 19 % |
| E5 | + PI de nível | 73,08 ± 0,06 | 0,190 | 2,868 | 0,004 | −2,1 / +14,3 | 0,004 | 0,179 | 16 % |
| E6 | + PI de pressão do S101 | 73,05 ± 0,06 | 0,190 | 2,868 | 0,005 | −2,2 / +14,2 | 0,004 | 0,179 | 16 % |
| E7 | + alimentação estrangulada (Eq. 3.32: 6,56 bar, 0,01 m³ a montante) | **= E6 bit a bit** | | | | | | | |
| E7c | E6 + volume 0,01 m³ **a jusante** da V113 crítica, restrição de 10 kPa até o oleoduto | **82,07 ± 0,08** | 0,207 | 2,851 | 0,005 | −2,1 / +15,0 | 0,005 | 0,196 | 17 % |
| E7d | E7c com volume 0,02 m³ | 82,96 ± 0,10 | 0,207 | 2,850 | 0,005 | −2,1 / +15,0 | 0,005 | 0,197 | 17 % |
| E7e | E7c com restrição de 20 kPa | 77,82 ± 0,04 | 0,198 | 2,859 | 0,005 | −2,1 / +14,7 | 0,005 | 0,188 | 17 % |
| Experimento (BBN 2010, caso 2; Fig. 10) | | 85,6 | 0,51 | 2,601 | 0,112 | −8…−12 / +9…+13 | — | ≈ 0,47 (R24) | — |
| Modelo BBN 2010 | | 80,4 | 0,22 | | | | | | |

Sensibilidades de um fator em torno de E6:

| Caso | Mudança | T (s) | ΔP_b | P_s p-p | defas. máx / mín | linha invertida |
|---|---|---|---|---|---|---|
| S6_V05 | V_1 = 0,5 m³ | 65,47 ± 0,02 | 0,167 | 0,015 | −0,7 / +14,6 | 18 % |
| S6_V8 | V_1 = 8 m³ | 75,46 ± 0,08 | 0,198 | 0,002 | −5,6 / +13,9 | 17 % |
| S6_LCKP05 | K_p nível = 0,5 | 71,32 ± 0,04 | 0,185 | 0,005 | −1,5 / −16,7 | 18 % |
| S6_LCKP8 | K_p nível = 8 | 75,55 ± 0,05 | 0,203 | 0,005 | +21,3 / +6,1 | 52 % |
| S6_PONLY | pressão só proporcional | 73,07 ± 0,05 | 0,190 | 0,005 | −2,1 / +14,3 | 16 % |
| S6_PCFAST | K_c = 4 /bar, T_i = 60 s | 73,14 ± 0,02 | 0,192 | 0,006 | −2,2 / +14,4 | 16 % |
| S6_GL50 | Δp da linha de gás 50 Pa | 68,25 ± 0,00 | 0,172 | 0,010 | −6,5 / +8,2 | 18 % |

(T: média ± desvio-padrão dos intervalos entre mínimos; defasagem: mediana, por ciclo, do instante do máximo/mínimo de
P_s menos o instante do mínimo de P_b, negativo = antes; "líquido perdido": fração da massa de líquido do riser perdida
entre o máximo dos 40 s anteriores e o mínimo dos 20 s posteriores ao mínimo de P_b.)

**Resultados.**

1. **Cada equipamento de topo encurta o ciclo em relação à pressão constante.** O colchão de gás do S104
   (≈ 0,06 m³) sozinho: −1,7 s; o S101 de 2 m³ com vent fixo: mais −4,6 s; o PI de nível devolve +2,2 s; o PI de
   pressão lento não altera o ciclo (S6_PONLY e S6_PCFAST idem, ±0,1 s); uma linha de gás mais restritiva (50 Pa)
   encurta mais 4,8 s. Com os equipamentos de topo, 65,5 ≤ T ≤ 75,6 s. O limite V_1 → ∞ é o E3 (75,5 s; S6_V8 já está
   em 75,46 s): **nenhuma** combinação de topo se aproxima de 85,6 s, e a sensibilidade de T ao volume satura
   (2ª diferença negativa).
2. **Amplitude.** ΔP_b fica entre 0,167 e 0,204 bar (experimento 0,51; modelo BBN 0,22) e P_b mín entre 2,86 e
   2,89 bar (experimento 2,601). A fração de líquido perdida pelo riser em cada blowdown fica entre 0,16 e 0,20 em
   **todos** os casos com o S104 real (0,13 com o separador genérico da R24), contra ≈ 0,47 estimado para o experimento
   na R24: o déficit de amplitude está no blowdown do oleoduto–riser (fechamento/escoamento), não nos equipamentos, que
   quase não o alteram.
3. **Pressão do separador.** P_s p-p = 0,002–0,015 bar, 7 a 56 vezes menor que a medida (0,112 bar). O maior valor vem
   do menor S101 (0,5 m³), que é também o caso de menor período: aumentar a flutuação de P_s por complacência menor
   encurta ainda mais o ciclo, ou seja, afasta T do experimento.
4. **Fase: máximo de P_s pouco antes do mínimo de P_b, mínimo não robusto.** Em todos os casos com o S104 real e
   ganho de nível ≤ 2 (E3–E6, S6_V05, S6_V8, S6_PONLY, S6_PCFAST, S6_LCKP05), P_s tem máximo **antes** do mínimo de P_b
   (−0,7 a −6,2 s; experimento −8…−12 s). Mecanismo, lido no `cranfield.csv`: a golfada de líquido e o gás do blowdown
   chegam ao S104, o nível sobe ≈ 4,5 cm e comprime o colchão (P_s sobe); depois a V126 (0,42 → 0,60) esvazia o vaso, o
   colchão expande, p4 cai abaixo de p1 e a linha de gás **inverte** (o gás volta do S101; 16–20 % dos passos). A forma
   de onda de P_s tem então **dois** mínimos rasos, ≈ 15 s antes e ≈ 15 s depois do mínimo de P_b, de profundidade
   quase igual (±0,003 bar): a métrica do mínimo salta entre eles (+9,6…+14,6 s em E3, E5, E6, S6_V05, S6_V8,
   S6_PONLY, S6_PCFAST; −16,7 s em E4 e S6_LCKP05) sem mudança real da dinâmica. Com ganho alto (S6_LCKP8) a V126 oscila
   entre 0,21 e 0,70, a linha inverte em 52 % dos passos e o máximo de P_s passa para depois do mínimo (+21,3 s).
   Conclusão: o S104 real dá um máximo de P_s próximo do blowdown, como no experimento, mas a queda forte e
   contínua de P_s medida através do blowdown (≈ 0,09 bar entre −10 e +13 s) **não** aparece; com amplitude 20 vezes
   menor, a concordância do sinal da defasagem não é informativa.
5. **Alimentação — o maior efeito do DOE.** Com estrangulamento pela regra de Montgomery (Eq. 3.32:
   P_REC = 2(P_S + 1,2) bar(a) = 6,56 bar), a vazão para o oleoduto é constante e o caso E7 é **bit a bit** igual ao E6
   (monitor, cranfield, conservation): um volume a montante de uma restrição crítica não altera a entrada. Um volume
   **entre** a V113 crítica e o oleoduto (tubulação de medição, retenções; E7c: 0,01 m³ ≈ 4,6 m de tubo de 2", 10 kPa
   de perda na vazão média) muda o ciclo: T = 82,07 ± 0,08 s (ciclo estabelecido de 440 a 1014 s, intervalos
   80,2 → 82,0 ± 0,07 s), ΔP_b 0,207 bar, P_b mín 2,851 bar, fração de líquido perdida 0,196 — **+9,0 s (+12,3 %)**, na
   direção do experimento. A vazão de gás que entra no oleoduto passa a oscilar 81 % p-p: máximo +42 % 1,7 s antes do
   mínimo de P_b e mínimo −39 % 14,1 s depois. Na Fig. 10 do BBN (série Q_g digitalizada na R23, 4 ciclos) o máximo é
   +26…+41 % entre 2,5 e 5,7 s antes e o mínimo −14…−18 % entre 12,6 e 15,8 s depois: mesma fase, máximo da mesma
   ordem, mínimo mais profundo no modelo.

   **Teste do mecanismo — hipótese inicial refutada.** Hipótese depois de E7c: o volume apenas soma capacidade à do
   gás do oleoduto (57,4 m × A × α ≈ 0,070 m³; razão 1,15, ≈ +14 % no tempo de pressurização com o riser selado, R22:
   t_sel = V_g Δp/(K ṁ_g)). Previsões registradas **antes** das corridas (`notes.md`, 19:15): E7d (0,02 m³) ≈ 90 s; E7e
   (20 kPa) ≈ 82 s, sem mudança. Resultados: **82,96 ± 0,10 s** e **77,82 ± 0,04 s** (ciclos estabelecidos desde
   ≈ 520 s, 5–6 intervalos). O efeito satura com o volume e diminui com a restrição: não é capacidade aditiva. O que
   acompanha o acréscimo de período é a massa de gás que o volume troca com o oleoduto através da restrição em cada
   ciclo, ΔM_f = (V_f/RT) Δp_f,p-p — equivalente a 5,3 / 7,1 / 3,4 s da vazão de alimentação em E7c / E7d / E7e, para
   acréscimos de +9,0 / +9,9 / +4,8 s (1,4–1,7 s por segundo equivalente: correlação de três pontos, não uma lei).
   Leitura física: o volume armazena gás enquanto a pressão do oleoduto sobe, devolve-o no blowdown (pico da vazão de
   entrada antes do mínimo de P_b) e depois se recarrega à custa da entrada do oleoduto (vale 14–16 s depois),
   atrasando a repressurização; a restrição age como filtro (τ = (V_f/RT)/(dṁ/dΔp) ≈ 8 s em E7c, ≈ 17 s em E7d e E7e),
   e o volume só acompanha parte da excursão de pressão da entrada (Δp_f,p-p 12,7 / 8,6 / 8,2 kPa contra 20,4 kPa).
   Vazão de entrada: E7d +53 % (−0,9 s) / −38 % (+15,9 s); E7e **+27 % (−0,9 s) / −16 % (+15,8 s)**, amplitudes dentro
   das medidas (+26…+41 %, −14…−18 %), mas com T = 77,8 s. **Nenhum ponto reproduz ao mesmo tempo o período e a
   amplitude da Q_g**, e ΔP_b fica em 0,20–0,21 bar em todos. A comparação com a Q_g supõe que o medidor do BBN
   registre a vazão que entra no oleoduto (hipótese; com medição a montante do volume ele veria a vazão crítica
   constante). O volume real entre a V113 e o ponto de mistura, a perda de carga dessa tubulação e o regime da V113 na
   campanha de Wordsworth não são publicados (UNKNOWN); os valores usados são sintéticos: o resultado é uma
   sensibilidade, não um ajuste.

**Sensibilidade e identificabilidade (complemento do § 4.4; `analysis/sens25.json`).** Derivadas por diferenças em
ln θ (passos ×4, ×10), em unidades de resolução das observáveis (T 1 s, ΔP_b 0,01 bar, P_s p-p 0,005 bar,
defasagens 2 s):

| Observável (resolução) | ln V_1 | ln K_p,nível | ln K_c (T_i 300 → 60 s) | ln Δp_linha |
|---|---|---|---|---|
| T (1 s) | +3,60 | +1,52 | +0,06 | −2,09 |
| ΔP_b (0,01 bar) | +1,14 | +0,65 | +0,12 | −0,79 |
| P_s p-p (0,005 bar) | −0,95 | −0,03 | +0,14 | +0,46 |
| defasagem do máx. de P_s (2 s) | −0,88 | +4,11 | 0,00 | −0,94 |
| defasagem do mín. de P_s (2 s) | −0,12 | +4,13 | +0,04 | −1,30 |

Nas três observáveis robustas (T, ΔP_b, P_s p-p) os valores singulares são 4,79; 0,42 e 0,074 (condicionamento 65):
**uma única direção** fica acima da resolução, v₁ ≈ 0,81 ln V_1 + 0,34 ln K_p − 0,48 ln Δp_linha — a complacência
efetiva vista pelo S104 (S101 grande, linha de gás folgada e nível firme alongam o ciclo); a segunda (0,42) já está
abaixo de uma unidade de resolução por unidade de ln θ, e a terceira, dominada pelo controle de pressão, é
inobservável (multiplicar K_c por 4 e dividir T_i por 5 muda T em 0,09 s). Com as defasagens o posto aparente sobe
(6,52; 4,23; 0,18; 0,07), mas o ganho vem do salto da métrica do mínimo de P_s (2ª diferença de −10 unidades em
ln K_p): não é informação física. A distância E6 − experimento em unidades de resolução é (−12,5; −32; −21,5; +3,9;
+1,6): fechar T só com V_1 exigiria multiplicá-lo por ≈ 33 (além do limite E3, logo impossível), só com K_p por
≈ 4·10³ e só com Δp_linha dividindo-o por ≈ 400; a lacuna de ΔP_b (32 unidades) é insensível aos parâmetros de topo
(|∂ΔP_b/∂ln θ| ≤ 1,1 unidade). Nenhum ajuste admissível dos equipamentos de topo reproduziria o experimento — e
nenhum foi tentado. O volume da alimentação (E7c) não entra nessa matriz (topologia diferente) e é tratado no item 5.

**Restart através de um ciclo (complemento do § 2.2) — PASS.** Quatro continuações da E6 (RSC1–RSC4), cada uma de 40 s a
partir de arquivos de restart consecutivos (passos 10430, 10751, 11141, 11462; 634–735 s, mais de um período):
monitor, equipment, **cranfield**, conservation, boundary_conditions, front, riser_front e junction_transmission
idênticos bit a bit à corrida contínua em todas as linhas, exceto a última (passo encurtado para cair em `time_dim`);
`global_balance.csv` idêntico em todas as colunas por passo (só os resíduos acumulados diferem, porque cada corrida
acumula desde zero; os incrementos coincidem a 2,5·10⁻²⁹). RSC1 e RSC4 atravessam o mínimo de P_b com uma saída da
cabeça do riser e o remapeamento de saída para o S104; RSC2/RSC3 cobrem a recuperação e a produção
(`analysis/rs_cycle/summary.txt`).

### 4.6 SS1 autônomo × experimento e modelo BBN (P2.6) — FAIL na comparação quantitativa / EXPLORATORY

Casos E6 (S104 real, S101 2 m³, PI de nível e de pressão, vazão de gás constante) e E7c (E6 + volume entre a V113
crítica e o oleoduto); ciclos limite estabelecidos (E6: 7 intervalos de 72,82–73,12 s desde 437 s, mínimos de P_b
iguais a 2·10⁻⁴ bar; E7c: 5 intervalos de 82,0 ± 0,07 s desde 518 s); métricas na janela 600–1014 s:

| Grandeza | E6 | E7c | Experimento | Modelo BBN 2010 |
|---|---|---|---|---|
| Período T (s) | 73,05 ± 0,06 (−14,7 % / −9,1 %) | 82,07 ± 0,08 (−4,1 % / +2,1 %) | 85,6 | 80,4 |
| ΔP_b (bar) | 0,190 (−63 % / −14 %) | 0,207 (−59 % / −6 %) | 0,51 | 0,22 |
| P_b mín (bar) | 2,868 | 2,851 | 2,601 | |
| P_b máx (bar) | 3,06 | 3,06 | ≈ 3,12 | |
| P_s p-p (bar) | 0,005 | 0,005 | 0,112 | |
| Defasagem do máx. de P_s (s) | −2,2 | −2,1 | −8…−12 | |
| Defasagem do mín. de P_s (s) | +14,2 (não robusta) | +15,0 (não robusta) | +9…+13 | |
| Vazão de gás de entrada: máx. (defasagem) | constante | +42 % (−1,7 s) | +26…+41 % (−2,5…−5,7 s) | |
| Vazão de gás de entrada: mín. (defasagem) | constante | −39 % (+14,1 s) | −14…−18 % (+12,6…+15,8 s) | |
| Líquido perdido pelo riser | 0,18 | 0,20 | ≈ 0,47 | |

(Entre parênteses: desvio em relação ao experimento / ao modelo BBN.)

Figuras: `analysis/fig25/cycle_E1_E4_E6_vs_exp.png` (ciclo alinhado no mínimo de P_b: P_b, pressões do S104 e do
S101, nível do S104, aberturas da V126 e do vent, contra a Fig. 10 do BBN), `cycle_S6_V1_vs_exp.png`,
`cycle_S6_LC_vs_exp.png`, `cycle_S6_PC_vs_exp.png`; `cycle_feed_E6_E7c_vs_exp.png` (E6, E7c, E7d, E7e: P_b, vazão de gás de entrada
normalizada pela média contra a Q_g medida, pressões do volume de alimentação e da entrada do oleoduto; a forma de onda
da vazão — pico junto ao mínimo de P_b, vale 14–16 s depois, patamar — coincide com a medida; o vale de E7c/E7d é mais
profundo, ≈ 0,62 contra ≈ 0,83 da média, e o de E7e quase se sobrepõe à medida, com período 77,8 s); diagrama espaço–tempo de α por célula nos últimos 12 m do
oleoduto e no riser, E1 contra E6 (`spacetime_E1_E6_alpha.png`: frente de acumulação de líquido penetrando 2–3 m no
oleoduto, faixas de penetração do gás no riser a cada blowdown; os campos da E6 são gravados só a cada 5,1 s, os da E1
a cada 0,6 s); animação PyVista de um ciclo da E6 sobre a geometria física 1D
(`ss1_3d_E6cycle_alpha.gif`: α_g por célula, sem interpolação, ponte de líquido da junção, P_b) e séries temporais
(`timeseries_matplotlib.png`, `timeseries_pyvista.png`).

**Leitura.** A instalação reconstruída a partir da tese (S104 com a geometria real, S101, malhas de controle) é um
modelo **genérico** com parâmetros de controle e volumes **sintéticos** (§ 3.4–3.5: UNKNOWN). Os equipamentos de topo
põem o máximo de P_s pouco antes do mínimo de P_b, como na medida, mas não reproduzem o período, a amplitude de P_b, a
amplitude de P_s nem a queda de P_s através do blowdown; a concordância de sinal de uma defasagem, isolada e com
amplitude 20 vezes menor, não é validação. O achado novo está na **alimentação**: um volume entre a V113 crítica e o
oleoduto, trocando gás com ele através de uma restrição, alonga o ciclo (+4,8 a +9,9 s nos três pontos testados) e
produz uma vazão de gás de entrada com a fase medida — evidência de que a lacuna de período da R22–R24 depende do
sistema de alimentação, cujo volume e regime na campanha de Wordsworth são desconhecidos. A hipótese simples de
capacidade aditiva foi refutada pelas próprias previsões (E7d, E7e), e nenhum ponto reproduz período e amplitude da
vazão ao mesmo tempo. O período de E7c/E7d (82–83 s) mais próximo do experimento **não** é validação: volume e
restrição são sintéticos, e a amplitude de P_b continua 2,5 vezes menor. O déficit de amplitude não é fechável por
nenhum parâmetro de equipamento explorado (topo ou alimentação) e acompanha um blowdown fraco no oleoduto–riser (fração
de líquido perdida 0,16–0,20 contra ≈ 0,47), o que devolve essa parte da questão ao fechamento de deslizamento na
contracorrente inclinada (§ 6.1, BLOCKED). Estado: **FAIL** da comparação quantitativa, **EXPLORATORY** como estudo;
nenhum PASS de validação experimental é declarado.

## 5. P3 — Robustez e convergência

### 5.1 GAS × limite acústico (P3.1) — positividade fundamentada; precisão assintótica NOT_VERIFIED

**Derivação.** Balanço discreto do gás na célula i (Euler implícito; com ALE, V e as faces móveis entram como
Vⁿ⁺¹U2ⁿ⁺¹ − VⁿU2ⁿ + Δt(G_{i+½} − G_{i−½}) = 0 com G = U2(u_g − w), e a GCL garante que um estado uniforme é preservado):

U2_iⁿ⁺¹ − U2_iⁿ + (Δt/Δx)(G_{i+½} − G_{i−½}) = 0.

O fluxo limitado da R18 escreve-se G_{i+½} = c⁺ U2_i − c⁻ U2_{i+1} com 0 ≤ c± ≤ β (combinação convexa ψ do fluxo de Roe
e do upwind, ψ escolhido para que o fluxo fique no intervalo [−β U2_{i+1}, β U2_i]). Substituindo:

U2_iⁿ⁺¹ [1 + (Δt/Δx)(c⁺_{i+½} + c⁻_{i−½})] = U2_iⁿ + (Δt/Δx)(c⁻_{i+½} U2_{i+1}ⁿ⁺¹ + c⁺_{i−½} U2_{i−1}ⁿ⁺¹),

isto é, a matriz do sistema do gás é uma M-matriz (diagonal dominante, fora da diagonal ≤ 0): **U2ⁿ⁺¹ ≥ 0 sempre que
U2ⁿ ≥ 0, para qualquer Δt**, desde que a solução convergida respeite o limite (é o que o fluxo ψ impõe). Com BDF2 o lado
direito ganha −γ(U2ⁿ − U2ⁿ⁻¹): a positividade só segue se (1 + γ)U2ⁿ − γU2ⁿ⁻¹ ≥ 0 — exatamente a admissibilidade de
histórico (`bdf2_admissibility='HISTORY'`, recuo para Euler). **Não é garantia global:** as faces de junção (T1/H4/H7,
`match`) e as frentes SUBCELL têm fluxos próprios fora do limitador; a positividade de face isolada não se estende a
elas.

**Por que WAVE drena e GAS não.** Célula sem entrada de gás com o limite ativo numa face: U2ⁿ⁺¹ = U2ⁿ/(1 + βΔt/Δx).
Com β = max(velocidade de onda, |u_g|) ≈ 380 Δx/Δt o gás cai 1/380 por passo — velocidade de transporte sem
significado físico (o fluxo de Roe da onda acústica, não o gás). Com `GAS`, β = max(|u_g,L|, |u_g,R|): o limite ainda
contém o fluxo upwind (|F2(U_L)| ≤ |u_g,L| U2_L), mantém a M-matriz e um limite ativo nunca transporta gás mais
depressa que o próprio gás (consistência). Distinção de velocidades: a velocidade física de transporte do gás é u_g
(ou u_g − w em ALE); a estrutura característica do Roe (λ ≈ u ± c) governa a dissipação, não o transporte de massa
de uma fase evanescente.

**Evidência numérica.** (i) Armadilha de underflow (§ 2.4): `GAS` sem nenhum underflow em 70 s; `WAVE` a partir de
55,94 s. (ii) R24: com `GAS` FLUX completa 650 s desde t = 0 (5 ciclos, 72,79 s, balanço 6·10⁻¹¹ kg) e FLUX e FLOOR dão o
mesmo ciclo. (iii) Efeito e custo (A/B isotérmico R24): +1,27 s (1,6 %) no período em N51/Δt 0,0625, 1105 rejeições
contra 1, 2× o tempo de parede; ΔP 0,208 contra 0,204 bar. O desvio do período sob refinamento (h, Δt) **não foi
medido** (campanhas pesadas bloqueadas, § 1): a precisão assintótica do `GAS` permanece NOT_VERIFIED e a opção fica
experimental, não padrão. Casos pedidos ainda não exercitados com `GAS`: refluxo, MUSCL, BDF2 longo, contornos
dinâmicos (este último só pela fixture desde t = 0 da R24).

### 5.2 RESERVOIR/3621 (P3.2) — NOT_VERIFIED (não executado nesta rodada)

Sem trabalho novo. Nota de topologia (P1.4/P1.7): o líquido devolvido ao riser por refluxo viria do S104 pela entrada
lateral superior; com o nível abaixo da entrada (setpoint a meio span) o refluxo seria de gás, não homogêneo — a
composição externa de `outlet_backflow='RESERVOIR'` (α_reservatório fixo) não representa essa conexão.

### 5.3 Jacobiano em quádrupla (P3.3) — NOT_VERIFIED

Não executado. O Jacobiano dos equipamentos e controladores foi auditado por DF em dupla (§ 2.3: 1,24·10⁻⁶ contra erro
da referência 3,3·10⁻⁵); a referência em quádrupla dos novos ramos (controladores, linha de gás, saturação) fica pendente.

### 5.4 Refinamento temporal N101 (P3.4) — NOT_VERIFIED (checkpoint válido, campanha pesada bloqueada)

O restart da corrida `H2_F_N101_dt0.03125` interrompida em 137 s existe (`restart_step*.dat` com marca de fim). A
retomada até 650 s é uma campanha pesada (N101, BDF2, Δt 0,03125: horas); pelo critério do guarda (C: ≥ ≈ 12 GB com a pior
taxa observada) ela não pôde começar nesta rodada (C: entre 3,3 e 12,9 GB, pagefile até 22,1 GB, § 1).

### 5.5 N401 (P3.5) — NOT_VERIFIED (mesmo motivo)

### 5.6 Convergência conjunta (P3.6) — EXPLORATORY (sem dados novos)

Sem novos níveis, o envelope da R24 se mantém: temporal em N51 bem determinado (Euler Richardson 77,89 s; BDF2 77,96 s),
espacial sem regime assintótico com Roe (ordem 0,47–0,62 até N201), BDF2/MUSCL N101 → N201 +0,015 s, **T∞ ≈ 78,8 ± 0,1 s
EXPLORATORY**, sem GCI. A contribuição numérica ao período está delimitada a ≈ ±0,5 s (diferença entre esquemas e
malhas até N201) e à amplitude < 2 %; ela não explica a diferença para o experimento (85,6 s, 0,51 bar), mas a
convergência conjunta formal continua não demonstrada (eventos, frentes, remapeamentos e limitadores de 1ª ordem).

## 6. P4 — Fechamento e validação física

### 6.1 Chexal / contracorrente inclinada (P4.1) — BLOCKED com bloqueio constitutivo específico e evidência nova

Guarda 1071, `NEMOTO_PRINTED`, `NEMOTO_JF0` e `CHEXAL_PUBLISHED` preservados (nenhum código de fechamento foi
alterado). Estado crítico (fixture 1071, R24): ar–água, D = 52,54 mm, 16,85° da vertical, α = 0,4296, j = 0,445 m/s,
ρ_l = 997,10, ρ_g = 1,883 kg/m³.

**1. Natureza do estado (nova).** No estado crítico a mistura sobe (j = 0,445 m/s > 0) e **apenas o líquido inverte**
(j_l → 0⁻); não é contracorrente desenvolvida, é a fronteira do domínio cocorrente ascendente. Isso muda a pergunta:
não se procura uma correlação de contracorrente plena, mas uma lei definida e contínua através de j_l = 0 com j > 0.

**2. Bhagwat & Ghajar (2014, IJMF 59)** (PDF local, SHA256 `db5c3c98…`, lido; 8255 pontos, inclinações de −90° a +90°,
Re_tp 10–4,5·10⁶) — a correlação independente de padrão mais abrangente acessível. Eqs. (10), (11), (13)–(19)
implementadas fora do solver (`r25_bg_recovery.py`, `evidence/r25/analysis/bg_recovery.json`):

| j_l (m/s) | j_g (α = 0,4296) | C0 | U_gm (m/s) | x | dU3/dj_l |
|---|---|---|---|---|---|
| 0,1 | 0,3166 | 1,1639 | 0,2521 | 0,0059 | 999,0 |
| 10⁻² | 0,2273 | 1,1670 | 0,2521 | 0,041 | 999,0 |
| 10⁻³ | 0,2183 | 1,1675 | 0,2521 | 0,29 | 999,0 |
| 10⁻⁶ | 0,2172 | 1,1671 | 0,2521 | 0,9976 | 999,0 |
| 0⁺ | 0,2172 | 1,1671 | 0,2521 | → 1 | — |
| < 0 | — | — | — | > 1 | **indefinida** |

- Do lado cocorrente a recuperação é função (U3 estritamente monótona, dU3/dj_l ≈ ρ_l) e hiperbólica
  (c_k = ∂j_g/∂α|_j = 0,439 m/s em j_l = 10⁻²), e o limite j_l → 0⁺ é regular (C0 → 1,1671, termo (1 − x)^1,5 → 0 com
  derivada nula).
- **Para j_l < 0 a forma publicada não é real:** a Eq. (11) contém (1 − x)^1,5 com x = ṁ_g/(ṁ_g + ṁ_l) > 1 quando o
  líquido desce e o gás sobe. Qualquer continuação (|1 − x|^1,5, congelar x = 1, ramo analítico) é uma escolha sem
  dado. O Chexal (1992) troca de ramo (C3 2 → 1, R15) no mesmo ponto. **Duas correlações independentes e de bases de
  dados diferentes terminam exatamente na reversão do líquido**: a fronteira é do domínio experimental, não de um
  fechamento específico.
- Discrepância entre fechamentos no estado: a α = 0,4296 o B&G dá j_g = 0,217 m/s (j_l → 0⁺), metade do j_g do estado
  Chexal (0,445); no j_g do estado o B&G daria α = 0,609. A escolha do fechamento perto da reversão não é marginal.

**3. Escalas físicas (nova).** Eo = gΔρD²/σ = 374 (52,5 mm) e 49 (19 mm); La = √(σ/(gΔρ))/D = 0,052 e 0,143. Pelo
critério do próprio B&G (Eq. 18, Kataoka & Ishii 1987), a velocidade de deriva só recebe correção de diâmetro para
La < 0,025 (D* > 40): **os dois diâmetros estão no mesmo regime de escala de Froude** (C3 = 1). Logo, a R24 estava
errada ao dizer que os dados de 19 mm (Ghiaasiaan et al., 1995, contracorrente inclinada 0–60°) não são
transportáveis "pelo diâmetro": pelo critério de B&G eles seriam transportáveis por escala de Froude, com a ressalva de
que Eo = 49 está perto do limite em que a tensão superficial reduz o número de Froude da bolha de Taylor (Zukoski,
1966, Eo ≈ 40–60). O bloqueio passa a ser **o acesso aos dados** (só o resumo de Ghiaasiaan et al. é acessível) e a
verificação do efeito de Eo, não o diâmetro em si.

**4. CCFL.** Margem de Wallis no estado 0,164 (R24), muito abaixo da inundação: o estado é admissível e o CCFL não
determina o deslizamento.

**Bloqueio constitutivo específico (atualizado):** nenhuma correlação publicada e acessível define C0/V_gj para
j_l < 0 com j > 0 em tubo inclinado; as duas formas mais gerais (Chexal 1992, B&G 2014) terminam em j_l = 0 por
construção (troca de ramo; potência fracionária de 1 − x). A continuação exigiria dados de fração de vazio com
reversão do filme em ≈ 50 mm (ou 19 mm com verificação de Eo), não acessíveis. **Nenhum candidato opt-in foi
implementado** (sustentação matemática existe só do lado cocorrente). Próximo passo concreto: obter os dados de
Ghiaasiaan et al. (1995) e testar a escala de Froude com correção de Eo contra o lado cocorrente do B&G em j_l → 0⁺.

### 6.2 DOE contorno × fechamento (P4.2) — BLOCKED

Sem fechamento alternativo qualificado, F3/F4 não existem. F1 (Bendiksen, contorno constante) e F2 (Bendiksen, contorno
dinâmico acoplado) são E1 e E6/E7 do § 4.5.

### 6.3 Casos Wordsworth/BBN (P4.3) — reprodução do modelo PASS; validação preditiva FAIL (sem corrida nova)

Casos da R24 identificados (`R24_SS1_BASELINE.json`, grupo 7): **BBN 2010 Tabela 4, caso 8** (P_s 2,69 bar, 17,8 °C,
j_g 0,07, j_l 0,29 m/s) e **caso 11**; mais o SS1 = Tabela 3, caso 2. Separação pedida:

| Nível | Caso 8 | Caso 11 | SS1 |
|---|---|---|---|
| reprodução do modelo BBN | 142,2 s / 0,202 bar contra 137 s / 0,19 (4 %) | 146,3 / 0,291 contra 143 / 0,28 | 77,2 s (Burr) contra 80,4 s |
| verificação numérica | Euler N51 (R24), 4–5 ciclos | idem | T∞ ≈ 78,8 ± 0,1 s (§ 5.6) |
| reprodução condicionada a sinais impostos | — | — | R23: P_s e Q_g impostos aprofundam o blowdown (P_b mín. 2,59–2,61) mas pulam ciclo |
| validação experimental preditiva | **FAIL**: 109 s / 0,68 bar medidos | **FAIL**: 126 s / 0,71 bar | **FAIL** (§ 4.6) |

Reproduzir o modelo BBN (inclusive seus desvios do experimento) não é validação física.

### 6.4 Montgomery Lazy-S (P4.4) — NOT_IMPLEMENTED (limitação arquitetural demonstrada)

Caso representativo selecionado: **Caso A** (SS1, 2 bar(a); Tab. 6.1 p. 163: U_GS 0,99 m/s, U_LS 0,2 m/s, ciclo 195,9 s
[184,2–207,5], blowdown 12,8 s, golfada 85,3 L; modelo do Ap. F: perfil de 31 pontos, D 52,5018 mm, rugosidade 0,1 mm,
2,064 bar(a)). Fonte com inconsistência: a vazão de gás do Ap. F (7,423·10⁻⁴ kg/s) dá j_g ≈ 0,14 m/s a 2,064 bar(a),
≈ 7× menor que a Tab. 6.1 — precisa ser resolvida antes de qualquer comparação. O PRIMS-F não suporta a geometria:
(i) o riser é descrito só por `module_catenary` (parâmetros X, Z); um perfil por pontos exige um módulo de geometria
novo (ângulo por célula a partir da polilinha); (ii) a Lazy-S tem um **segundo ponto baixo** (base da curva em S,
(4,621; 2,624) m), onde o líquido acumula e sela (oscilação e "falta de recuperação de pressão" no S, p. 62); a
arquitetura SUBCELL rastreia uma frente no oleoduto (`front_cell`) e uma cabeça no riser (`head_cell`), não frentes
múltiplas; (iii) há trecho descendente no riser (downcomer, θ < 0) com escoamento descendente e contracorrente, fora
dos fechamentos qualificados (§ 6.1). Impor uma frente única artificial ou transportar o modelo de catenária violaria
as restrições. Necessário: geometria por polilinha + rastreamento de várias frentes + fechamento descendente
qualificado.

### 6.5 Mapas de estabilidade (P4.5) — NOT_IMPLEMENTED

O mapa-piloto exige dezenas de corridas longas (campanha pesada) — bloqueado pelo critério de disco (§ 1.2). Para
equipamentos dinâmicos, a definição das vazões médias seria a vazão de alimentação imposta (oleoduto) e os parâmetros
externos os do § 4.5; uma falha do solver seria classificada como falha numérica, nunca como estabilidade.

## 7. Regressões — PASS

Por commit: `52c2936` com `test_cranfield_equipment` (136 417 verificações), as fixtures de restart, balanço e
Jacobiano do modelo novo (§ 2.2–2.3) e o restart através de um ciclo (§ 4.5). Regressão final com
`prims_f_r25_final` (HEAD `52c2936`, árvore limpa, binário **idêntico** ao de campanha `r25b`), `final25.sh`
(todas as corridas pela classe LIGHT do guarda), `evidence/r25/regression/summary.txt`:

| Verificação | Resultado |
|---|---|
| testes Fortran (`run_unit_tests.py`, build de depuração com `-fcheck=all`) | **40/40 PASS** (novo `test_cranfield_equipment`) |
| caminho padrão, N51 20 s | monitor, conservation, fields, boundary_conditions, junction_transmission, momentum_ledger, checkpoint, rejected_proposals e run_status (exceto tempos) **idênticos** |
| opções das rodadas 13–18 (ASM, CS, PW, DELTA, IJU2, MEMO, NEWTON, SPLIT, BDF2, PICARD, COUPLED+SPLIT, Bendiksen, DYNAMIC_BURR, SUBCELL, LIMITED) | bit a bit contra as corridas de referência |
| `R18_SS1_BASELINE` N51 130 s | PASS (9 saídas bit a bit) |
| restart nativo Euler / BDF2 | PASS (passos 509, 841 / 985, 1626; recusas de arquivo truncado e de opção; arquivo Euler lido pelo BDF2) |
| livro-razão BDF2 dos remapeamentos (R23) | PASS: 2 saídas, 6 reinícios, 4,2·10⁻¹² / 4,9·10⁻¹⁴ kg; restart através da saída bit a bit |
| R22 `XF_BDF2_130` (BDF2, duas saídas) | bit a bit contra `r22f` |
| DOE da R21, pontos A e C (19,9 s) | bit a bit contra `r21e` |
| opções da R23 | FLUX (`P11V_FEE_SGR`, 30 s), contornos tabelados (`DOE_C4_GAS_PS`, 414–444 s) e BDF2 + RESTART (`T2_F_dt0.0625`, 60 s): monitor, fields e conservation **bit a bit** |
| opções da R24 | separador `DYNAMIC` (`D2_SEP`) e separador + alimentação `VALVE` (`D4_BOTH`), 414–444 s: monitor, conservation e colunas de estado do `equipment.csv` bit a bit; limite `GAS` (`P11W_FLUX_GAS`, 30 s) bit a bit |
| pytest `tests/` (`PYTHONPATH=scripts`) | **123 PASS** |
| pytest diagnósticos (`test_preflight`, `test_make_deck`, `PRIMS_BIN` = `prims_f_r25_final`, `PRIMS_BASE` = deck T95) | **22 PASS** |
| modelo `CRANFIELD` (binário de campanha = final) | restart Euler/BDF2 e ao longo de um ciclo bit a bit (§ 2.2, § 4.5); E7 = E6 bit a bit (alimentação crítica) |

## 8. Matriz de gates

| Gate | Estado | Evidência principal |
|---|---|---|
| P−1.1 backup R24 verificável | **PASS** | bundle incremental + R24 restaurados (fsck, 16 refs, 22 HEADs); 4997 membros idênticos; 119 binários; `SHA256SUMS` |
| P−1.2 armazenamento | **PASS** (orçamento definido) / campanhas pesadas **BLOCKED** | C: 3,3–12,9 GB, pagefile até 22,1 GB; critério ≈ 12 GB nunca sustentado; compactação do VHDX depende de autorização |
| P−1.3 CSV brutos | **PASS** (inventário e classificação, 12,2 GB) / meio independente **BLOCKED** | insubstituíveis fora do VHDX no mesmo disco físico; X:/Q: corporativos não usados |
| P−1.4 guarda | **PASS** | queda simulada → parada preventiva só do alvo, retomada bit a bit; evento real 16:37 sem perda; uma campanha pesada por vez (nenhuma iniciada) |
| P0.1 R24_SS1_BASELINE | **PASS** | 7 grupos, 38 corridas, manifestos; casos BBN 8/11 identificados; `baselines/R24_SS1_BASELINE.json` |
| P0.2 restart EQUIPv01 + CRANv001 | **PASS** | Euler e BDF2 bit a bit (meio do transitório) e 4 retomadas ao longo de um ciclo da E6, incluindo blowdown, saída da cabeça e remapeamento |
| P0.3 acoplamento conservativo | **PASS** | balanço acoplado ≤ 6,8·10⁻¹³ kg (Euler) / 2,6·10⁻¹² kg (BDF2); Jacobiano 1,24·10⁻⁶ (306 colunas) |
| P0.4 GAS / 3625 | **PASS** (mecanismo e correção da R24) / operação fatal 1625 **NOT_VERIFIED** | primeiro underflow WAVE 55,94 s, GAS nenhum em 70 s; do estado da falha: α² em `module_closure_law.f90:491` |
| P1.1 auditoria da tese | **PASS** | 43 parâmetros com página e status; manuais 2700/452+ não publicados |
| P1.2 Wordsworth × Montgomery × BBN | **PASS** | CONFIRMED/DERIVED/TRANSFER_HYPOTHESIS/UNKNOWN; T103 2,54 × 2,57 m³ |
| P1.3 S104 | **PASS** | V_s = 0,11812 m³, relação nível–volume exata e inversa (10⁻¹³ m) |
| P1.4 S101 | **PASS** (topologia) / volumes **UNKNOWN** | |
| P1.5 controladores | **PASS** (estrutura) / sintonias **UNKNOWN** | |
| P1.6 alimentação T103/V113 | **PASS** (Montgomery: Eq. 3.32 ⇒ vazão constante, E7 = E6 bit a bit) / transferência para BBN **FAIL** (vazões oscilaram) | E7c–E7e: volume entre a V113 crítica e o oleoduto alonga o ciclo (+4,8 a +9,9 s) e dá a fase medida da vazão de gás — EXPLORATORY (parâmetros sintéticos); hipótese de capacidade aditiva **FAIL** (previsões refutadas) |
| P1.7 tubulações externas | **PASS** (arquitetura) / dinâmica estimada | |
| P2.1 sistema S104/S101 | **PASS** (implementação; parâmetros sintéticos) | `52c2936`, 136 417 verificações, 40/40 testes |
| P2.2 PID de nível | **PASS** | anti-windup, saturação, atuador; τ_L = 0 ≠ PID preservado no modelo `DYNAMIC` |
| P2.3 controle de pressão do S101 | **PASS** (implementação) | PI/P, vent crítico |
| P2.4 identificabilidade | **PASS** (análise) | só K_p/y_eq identificável fora da saturação; SVD: uma direção acima da resolução |
| P2.5 DOE E1–E7 | **EXPLORATORY** | 7 casos incrementais + 7 sensibilidades + E7c–E7e; topo 65,5 ≤ T ≤ 75,6 s; alimentação 77,8–83,0 s |
| P2.6 SS1 autônomo | **FAIL** (comparação quantitativa) / **EXPLORATORY** | 73,05 s / 0,190 bar contra 85,6 s / 0,51 bar; nenhum PASS de validação |
| P3.1 GAS × acústico | **PASS** (derivação, M-matriz, drenagem WAVE) / precisão assintótica **NOT_VERIFIED** | |
| P3.2 RESERVOIR/3621 | **NOT_VERIFIED** | não executado |
| P3.3 Jacobiano quádruplo | **NOT_VERIFIED** | não executado |
| P3.4 N101 Δt 0,03125 | **NOT_VERIFIED** | restart válido; campanha pesada bloqueada |
| P3.5 N401 | **NOT_VERIFIED** | idem |
| P3.6 convergência conjunta | **EXPLORATORY** | T∞ ≈ 78,8 ± 0,1 s (R24), sem dados novos |
| P4.1 Chexal | **BLOCKED** (bloqueio constitutivo específico, evidência nova) | B&G indefinido para j_l < 0; La ≥ 0,025 nos dois diâmetros |
| P4.2 DOE contorno × fechamento | **BLOCKED** | sem fechamento alternativo admissível |
| P4.3 Wordsworth/BBN | **PASS** (reprodução do modelo BBN) / **FAIL** (validação preditiva) | casos 8 e 11, SS1 |
| P4.4 Lazy-S | **NOT_IMPLEMENTED** | caso A extraído; geometria por polilinha e frentes múltiplas inexistentes |
| P4.5 mapas | **NOT_IMPLEMENTED** | campanha pesada bloqueada |
| Regressões | **PASS** | § 7: binário final = campanha; 40/40 Fortran; pytest 123 + 22; padrão e opções R13–R24 bit a bit; restart Euler/BDF2; baseline R18 |

## 9. Bloqueios, espaço e próximos passos

**Bloqueios.**

1. **Armazenamento** (P3.4, P3.5, P4.5 e qualquer campanha pesada): o C: não sustentou ≈ 12 GB livres (critério do
   guarda com a pior taxa observada). Regularização possível: compactar o VHDX (≈ 34 GB de folga no ext4 no fechamento, procedimento
   da R23) ou um destino de armazenamento autorizado — ambos exigem autorização específica do usuário (não executados).
2. **Dados da instalação** (P1.4–P1.6, P2.4–P2.6): configuração e volume da alimentação nas campanhas de Wordsworth
   (o mais influente), volume do S101, sintonias dos controladores 452+ e 2700, curvas (C_v) da V126 e do vent, volume
   de gás excedente V_EG do S104. Fontes a obter: tese de Wordsworth (1998), relatório de Das (2001), registros da Three Phase Facility.
3. **Fechamento na reversão do líquido** (P4.1/P4.2): dados de fração de vazio com j_l < 0 e j > 0 em tubo inclinado
   (Ghiaasiaan et al., 1995, 19 mm — só o resumo é acessível) para testar a escala de Froude com correção de Eo.
4. **Lazy-S** (P4.4): geometria por polilinha, rastreamento de várias frentes e fechamento descendente qualificado.
5. **Operação fatal 1625** (P0.4): isolar exige continuar após armadilhas benignas (instrumentação por contagem).

**Espaço** (fim da rodada, 27/11 20:28; `RES/r25/guard/samples.tsv`): C: **8,7 GB livres** (mínimo da rodada 3,3 GB
às 16:37, máximo 12,9 GB); pagefile 21,6 GB; carga comprometida 48,4 de 53,7 GB; VHDX 236 356 MB (inalterado desde a
R24) com ext4 em 202 620 MB → folga ≈ 33,7 GB dentro do VHDX; memória disponível no WSL 12,4 GB. `RES/r25` ocupa
1,6 GB; `evidence/r25` 71 MB (702 arquivos). O guarda terminou em PAUSE (orçamento −3,3 GB para campanhas pesadas):
nenhuma campanha pesada pode começar sem regularização.

**Evidências** (`validation/diagnostics/ss1_mesh_20261123/evidence/r25/`, `SHA256SUMS`): `runs/<id>/` (run_status,
manifesto, contratos, fim do stdout — inclusive os rastros das armadilhas de underflow U2_*/U3_* —, `monitor.csv.gz`
e `cranfield.csv.gz` completos das corridas E3–E7e e S6_*, `equipment.csv.gz` das E7*, últimos 100 s do monitor das
demais),
`manifests/` (decks e manifestos), `analysis/` (`R24_SS1_BASELINE.json`, `q25_summary.txt`, `doe25.json`/`.txt`,
`sens25.json` — `sens25_partial.json` é a versão sem S6_GL50 —, `bg_recovery.json`, `jac_audit/`, `cf_fix/`, `p14/`, `rs_cycle/summary.txt`), `fig/` (ciclos
alinhados, sensibilidades, GIF PyVista e séries temporais), `regression/` (`summary.txt`, `options.txt`, `pytest.log`,
testes unitários), `operations/` (amostras do guarda, teste 5, incidente, logs e `SHA256SUMS` do backup, toolchain,
inventário dos CSV brutos), `logs/` e `tools/` (scripts), `montgomery/pdf_page_map.csv` (mapa de páginas; nenhum
texto da tese). Resultados brutos completos em `RES/r25/runs` (não versionados; reproduzíveis por binário + deck +
restart).

**Próximos passos, em ordem de valor.**

1. Documentar a alimentação de gás da campanha de Wordsworth (regime da V113, posição do T103 e da medição, volume de
   tubulação entre a restrição e o ponto de mistura): é o parâmetro de maior efeito encontrado (§ 4.5, item 5) e a
   série Q_g da Fig. 10 permite testá-lo diretamente. Com esses dados e os do S101/controladores (bloqueio 2), o E7c
   passa de EXPLORATORY a uma comparação com parâmetros documentados — o modelo e a verificação já existem.
2. Atacar o déficit do blowdown (fração de líquido perdida 0,18 contra ≈ 0,47), que domina a lacuna de amplitude: é o
   fechamento perto da reversão do líquido (bloqueio 3), não os equipamentos.
3. Com o armazenamento regularizado: retomada N101 Δt 0,03125, N401, precisão assintótica do `GAS`, mapas.
