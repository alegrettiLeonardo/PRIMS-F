# PRIMS-F — Rodada 24: contornos dinâmicos, falha 3625, convergência e validação preditiva do SS1

Data: 27/11/2026. Worktree `~/Documentos/PRIMS-F-ss1-mesh-20261123`, branch
`implementation/ss1-mesh-muscl-countercurrent-20261123`. Sem push, merge ou alteração da `main` (`f3717dd`) e do PR #5.
Commits locais: `9046dd2` (equipamentos concentrados), `39c461a` (limite de positividade na velocidade do gás) e o
commit deste relatório. Binário final `prims_f_r24_final` (SHA256 `4daf6171…`, recompilado do HEAD `39c461a` com árvore
limpa: idêntico ao binário de campanha `r24d`). Resultados brutos em `RES/r24`; evidências versionadas em
`validation/diagnostics/ss1_mesh_20261123/evidence/r24/` (`SHA256SUMS`).

## 0. Resumo

1. **Separador e alimentação gasosa implementados (opt-in) e acoplados implicitamente.** A pressão do separador é
   resolvida dentro do fluxo de contorno da saída (condensação estática de uma incógnita), de modo que o fluxo da face
   e a entrada do vaso são o mesmo número e o Jacobiano por diferenças finitas do contorno já contém d p_s/dU. Mesmo
   esquema temporal do passo (Euler ou BDF2 com o mesmo γ). Verificado contra soluções fechadas (BDF2 ordem 2,01),
   balanço acoplado 10⁻¹¹–10⁻¹⁵ kg, Jacobiano por auditoria de DF, restart bit a bit (Euler e BDF2).
2. **DOE físico e sensibilidade (parâmetros sintéticos): o separador governa o ciclo, a alimentação quase não.** Com
   restrição de gás fixa e controle de nível lento (τ_L = 30 s) o período cai de 77,2 para 50,8 s e a amplitude de 0,204
   para 0,117 bar (efeitos −26,5 s e −0,087 bar; a válvula de alimentação a 4 bar dá +0,2 s). O sinal depende do
   controle de nível: lento → estabiliza (até suprimir o SS1 com 0,1 m³); ideal → amplifica (82,5 s, 0,30 bar, na
   direção do experimento), porém com a fase de P_s oposta à medida. O experimento tem P_s caindo durante o blowdown e
   a vazão de gás subindo 60 % antes do mínimo de P_b: nenhum conjunto testado reproduz período, amplitude e fases ao
   mesmo tempo. O SS1 autônomo **não** reproduz o experimento com as hipóteses sustentadas pela fonte; a diferença
   aponta para o controle do separador e a linha de gás, cujos parâmetros não estão publicados.
3. **Falha 3625/FLUX resolvida.** Causa: o limite de positividade com a velocidade de onda (≈ c_l) drena a cauda de gás
   da base do riser por um fator ≈ 380 por passo, e o resíduo FLUX resolve essa drenagem numérica até o underflow
   (α = 10⁻²⁸⁹). `gas_flux_bound_speed='GAS'` (velocidade do gás no limite): FLUX desde t = 0 até 650 s, 5 ciclos
   estabelecidos, T = 72,79 s, balanço 6·10⁻¹¹ kg.
4. **Convergência.** Temporal em N51: Euler 4 níveis (Richardson 77,89 s) e BDF2 + RESTART (77,96–78,00 s,
   Δt 0,015625 dentro da dispersão) concordam a 0,07 s. BDF2 + RESTART qualificado em N201 (Roe 78,49 s; MUSCL 78,74 s,
   sem pico de vazio). Espacial: ordem 0,47–0,62 com Roe até N201 (não assintótica), mas BDF2/MUSCL já não muda de N101
   para N201 (+0,015 s): T∞ ≈ 78,8 ± 0,1 s (EXPLORATORY, sem GCI). N401 não executado.
5. **Chexal:** a recuperação conservativa pelo Chexal no estado crítico de contracorrente inclinada não é uma função
   (3 raízes, derivada que troca de sinal, onda de vazio degenerada); nenhuma fonte acessível sustenta um fechamento
   para 52 mm em contracorrente inclinada (o único conjunto inclinado encontrado tem 19 mm). BLOCKED com demonstração.
6. **Operação:** backup R23 verificado (restauração do Git testada); incidente de 26/11 explicado (pagefile +16,6 GB,
   comprovado pelo log NTFS); guarda nova com teto de corridas graduado e teste de parada/retomada bit a bit; quatro surtos externos de
   carga comprometida do Windows (−5,6 GB às 08:33, −9 GB às 09:26, −7,7 GB às 11:29, −9,7 GB às 13:37) tratados
   pelo guarda, com duas paradas preventivas bem-sucedidas; a última encerrou a fila de lançamentos (τ_L = 5 s,
   retomada N101 Δt 0,03125 e N401 não executados).

## Matriz de gates

| Gate | Estado | Evidência principal |
|---|---|---|
| P−1.1 backup R23 verificado | **PASS** | bundle restaurado e conferido (16 refs, 23 HEADs), 2680 membros idênticos às origens, SHA256SUMS; resultados brutos > 2 MB listados como **não protegidos** |
| P−1.2 incidente de disco | **PASS** | pagefile +16,6 GB comprovado (NTFS 141/142), `rustc.exe` ativo na falha, VHDX +32 MB; ≈ 6 GB não atribuídos (hipótese); compactação não executada |
| P−1.3 armazenamento | **PASS** | estimativas por malha; corridas gravam na folga de ≈ 42 GiB do VHDX; nada excluído |
| P−1.4 guarda | **PASS** | teste com queda simulada: parada preventiva só do solver alvo, retomada bit a bit; paradas reais às 09:26 e 13:37 bem-sucedidas; defeito de auto-kill encontrado e corrigido |
| P0.1 R23_SS1_BASELINE | **PASS** | `baselines/R23_SS1_BASELINE.json` |
| P0.2 RESTART | **PASS** | balanço por tipo de evento ≤ 1,7·10⁻¹³ kg; restart bit a bit através de eventos; livro-razão 3,9·10⁻² → 4,2·10⁻¹² kg (massa líquida) |
| P0.3 Jacobiano do limitador | **PASS** | papel individual das quatro correções (ablação em duas janelas); derivadas da R23 preservadas |
| P0.4 9621 | **PASS** | 650 s, 5 ciclos estabelecidos, 72,40 s; Δt 0,125 já estabelecido na R23 |
| P1.1 3625 / FLUX | **PASS** | causa (drenagem acústica + underflow) demonstrada; `GAS`: FLUX desde t = 0, 5 ciclos, conservação; opção não recomendada como padrão (desloca T em +1,6 %) |
| P1.2 RESERVOIR / 3621 | **BLOCKED** | sem trabalho novo |
| P1.3 Jacobianos quádruplos | **NOT_VERIFIED** | não executado |
| P1.4 fluxo gasoso | **EXPLORATORY** | limite `GAS`, ablação STRUCTURED; projetores até 10⁻³⁰ com `GAS` não verificados |
| P1.5 histórico BDF2 | **PASS** | frequência por ciclo, fração em Euler, dependência de h e Δt, impacto na ordem |
| P2.1 instalação | **PASS** (arquitetura) | tabela de parâmetros; dinâmicos desconhecidos |
| P2.2 séries digitalizadas | **PASS** | janela, resolução, FFT, fases, unidades |
| P2.3 separador dinâmico | **PASS** (genérico, dados sintéticos) | implementação, teste unitário, balanços, positividade, Euler/BDF2, Jacobiano, restart; **não** é validação da bancada |
| P2.4 alimentação dinâmica | **PASS** (genérico, dados sintéticos) | `VALVE`/`VOLUME_VALVE`, idem |
| P2.5 acoplamento conservativo | **PASS** | condensação estática; fluxos iguais e opostos; balanço acoplado por fase; restart bit a bit |
| P2.6 DOE físico | **EXPLORATORY** | efeitos separador −26,5 s / −0,087 bar, alimentação +0,2 s; sensibilidade: o sinal depende do controle de nível |
| P2.7 SS1 autônomo | **EXPLORATORY** (avaliado; não reproduz o experimento) | 50,9 s / 0,118 bar contra 85,6 s / 0,51 bar |
| P3.1 BDF2/MUSCL N51–N201 | **PASS** | BDF2/Roe e BDF2/MUSCL + RESTART em N201 sem pico de vazio; MUSCL N101 → N201 +0,015 s |
| P3.2 refinamento temporal | **PASS** | Euler 4 níveis, BDF2 4 níveis |
| P3.3 N401 | **NOT_VERIFIED** | não executado (processamento) |
| P3.4 ordem espacial | **PASS** (ausência de regime assintótico demonstrada até N201) | ordens 0,47–0,62 |
| P3.5 convergência conjunta | **EXPLORATORY** | T∞ ≈ 78,8 ± 0,1 s, sem GCI |
| P4.1 Chexal | **BLOCKED** (impossibilidade específica demonstrada) | recuperação não inversível; sem dados de 52 mm |
| P4.2 DOE contorno × fechamento | **BLOCKED** | sem fechamento alternativo admissível |
| P4.3 decomposição do blowdown | **PASS** | gravidade 95 %; cadeia causal do separador |
| P4.4 casos independentes | **PASS** (reprodução condicionada do modelo BBN) / **FAIL** (validação preditiva da amplitude) | 2 casos da Tabela 4 |
| P4.5 mapas de estabilidade | **NOT_IMPLEMENTED** | processamento |
| Regressões | **PASS** | § 7 |

## 1. P−1 — Segurança operacional

### 1.1 Backup da R23 (P−1.1) — PASS

Cópia fora do VHDX em `rotordin_frontend/artifacts/primsf-r24-20261127/backup/` (NTFS do C:, 214 MB; não é um
segundo disco):

| Item | Conteúdo | Verificação |
|---|---|---|
| `prims-f-all-refs.bundle` (134 MB) | todo o histórico Git, 16 refs, inclui `2bc3714`, `33bece6`, `ba19070`, `main` `f3717dd` | `git bundle verify`; restauração em repositório vazio (`RES/r24/restore_test/repo.git`), `git fsck` sem erro, refs restauradas = refs do backup = refs vivas; os 23 HEADs de worktree (inclusive destacados) restauráveis; `module_simulate_pipe_riser.f90@ba19070` restaurado com o mesmo SHA256 |
| `worktrees/` | status, diff e não rastreados das 7 worktrees com trabalho não versionado (as mesmas da R23) | — |
| `r23-essential.tar.gz` (72 MB) | todos os arquivos < 2 MB da R23, todos os restarts/checkpoints/estados rejeitados, os binários `prims_f_r23*` (2680 arquivos) | cada membro comparado, sem extrair, com a origem: 2680/2680 idênticos |
| `scratchpad-r22-r24.tar.gz` | scripts de campanha das rodadas 22–24 (ficam no Temp do Windows) | listagem |
| `reference_pdfs.sha256` | hashes dos PDFs de referência (já fora do VHDX) | — |
| `UNPROTECTED_RAW_*.txt/tsv` | CSVs brutos > 2 MB **não** protegidos: R23 1,63 GB em 159 arquivos; rodadas anteriores listadas por rodada | — |
| `SHA256SUMS` | 31 arquivos | OK |

O backup da R23 (`artifacts/disk-cleanup-r23-20261126/primsf-safety-copy/`) continua verificando e cobre as
rodadas ≤ 22. **Não há backup integral dos resultados brutos** (≈ 11 GB de CSV no total): eles estão listados e só
existem no VHDX. Uma cópia para o X: (rede corporativa, 8,8 TB livres) seria a primeira cópia em outro disco, mas
depende de autorização.

### 1.2 Incidente de disco de 26/11 15:51 (P−1.2) — PASS (consumo identificado, com uma parcela não atribuída)

Registros usados: log `Microsoft-Windows-Ntfs/Operational` (eventos 141 = disco cheio, 142 = resumo horário com o
tamanho do pagefile), BITS, log de sistema, registro do incidente da R23, tamanhos atuais dos VHDX e do `target` do Rust.

| Grandeza | Antes (resumo 14:53) | No incidente | Fonte | Status |
|---|---|---|---|---|
| espaço livre do C: | 23,14–23,82 GB | 0 B para o usuário (15:51:43) | NTFS 142/141 | comprovado |
| `pagefile.sys` | 11,18 GB | **27,81 GB** (evento 141 de 15:51:43); 25,90 GB (15:53); 20,56 GB (16:53, 17:53); 11,18 GB (18:53) | NTFS 141/142 | **comprovado: +16,6 GB** |
| espaço "livre" do NTFS no instante da falha | — | 5 432 614 912 B = armazenamento reservado do Windows (5 428 375 552 B) | NTFS 141 | comprovado: o usuário via 0 |
| processo cuja escrita falhou | — | `rustc.exe` (15:51:43), depois `System` (15:52:34) | NTFS 141 | comprovado |
| VHDX `weg-linux` | 230,8 GiB | +32 MB | registro da R23; tamanho atual idêntico (247 837 229 056 B) | comprovado: a campanha não consumiu o C: |
| outra sessão: pack Git em `rotordin_frontend` | — | 560 MB | registro da R23 | comprovado |
| outra sessão: build Rust/Tauri `artifacts/sbcalc-020/.../target` | — | gravou 1,76 GB na hora seguinte (rebuild); os arquivos de 15:xx foram sobrescritos | NTFS + mtime | o volume das 15:xx não é recuperável |
| VHDX `Ubuntu-24.04` | 13,7 GB (R23) | hoje 14,35 GB | — | crescimento no intervalo não medido |

Decomposição: dos ≈ 23,2 GB consumidos, **16,6 GB são o crescimento do pagefile** (comprovado), 0,56 GB o pack
Git, 0,03 GB o VHDX do PRIMS-F; ≈ 6 GB ficam com o build do Rust, o outro VHDX e gravações menores (hipótese, não
medida). O pagefile cresce quando a carga comprometida (commit) se aproxima do limite: às 06:50 de hoje o commit era
40–42 GB para um limite de 43,5 GB, com o pagefile em 11,4 GB, ou seja quase sem folga. O consumidor do commit
naquele minuto não está registrado (não há evento Resource-Exhaustion); a hipótese é a soma de um build Rust
paralelo (`rustc.exe` estava ativo), a VM do WSL e os navegadores. O mesmo padrão ocorreu às 10:52 do mesmo dia
(pagefile 26,0 GB, livre 4,7 GB, falha de alocação do Chrome às 10:58), também com build Rust no período.

Compactação do VHDX proposta na R23: **não executada** (tamanho físico idêntico, 230,8 GiB; só logs de pré-checagem).

### 1.3 Armazenamento (P−1.3) — PASS

| Corrida | Tamanho medido/estimado |
|---|---|
| N51, 800–1000 s | 100–130 MB (+5 MB de `equipment.csv`) |
| N101, 650 s | 115–160 MB |
| N201, 650 s | 190–200 MB (`fields.csv` 124 MB) |
| N401, 650 s | ≈ 400–500 MB (estimado: 2× N201) |
| R24 inteira (DOE, sensibilidade, convergência, diagnósticos) | ≈ 3,5 GB |

O ext4 do `weg-linux` usa 189–194 GiB num VHDX de 230,8 GiB: as gravações novas reutilizam ≈ 42 GiB já alocados no
arquivo (confirmado na R23: +32 MB de VHDX com 1,8 GB gravados) e **não aumentam o C:**. O risco do C: é externo
(pagefile, outras sessões), e por isso o orçamento do guarda (1.4) desconta o pagefile. Saída compacta disponível:
`field_interval_s` (o `fields.csv` é 60–75 % do tamanho), mantido em 0,5 s para comparabilidade com a R23. Nenhuma
exclusão, compactação, fstrim, diskpart ou shutdown foi executado.

### 1.4 Guarda de disco e memória (P−1.4) — PASS

`RES/r24/guard24.sh` (a cada 30 s): espaço do C: e do ext4, tamanho do VHDX, commit/limite de commit e pagefile do
Windows (via `powershell.exe`, ≈ 1 s), MemAvailable do WSL, taxa de queda em 2 min e pior taxa observada (iniciada
com 93 MB/s do incidente). Orçamento de lançamento
`C_livre − 5 GiB (piso) − 0,5 GiB (checkpoint) − max(pagefile_pico − pagefile_atual, pior_taxa × 60 s) − crescimento_do_VHDX`,
com pagefile de pico 27,8 GB do incidente: hoje o termo externo é 16,4 GB e o orçamento ≈ 1,3 GB, suficiente porque
as corridas gravam na folga do VHDX. Parada **preventiva** (mata só os solvers) quando o espaço previsto em 60 s
fica abaixo de piso + reserva; parada de emergência abaixo do piso. Lançadores (`slot.sh`, `slot2.sh`, `slotc.sh`,
`slotd.sh`, todos com a mesma trava `flock`): no máximo 4 corridas no total, no máximo 2 do binário R24, 1
diagnóstica e 1 pesada da fila de convergência.

Desvio operacional registrado: às 07:01 o teste de fumaça subiu 2 corridas curtas com as 3 da
campanha (5 simultâneas por ≈ 2 min, acima do limite de 4). Uma segunda tentativa que subiria 6 foi bloqueada pelo
classificador de permissões; a partir daí todos os lançamentos passam pelos lançadores com trava.

Qualificação (`evidence/r24/operations/p14_test*.log`): instância de teste com estado próprio e queda **simulada** do
espaço (arquivo `fake_avail_mb`, 20 000 → 5 400 MB; o disco real não foi tocado). Teste 1: a retomada foi bit a bit,
mas o `pkill -f` do guarda casou com os próprios argumentos e o guarda se matou antes de gravar o STOP (defeito
corrigido: só processos cujo executável é um solver PRIMS-F são mortos). Teste 4 (versão final `guard24d.sh`): parada
preventiva, só o solver alvo morto (PID registrado no STOP), 3 corridas de produção intactas, guarda sobrevivente;
retomada pelo `restart_step6709.dat` atômico **bit a bit** contra a referência ininterrupta (monitor, conservation,
fields, boundary_conditions, junction_transmission, checkpoint). Política final: o guarda publica `MAXRUN` = 4 (sem
risco), 2 (orçamento negativo só pelo pagefile) ou 0 (nem a pior taxa observada cabe); todos os lançadores respeitam
`MAXRUN` sob a mesma trava.

Eventos reais durante a rodada (todos externos ao PRIMS-F: VHDX inalterado, memória do WSL inalterada, picos de carga
comprometida do Windows com extensão do pagefile; `RES/r24/incidents/`):

| Hora | Queda do C: | Pagefile | Ação do guarda |
|---|---|---|---|
| 08:33 | 23,1 → 17,5 GB em ≈ 3 min | 11,4 → 12,5 GB | PAUSE (sem lançamentos) → política graduada |
| 09:26 | 17,4 → 8,2 GB em ≈ 30 s | 12,5 → 18,9 GB | **parada preventiva** (3 corridas; retomadas por restart) |
| 11:29 | 20,9 → 13,2 GB em ≈ 30 s | 13,7 → 19,1 GB | teto 2 corridas; sem parada |
| 13:37 | 16,8 → 7,1 GB em ≈ 35 s | 17,5 → 23,7 GB | **parada preventiva** (2 corridas; relatadas como parciais); fila encerrada pela regra de risco |

Nenhuma exclusão, compactação, fstrim, diskpart, shutdown ou alteração do pagefile foi feita. Os arquivos de STOP foram
renomeados (registro preservado) para liberar a retomada.


## 2. P0 — Consolidação da R23

### 2.1 R23_SS1_BASELINE (P0.1) — PASS

`baselines/R23_SS1_BASELINE.json`: commits (`33bece6` código, `ba19070` documentação, `main` `f3717dd`), SHA256 completo
do binário `prims_f_r23_final` (28cee12a…, recompilado do HEAD na R23: idêntico) e de `r23e`, compilador (GNU
Fortran 13.3.0) e bibliotecas (OpenBLAS 0.3.26), conjuntos de opções (isotérmico `BURR_ISOTHERMAL_SS1_R23`, histórico
`R22_SS1_ROBUST` + RESTART, fixture FLUX, BDF2, MUSCL, contornos tabelados), SHA256 das fixtures de estado inicial, do
corpo dos decks BBN de referência e das tabelas de contorno, manifestos das corridas que sustentam os números da R23.
Reprodutibilidade: a regressão final da R23 (bit a bit) e, nesta rodada, D1 com o binário R24 é bit a bit a corrida
`BCREF_E_N51` da R23 (414–800 s). Nenhum DOE foi repetido.

### 2.2 Qualificação do `bdf2_remap_history='RESTART'` (P0.2) — PASS

Corridas BDF2 + RESTART da R23 (N51 Δt 0,125/0,0625/0,03125, N101 Roe e MUSCL), janela t ≥ 250 s,
`r24_bdf2_events.py` (`evidence/r24/p15/bdf2_events.json`). Eventos por ciclo (iguais nos três Δt de N51): formação da
frente 1,17, travessias para cima e para baixo 2,33 + 2,33 (remapeamentos), desaparecimento 1,17, criação da cabeça
1,17, **travessias da cabeça 58,3** (N101: 125), saída da cabeça 1,17. Em todos os tipos de evento o passo aceito
fecha o balanço do `global_balance.csv` (inventários antes/convergido/depois, fluxos, transferência do remapeamento):

| Corrida | resíduo de massa líquida (máx., kg) | gás (kg) | momento (relativo) | nos passos de evento |
|---|---|---|---|---|
| N51 Δt 0,125 | 1,4·10⁻¹³ | 7,9·10⁻¹⁶ | 9,1·10⁻¹⁴ | ≤ 1,2·10⁻¹³ / 3,3·10⁻¹⁶ |
| N51 Δt 0,0625 | 1,6·10⁻¹³ | 5,2·10⁻¹⁶ | 3,7·10⁻¹⁴ | ≤ 1,1·10⁻¹³ / 4,7·10⁻¹⁶ |
| N51 Δt 0,03125 | 1,6·10⁻¹³ | 6,0·10⁻¹⁵ | 1,3·10⁻¹² | ≤ 1,2·10⁻¹³ / 3,7·10⁻¹⁶ |
| N101 Roe | 2,0·10⁻¹³ | 7,1·10⁻¹⁶ | 2,3·10⁻¹⁴ | ≤ 1,7·10⁻¹³ / 7,1·10⁻¹⁶ |
| N101 MUSCL | 1,8·10⁻¹³ | 7,3·10⁻¹⁶ | 1,3·10⁻¹⁴ | ≤ 1,7·10⁻¹³ / 6,1·10⁻¹⁶ |

As grandezas integradas Q = V U entram no remapeamento conservativo (a transferência aparece na coluna de
contabilidade do balanço, não como resíduo); o resíduo de Rankine–Hugoniot da frente é registrado em `front.csv`; o
restart bit a bit através de eventos (travessias, saída) está na regressão (§ 7: restart BDF2 após os passos 985 e
1626, livro-razão através da saída). A fixture do livro-razão da R23 mede a **massa líquida** do sistema: 3,9·10⁻² kg
com o binário anterior à correção (`a2a3150`, a história do BDF2 reaplicava o remapeamento da saída) e
4,2·10⁻¹² kg (líquido) / 4,9·10⁻¹⁴ kg (gás) depois; reproduzida na regressão final.

### 2.3 Jacobiano do limitador e as quatro correções do FLUX (P0.3) — PASS

Derivadas (R23, preservadas como referência): Jacobiano exato do limite ativo contra diferenças finitas em 107 faces /
641 colunas, erro 3,7·10⁻¹⁰ em dupla e 1,4·10⁻¹⁴ em quádrupla; o legado `PSI` (sem ∂ψ/∂U) tem erro 1,0
(`evidence/r23/analysis/gfj_*`). Distinção: (i) **Jacobiano consistente** do resíduo = `EXACT` (derivada do fluxo
efetivamente usado, ramo do limite ativo, inclusive β quando seu argumento é uma velocidade do gás, caso do limite `GAS`
desta rodada); (ii) **escalonamento congelado** = `FLUX_FROZEN` (a escala do gás do teste de descida é a do iterado
base: não entra na derivada); (iii) a **derivada total do resíduo escalonado** só existiria com escala dependente do
iterado (variante `FLUX`) e não é usada: a direção de Newton é invariante a um escalonamento diagonal fixo, que só muda o
teste de aceitação; `EQUILIBRATED` atua no condicionamento do sistema linear. `STRUCTURED` (R22) é a construção da linha
gasosa dos autovetores, independente dos três.

Ablação nova (uma correção removida de cada vez, demais ligadas, binário `prims_f_r23_final`;
`evidence/r24/analysis/p03_ablation.txt`):

| Sem | desde t = 0 (fixture P11V; todas: 66,567 s, 9625) | desde 100 s (fixture P11T; todas: 130 s) | papel |
|---|---|---|---|
| `EXACT` | 60,23 s (9625) | 125,83 s (9625) | **necessária** nas duas janelas |
| `FROZEN` | 66,567 s (igual a todas) | 130 s | dispensável com as outras três |
| `EQUILIBRATED` | 60,08 s (falha da globalização) | 100,15 s (falha da globalização) | **necessária** nas duas janelas |
| `STRUCTURED` | **130 s** (passa 66,57 s) | 130 s (Δt até 5·10⁻³ s, 48 rejeições) | não é necessária aqui; com o limite `WAVE` é ela que expõe a cauda de gás à drenagem acústica (§ 3.1); a linha zerada do LAPACK abaixo de U2 ≈ 10⁻¹⁸ esconde a cauda, outro artefato |

Rastreabilidade: as quatro opções estão nos decks e manifestos; as regressões das opções R23 com o binário R24 são bit
a bit (§ 7).

### 2.4 Falha 9621 além da fixture (P0.4) — PASS

`P04_9621_EXT`: continuação, pelo `restart.dat` nativo, de `P13_9621_RESTART` (estado R21 `TR_B_N51_dt0.015625`, EOS
histórica, conjunto robusto R22 + RESTART, BDF2, Δt_max 0,015625 s) de 130 s até 650 s: **COMPLETED**, 41 654 passos,
15 rejeições, 557 reinícios de história (415 por evento, 516 por positividade, 3 por rejeição; 2,8 % dos passos em
Euler). Critérios R19–R23 (`r22_physics.py`, `r23_cycles.py`, `evidence/r24/p04/`):

| Métrica | Valor |
|---|---|
| ciclos após 130 s | 6, período 72,403 ± 0,004 s |
| ciclos estabelecidos (critério a priori) | **5**, retorno de Poincaré 3,4·10⁻⁴ |
| P_b mín./máx., amplitude | 2,792 / 3,059 bar, 0,267 bar |
| penetração máxima da frente no oleoduto | 3,39 m |
| etapas | formação 16,2 s, produção 37,6 s |
| α_B da cabeça na saída | 0,079 (sem pico artificial) |
| frentes/eventos por ciclo | formação/desaparecimento 1,17; travessias 3,67 + 3,67; cabeça 58,3 travessias, 1,17 saídas |
| balanço de massa (run inteiro) | 3,1·10⁻¹⁰ kg (líquido), 2,6·10⁻¹² kg (gás); por passo ≤ 1,7·10⁻¹³ / 1,1·10⁻¹⁴ kg |
| tempo selado vs ΔM/ṁ_g | 53,86 s vs 53,81 s |

A configuração BDF2 com Δt_max 0,125 s, que na R22 não estabelecia ciclo, já tem ciclos estabelecidos com RESTART
na R23 (`T2_F_dt0.125`, T = 77,70 ± 0,10 s, 6 ciclos após 250 s): evidência reaproveitada, não repetida.

## 3. P1 — Robustez numérica

### 3.1 Falha 3625 / FLUX (P1.1)

**Reprodução e localização.** `P11V_FEE_SGR` (R23: EOS histórica, SUBCELL + HEAD, as quatro correções da R23) para em
66,567 s: o passo de 66,5668 s é aceito depois de 11 rejeições com 3625 (= 2000 + 1625, falha de avaliação da face
da junção, índice 53) e o passo seguinte morre em `prepare_dissipation` (9625 = 8000 + 1625) **no estado aceito**.
Estado aceito (`checkpoint.dat`): células 50–51 do oleoduto líquidas (U2 = 0 exato, células líquidas do SUBCELL), e no
riser U2 = 4,5·10⁻²⁹³ (denormal) na primeira célula, 1,9·10⁻¹²⁷ na segunda, 9·10⁻²⁵ na terceira.

**Mecanismo** (`fields.csv`): α da primeira célula do riser cai por um fator ≈ 10²¹ a cada 0,5 s, de 1,3·10⁻¹⁴ (59,6 s)
a 1,2·10⁻²⁸⁹ (66,57 s) — decaimento geométrico exato de 1/(1 + β Δt/Δx) por passo com β ≈ 380 Δx/Δt, isto é, o
limite de positividade ativo G = β U2 com β = max(velocidade de onda, |u_g|) ≈ c_l drena a cauda evanescente de gás na
velocidade acústica do líquido (achado da R19, "o gás sai a β ≈ c_l"). Com o resíduo padrão (`FLOOR`) o Newton não
resolve o gás abaixo do piso de escala, e o mesmo α para em 10⁻¹⁷–10⁻³² e volta a subir (`R0w_LIM18`, mesmas opções sem
FLUX); com `FLUX` o Newton resolve exatamente a solução discreta, que chega ao underflow do ponto flutuante em ≈ 7 s
de vedação. A face da junção (líquido | riser com U2 denormal) falha então na avaliação.

**Classificação.** Não é inexistência de solução (a solução discreta existe e é positiva em aritmética exata: U2
decresce geometricamente), nem falha de busca da face em estados regulares; é erro de **representabilidade** (underflow)
causado por uma drenagem **numérica** (o limite usa a velocidade acústica). As ablações (§ 2.3) mostram que as quatro
correções da R23 não alteram este ponto: sem `FROZEN` a corrida chega ao mesmo 66,567 s.

**Correção fundamentada (opt-in) `gas_flux_bound_speed='GAS'`**: a velocidade do limite passa a ser a maior velocidade
do **gás** dos dois estados da face, β = max(|u_g,L|, |u_g,R|). O limite continua contendo o fluxo upwind
(|F2(U_L)| ≤ |u_g,L| U2_L), logo o Euler implícito continua preservando U2 ≥ 0 para qualquer Δt; o fluxo continua
contínuo (peso ψ ∈ [0,1]); e um limite ativo nunca transporta gás mais depressa que o próprio gás. O Jacobiano exato da
R23 (`gas_flux_jacobian='EXACT'`) já deriva β quando o argumento é uma velocidade do gás. Resultado do teste desde
t = 0: ver abaixo.

**Resultado desde t = 0** (`evidence/r24/analysis/p11/`, binário r24d = final):

| Corrida (fixture P11V, EOS histórica, Euler, N51) | até | ciclos estabelecidos | T (s) | ΔP (bar) | balanço (kg) | rejeições |
|---|---|---|---|---|---|---|
| FLUX + 4 correções, limite WAVE (R23) | **66,57 s (9625)** | — | — | — | — | — |
| FLOOR + 4 correções, limite WAVE | **69,69 s (9625)** | — | — | — | — | 16 |
| FLUX + 4 correções + `GAS` | **650 s** | 5 (Poincaré 9·10⁻⁴) | 72,79 ± 0,06 | 0,268 | 6,1·10⁻¹¹ / 2,0·10⁻¹³ | 689 |
| FLOOR + 4 correções + `GAS` | 650 s | — | 72,79 ± 0,06 | igual a 10⁻⁴ bar | 5,8·10⁻¹¹ / 2,2·10⁻¹³ | 706 |
| referência BDF2 Δt 0,015625 (P0.4, WAVE) | 650 s | 5 | 72,40 ± 0,005 | 0,267 | 3,1·10⁻¹⁰ | 15 |

A falha não é exclusiva do FLUX: com a mesma combinação de correções e o limite `WAVE`, também o resíduo FLOOR para
em 69,7 s. Com `GAS` a escala do resíduo deixa de importar (FLUX e FLOOR dão o mesmo ciclo).

**Custo e efeito físico do `GAS`** (A/B na baseline isotérmica atual, `G1_BCREF_GAS` contra `D1_CONST`, mesmo estado de
414 s, janela 600–1414 s): período 78,46 ± 0,07 contra 77,19 ± 0,06 s (+1,27 s), ΔP 0,208 contra 0,204 bar, líquido
retirado 19,8 contra 19,4 %; 1105 rejeições contra 1 e o dobro do tempo; o limite altera 1,48 kg de transporte de gás
contra 2·10⁻¹¹ kg. É um fluxo numérico diferente (consistente, mas menos difusivo no gás), cujo desvio no período (1,6 %)
excede o erro temporal em Δt 0,0625; seu comportamento sob refinamento não foi verificado. **Gate P1.1: PASS** (FLUX
completo desde t = 0, ciclos estabelecidos e conservação, com correção fundamentada); a opção fica opt-in e **não** é
recomendada como padrão.

### 3.2 RESERVOIR / 3621 (P1.2) — BLOCKED (sem trabalho novo)

A rodada priorizou a 3625 e os equipamentos. Com o separador dinâmico, o refluxo pela saída continuaria recusado
(o separador fornece pressão, não composição da fase que reentra); a recomendação física é: a conexão do riser fica
acima do nível do líquido no separador, então o estado externo admissível de refluxo é gás à pressão do separador
(composição não homogênea do vaso), o que exige a transmissão saída → refluxo → saída pela junção, bloqueada pela 3621.

### 3.3 Jacobianos em quádrupla (P1.3) — NOT_VERIFIED

Não executado nesta rodada (célula 64/U3, patamar ≈ 7·10⁻⁶, MUSCL e operadores modificados continuam pendentes). As
referências da R23 (`gfj_quad.csv`) seguem válidas para o limite `EXACT`.

### 3.4 Fluxo gasoso (P1.4) — PARCIAL

Qualificado nesta rodada: o limite com velocidade do gás (`GAS`) contém o fluxo upwind (positividade), mantém
G_g → 0 linearmente em U2 no limite evanescente (o fluxo limitado é β U2 com β = |u_g|: G_g = U2 u_g + o(U2) na face
upwind) e elimina a drenagem acústica; FLUX + GAS e FLOOR + GAS dão o mesmo ciclo (72,79 s), com balanço 6·10⁻¹¹ kg.
`STRUCTURED` sozinho não altera a falha (R23) e, combinado ao limite `WAVE`, é o que expõe a cauda à drenagem (a
linha zerada do LAPACK abaixo de U2 ≈ 10⁻¹⁸ a esconde: a ablação sem STRUCTURED passa 66,57 s). Não verificado: testes
de projetores até U2 ≈ 10⁻³⁰ com o limite `GAS`, interfaces mono/bifásicas com `LIMITED_UP`, efeito do `GAS` sobre a
convergência espacial.

### 3.5 Histórico do BDF2 (P1.5) — PASS (impacto identificado)

| Corrida | passos BE | tempo em BE | reinícios por evento/ciclo | por positividade/ciclo | por rejeição/ciclo |
|---|---|---|---|---|---|
| N51 Δt 0,125 | 14,0 % | 12,5 % | 66,5 | 37,8 | 3,3 |
| N51 Δt 0,0625 | 6,5 % | 6,4 % | 66,5 | 28,7 | 1,0 |
| N51 Δt 0,03125 | 3,8 % | 3,8 % | 66,5 | 44,3 | 0 |
| N101 Δt 0,0625 | 10,6 % | 10,1 % | 139 | 26,8 | 6,8 |
| N101 MUSCL Δt 0,0625 | 10,5 % | 10,6 % | 141,5 | 27,8 | 3,5 |

O número de reinícios por evento é fixado pelo ciclo (≈ 66 em N51), não por Δt: a fração do tempo em Euler cai ∝ Δt
e a contribuição desses passos ao erro global é O(N_ev Δt²) por ciclo, compatível com a ordem 1,85 medida em N51
(R23). Sob refinamento espacial o número de travessias da cabeça cresce ∝ 1/h (58 → 125 por ciclo de N51 para N101):
a Δt fixo a contribuição escala como Δt²/h; com Δt ∝ h (CFL) ela é O(h), da ordem do erro espacial do esquema de
primeira ordem nas faces da junção e das frentes. Portanto a reinicialização não compromete a ordem temporal em
malha fixa, mas a ordem efetiva conjunta é limitada a ≈ 1 sob refinamento simultâneo. A hipótese refutada (somar o
incremento ao histórico) não foi reintroduzida. Os níveis N201 e Δt 0,015625 desta rodada estão em § 5.

## 4. P2 — Dinâmica física dos contornos

### 4.1 Instalação experimental (P2.1)

Fonte consultada diretamente: BBN 2010, seção 6 (p. 650–653) e Tabela 3 (p. 653), que descrevem a bancada de
riser de Cranfield usada por Wordsworth et al. (1998). O artigo de Wordsworth et al. (1998) e a tese de Montgomery
(2002), que descreve a mesma bancada com um riser em S de 9,9 m, não puderam ser lidos: o repositório de Cranfield
recusou o download automático (HTTP 403). A NETeF (Nemoto, 2008) é outra bancada e não foi usada para nenhum
parâmetro.

| Parâmetro | Valor | Unidade | Fonte/página | Incerteza | Status |
|---|---|---|---|---|---|
| comprimento do oleoduto | 57,4 | m | BBN p. 652, p. 654 | — | comprovado |
| inclinação do oleoduto | −2 | ° | BBN p. 652 | — | comprovado |
| riser em catenária: altura Z, alcance X | 9,886 / 6,435 | m | BBN p. 654 (texto: 9,9 m) | — | comprovado |
| diâmetro interno | 52,5018 (deck: 52,54) | mm | BBN p. 654 | sch 40, 2 in | comprovado |
| rugosidade | 4,6·10⁻⁵ | m | BBN p. 654 | — | comprovado |
| comprimento equivalente de buffer no modelo BBN | L_e = 0 | m | BBN p. 654 | — | comprovado: o modelo BBN não representa nenhum volume de alimentação |
| compressor de ar | alternativo, 350 ft³/min FAD, 18 bar máx. | — | BBN p. 651–652 | — | comprovado |
| reservatório de ar (buffer vessel) | 2,57 | m³ | BBN p. 652 | — | comprovado; função: suavizar o compressor |
| pressão do reservatório de ar | — | bar | não informada | — | **desconhecida** |
| controle da vazão de gás | válvula agulha a jusante do reservatório | — | BBN p. 652 | — | comprovado (abertura desconhecida) |
| medição de gás | duas turbinas, trecho de medição (P1, P2, T1, T2, FG1, FG2) | — | BBN p. 652, Fig. 9 | — | comprovado |
| volume entre válvula agulha e câmara de mistura | — | m³ | não informado | — | **desconhecido** |
| água | tanque de 10 m³; bomba volumétrica 35 m³/h, 6 bar; centrífuga 200 gpm, 15,2 bar; medidores magnéticos | — | BBN p. 650–651 | — | comprovado (qual bomba no caso 2: não informado) |
| separador | no topo do riser; gás sai pelo topo e é medido (FG3); líquido sai por válvula atuada na base | — | BBN p. 652 | — | comprovado |
| controle do separador | nível por sensor de pressão diferencial → controlador → válvula atuada | — | BBN p. 652 | — | comprovado (tipo e ganhos desconhecidos) |
| controle de pressão do separador | "pressões nominais de 1, 2 e 3 bar g"; oscilação de P_s "devida à atuação do sistema de controle" | — | BBN p. 652–653 | — | **não descrito** (só o controle de nível é descrito) |
| volume do separador, nível de referência | — | m³ | não informados | — | **desconhecidos** |
| restrição da saída de gás para a atmosfera | — | — | não informada | — | **desconhecida** |
| instrumentação | 9 transdutores de pressão (2 medição de ar, 2 oleoduto, 5 riser), densitômetro gama na base, 14 sondas de condutância, 8 termopares | — | BBN p. 652 | — | comprovado |
| aquisição | 1500 s a 10 Hz | — | BBN p. 652 | — | comprovado |
| caso SS1 (Tabela 3, caso 2) | P_s 2,08 ± 0,03 bar abs; T 19,7 ± 0,1 °C; j_g0 0,11 ± 0,01 m/s (padrão); j_l0 0,528 ± 0,008 m/s | — | BBN p. 653 | ± dos sinais | comprovado |
| resposta SS1 | ΔP 0,51 bar; α_p máx. 0,55; T 85,6 s (FFT) | — | BBN p. 653 | — | comprovado |
| modelo BBN no mesmo caso | T 80,4 s (−6 %); ΔP 0,22 bar; x_max 2,92 m | — | BBN p. 653 | — | comprovado |
| texto sobre os contornos | "the pressure oscillations at the pipeline interacted with the inlet flow systems, causing oscillations in the flowrate of air and water" | — | BBN p. 653 | — | comprovado |

Arquitetura física comprovada: [compressor → reservatório de 2,57 m³ → válvula agulha → medição → câmara de mistura]
→ oleoduto → riser → [separador com controle de nível; saída de gás medida]. Hipóteses do modelo concentrado da R24
(não comprovadas pela fonte): restrição de gás do separador com abertura fixa (bocal isentrópico para 1 atm), controle
proporcional de nível, pressão constante no reservatório de ar (compressor), volume entre a válvula agulha e a
entrada desprezado ou representado por `VOLUME_VALVE`. Como o modelo BBN usou L_e = 0 e o deck do PRIMS-F tem só os
57,4 m de oleoduto, não há volume de buffer contado duas vezes.

**Gate P2.1: PASS** para a arquitetura e os parâmetros que a fonte disponível dá; os parâmetros dinâmicos dos
equipamentos (volume do separador, válvulas, ganhos, pressão do reservatório) são **desconhecidos** e tudo o que
depende deles é EXPLORATORY.

### 4.2 Séries digitalizadas da Fig. 10 (P2.2) — PASS

Reauditoria da digitalização da R23 (`r24_fig10_audit.py`, `evidence/r24/p22/fig10_audit.json`); sinais originais e
digitalizados preservados, nenhum ajuste de fase ou amplitude.

| Item | Resultado |
|---|---|
| janela da Fig. 10 | 1201,3–1498,7 s: os **últimos 297 s** de um registro de 1500 s; 472 pontos, um a cada 0,63 s (resolução do raster) |
| P_b (bar abs) | média 2,999; mín. 2,601; máx. 3,134; p-p 0,533 (a Tabela 3 dá ΔP 0,51) |
| P_s (bar abs) | média 2,074; mín. 2,019; máx. 2,131; p-p 0,112 (Tabela 3: 2,08 ± 0,03, isto é, desvio de 0,03) |
| Q_g0 (L/s padrão) | média 0,246, mín. 0,201, máx. 0,348; j_g0 médio 0,1136 m/s (Tabela 3: 0,11 ± 0,01); ṁ_g = ρ_std Q = 2,97·10⁻⁴ kg/s com ρ_std = P_std/(R T_std) = 1,2040 kg/m³ (101,3 kPa, 293,15 K, base do deck) |
| unidades | pressões absolutas (P_s médio = 2,07 bar abs = Tabela 3); vazões padrão (volumétricas a P_std, T_std), não mássicas: a conversão usa as condições padrão do deck |
| mínimos de P_b | 1227,8 / 1308,0 / 1391,4 / 1475,4 s; intervalos 80,2 / 83,4 / 84,0 s; média do primeiro ao último mínimo 82,5 s |
| FFT da janela | bins de 0,0034 Hz: pico em 74,4 s (vizinhos 59,5 e 99,2 s); com zero-padding ×16, 82,1 s |
| FFT do registro completo (como no artigo) | bins k/1500 Hz: 93,8 / 88,2 / 83,3 / 79,0 s para k = 16–19; **85,6 s não é um bin** de um registro de 1500 s (seria de ≈ 1455 s com 17 ciclos, ou interpolação); resolução ≈ ±2,5 s |
| fase de Q_g0 | máximo 2,5–5,1 s **antes** de cada mínimo de P_b (a vazão de gás cresce quando a pressão de entrada cai no blowdown) |
| fase de P_s | mínimo 8,8–13,3 s **depois** de cada mínimo de P_b |

Leitura: a diferença entre 82,5 s (3 intervalos da janela final) e 85,6 s (FFT do registro inteiro) está dentro da
resolução do FFT e da dispersão ciclo a ciclo; os primeiros 1200 s não estão publicados. Q_g0 e P_s são **respostas
acopladas** da instalação, não entradas independentes: impô-las (R23) usa a resposta como contorno. O pico de Q_g0
antes do mínimo de P_b é compatível com uma alimentação sensível à pressão de entrada (válvula agulha não
estrangulada ou volume entre a válvula e a entrada); o mínimo de P_s ≈ 10 s depois do mínimo de P_b é compatível com
o esvaziamento do separador pelo controle de nível durante a formação (sem saída de líquido do riser). O ciclo pulado
da R23 (≈ 520 s) é consequência da imposição de uma série fora de fase com o ciclo simulado, não um dado.

### 4.3 Separador dinâmico (P2.3) e alimentação gasosa dinâmica (P2.4) — implementação

Opções novas (opt-in; o padrão continua bit a bit, ver § 7):

```
separator_model = 'CONSTANT' (padrão) | 'DYNAMIC'
  separator_volume_m3, separator_liquid_m3 (nível de referência), separator_level_tau_s (0 = controle ideal),
  separator_downstream_Pa (descarga do gás, padrão 101325), separator_temperature_K (padrão Tgas)
gas_feed_model = 'CONSTANT' (padrão) | 'VALVE' | 'VOLUME_VALVE'
  feed_pressure_Pa (reservatório ou pressão de equilíbrio do volume), feed_volume_m3, feed_temperature_K,
  feed_ref_inlet_Pa (padrão: pressão de entrada do estacionário do deck), valve_gamma (padrão 1,4)
```

**Separador** (vaso rígido, gás ideal isotérmico a T_s, líquido com a EOS do deck):

  M_g,s' = ṁ_g,r − ṁ_g,d,   M_l,s' = ṁ_l,r − ṁ_l,d,   V_g,s = V_s − M_l,s/ρ_l(p_s),   p_s = M_g,s R T_s / V_g,s

- ṁ_g,d: bocal isentrópico (válvula) para p_down, ṁ = C p_s ψ(p_down/p_s)/√(R T_s), estrangulado abaixo da razão
  crítica (0,528 para γ = 1,4), antissimétrico para refluxo; C = C_d A pelo equilíbrio do deck (ṁ_g médio sai a P_s).
- ṁ_l,d: controle de nível proporcional ṁ_l,d = max(0, ṁ_l,ref + (M_l,s − M_l,ref)/τ_L) (válvula fechada não bombeia);
  τ_L = 0: controle ideal (ṁ_l,d = ṁ_l,r).
- ṁ_g,r, ṁ_l,r: o fluxo da face de saída do riser, o mesmo número usado no resíduo do PRIMS-F.

**Alimentação gasosa**: `VALVE` ṁ_in = C_f Φ(p_R, p_in, T_f) de um reservatório a pressão constante (compressor; o
reservatório real de 2,57 m³ tem constante de tempo ≈ 10⁴ s no caso SS1); `VOLUME_VALVE`
M_f' = ṁ_sup − Φ(p_f, p_in), p_f = M_f R T_f/V_f, com ṁ_sup = vazão do deck. Refluxo (p_in > p_f) recusado (9721):
gás saindo do oleoduto pela entrada não está qualificado. A vazão de líquido continua imposta (bomba volumétrica).
Nunca são impostas ao mesmo tempo pressão e vazão de gás na entrada: a vazão é função da pressão do estado interior.

**Discretização e acoplamento (P2.5)**: os balanços dos equipamentos usam o esquema do passo do PRIMS-F (mesmo γ e
Δt_eff do BDF2, ou Euler implícito):

  M − Mⁿ − γ(Mⁿ − Mⁿ⁻¹) − Δt_eff (entrada − saída)ⁿ⁺¹ = 0.

A pressão do separador é a raiz (secante, até o arredondamento do balanço; falha explícita 9712) desse balanço com o
fluxo da face de saída calculado **na própria pressão**: condensação estática de uma incógnita escalar no fluxo de
contorno. Assim (i) o fluxo inserido no resíduo do riser e a entrada do separador são o mesmo número (fluxos iguais
e opostos na conexão), (ii) o Jacobiano por diferenças finitas do contorno, que chama essa rotina, contém
d p_s/dU, (iii) o número de condições características não muda (1 na saída, pressão; 2 na entrada, as vazões), (iv)
SUBCELL/ALE não é afetado (a transferência do remapeamento de saída da cabeça, `exit_out_corr`, entra no inventário
do separador). O estado aceito dos equipamentos é o da última avaliação não perturbada do resíduo que aceitou o passo.
Histórico BDF2 dos equipamentos: Mⁿ⁻¹ guardado; reiniciado junto com o do riser (eventos, rejeições). Restart: bloco
`EQUIPv01` no arquivo (só com equipamentos); um restart sem o bloco inicia os equipamentos no equilíbrio e inicializa a
recursão do balanço com o incremento do riser restaurado do arquivo (correção do binário r24c; o r24b deixava um
deslocamento contábil constante de 1,3·10⁻³ kg na continuação BDF2 de um arquivo da R23, sem efeito no estado).
Saída: `equipment.csv` (pressões, inventários, vazões, balanço do sistema acoplado por fase) e linhas no `run_status`.

### 4.4 Qualificação do acoplamento (P2.5) — PASS

| Verificação | Resultado |
|---|---|
| teste unitário `test_equipment_lumped` (1605 verificações, também no build de depuração com `-fcheck=all -ffpe-trap`) | bocal: valor estrangulado exato, continuidade na razão crítica, valor subcrítico, antissimetria, d m/d p_up (DF, 10⁻⁷); coeficientes de equilíbrio exatos (4·10⁻¹⁶); gás do separador contra a exponencial: Euler ordem 0,993, **BDF2 ordem 2,012**; controle de nível e volume de alimentação ordem 0,993; ramo de válvula fechada conserva e não esvazia; transferência do remapeamento de saída |
| fluxos iguais e opostos na conexão | por construção: o fluxo da face de saída inserido no resíduo do riser é a entrada do separador (mesma variável) |
| balanço do sistema acoplado (oleoduto + riser + separador + volume) por fase | Euler: 3·10⁻¹³–5·10⁻¹² kg (líquido), 10⁻¹⁵ kg (gás) em 26 s; 2·10⁻¹⁰ / 2·10⁻¹³ kg em 1000 s (inventário de 250 kg no separador); BDF2: 1,7·10⁻¹¹ / 3,7·10⁻¹⁵ kg (`cRS_F`) |
| Jacobiano (auditoria por DF do resíduo completo, `PRIMS_JAC_AUDIT_OUT`, 306 colunas, 436 s) | máx. relativo 8,3·10⁻⁷ com separador/alimentação contra 1,4·10⁻⁶ com contorno constante; células de contorno 3·10⁻¹⁰–9·10⁻⁹; erro da referência até 4,7·10⁻⁴. A 415 s a coluna de gás evanescente da célula de saída (U2 ≈ 3·10⁻²²) fica no piso de ruído da própria referência em **todas** as configurações (inclusive constante) |
| restart bit a bit com equipamentos | Euler (414 → 440 s, restart em ≈ 418 s) e BDF2 (800 → 830 s, restart em ≈ 815 s): monitor, equipment, conservation, fields, boundary_conditions, junction_transmission e checkpoint idênticos |
| estado estacionário acoplado | coeficientes das válvulas pelo equilíbrio do deck: no equilíbrio a vazão do deck sai do separador a P_s e entra no oleoduto a p_in,ref (verificado a 4·10⁻¹⁶); D1 (constante, binário R24) é bit a bit a corrida da R23 de 414 a 800 s |
| número de condições características | inalterado (1 na saída: pressão; 2 na entrada: vazões) |
| momento | o domínio distribuído é o mesmo: a pressão da face de saída entra no fluxo de momento; a reação do separador sobre o fluido não é contabilizada como conservação global de momento (vaso externo) |

### 4.5 DOE dos subsistemas (P2.6) — EXPLORATORY

N51, EOS de Burr, Euler, Roe, Δt_max 0,0625 s, todos a partir do mesmo estado do ciclo estabelecido (`BCREF_E_N51`,
414 s), 1000 s cada, janela 600–1414 s (9–15 ciclos; ciclos determinísticos **não** são réplicas). Parâmetros
**sintéticos** (não constam das fontes): separador de 0,4 m³ com 0,2 m³ de líquido no ponto de ajuste, controle de nível
τ = 30 s, válvula de gás estrangulada para 1 atm; alimentação: válvula agulha a partir de um reservatório a 4,0 bar.

| Caso | Separador | Alimentação | T (s) | P_b mín./máx. (bar) | p-p (bar) | P_s p-p (bar) | vazão de gás p-p | líquido retirado do riser | blowdown (s) |
|---|---|---|---|---|---|---|---|---|---|
| D1 | constante | constante | 77,19 ± 0,06 | 2,853 / 3,057 | 0,204 | 0 | 0 | 19,4 % | 9,9 |
| D2 | dinâmico | constante | **50,77 ± 0,04** | 2,935 / 3,053 | **0,117** | 0,025 | 0 | 13,3 % | 9,3 |
| D3 | constante | dinâmica | 77,44 ± 0,06 | 2,853 / 3,057 | 0,204 | 0 | 5,3 % | 19,4 % | 9,9 |
| D4 | dinâmico | dinâmica | 50,91 ± 0,06 | 2,935 / 3,052 | 0,118 | 0,025 | 3,3 % | 13,2 % | 9,4 |
| experimento | — | — | 85,6 (FFT); 80–84 | 2,601 / 3,134 | 0,51–0,53 | 0,112 | 60 % | ≈ 47 % (inferido) | ≈ 11 (P_b de 3,07 a 2,67 bar entre −13 e −2 s) |

Efeitos (diferença de médias): separador **−26,5 s** no período, **−0,087 bar** na amplitude, +0,082 bar no mínimo,
−6,2 pontos no líquido retirado; alimentação +0,19 s, +4,3 pontos na oscilação da vazão; interações ≤ 0,06 s.

**Mecanismo.** Com uma restrição de gás fixa, o separador comprime quando o gás do blowout chega: P_s sobe 0,025 bar,
com máximo 0,25 s depois do mínimo de P_b, e só relaxa com a constante de tempo M_g/ṁ_g ≈ 1700 s. A compressão no topo
do riser encurta a expansão, retira menos líquido (13 % contra 19 %), e o ciclo seguinte precisa de menos acúmulo: é o
efeito estabilizador da compressão no topo (BBN 2010, seção 8: "the compression stabilizing effect can be also achieved through the closure of a choking
valve at the top of the riser"). A válvula agulha a 4 bar é pouco sensível
à pressão de entrada: a vazão varia 3–5 %, contra 60 % no experimento, e o pico vem 0,4 s **depois** do mínimo de P_b
(no experimento, 2,5–5 s **antes**).

**Comparação com o experimento.** No experimento P_s sobe ≈ 0,05 bar no início do blowdown (máximo 8–12 s antes do
mínimo de P_b), cai **durante** o blowdown até 0,05 bar abaixo da média (mínimo 9–13 s depois) e volta em ≈ 25 s
(§ 4.2). Um separador passivo com restrição fixa e nível lento não produz essa queda: só sobe e relaxa. Os casos
forçados da R23 mostraram que a queda de P_s durante o blowdown é o que aprofunda o blowdown (+0,30 bar de amplitude).
Logo o mecanismo experimental exige uma dinâmica do separador que **retire** gás ou libere volume durante o blowdown:
controle de nível rápido (drenagem do líquido do slug aumenta V_g) ou controle ativo de pressão (não descrito na fonte).
A sensibilidade (τ de nível 0–120 s, volume 0,1–2 m³, pressão do reservatório 3,5–8 bar, volume de alimentação) está
em § 4.6.

### 4.6 Sensibilidade dos parâmetros sintéticos (P2.6, cont.) — EXPLORATORY

Um fator de cada vez em torno de D2/D3 (mesmo estado de 414 s; janela 600–1414 s; binário final). Ciclos regulares em
todos os casos (desvio do período ≤ 0,1 s).

| Caso | parâmetro | T (s) | p-p P_b (bar) | P_b mín. (bar) | P_s p-p (bar) | fase de P_s (máx./mín., s após o mín. de P_b) | líquido retirado |
|---|---|---|---|---|---|---|---|
| D1 | contornos constantes | 77,19 | 0,204 | 2,853 | 0 | — | 19,4 % |
| τ_L = 0 | controle de nível ideal, V_g = 0,2 m³ | **82,54** | **0,296** | **2,814** | 0,076 | +16 / −6 | 22,4 % |
| τ_L = 10 s | 0,4 / 0,2 m³ | 61,89 | 0,164 | 2,902 | 0,017 | −1 / −13 | 16 % |
| D2 (τ_L = 30 s) | 0,4 / 0,2 m³ | 50,77 | 0,117 | 2,935 | 0,025 | +0,25 / +36 | 13,3 % |
| τ_L = 120 s | 0,4 / 0,2 m³ | 47,23 | 0,109 | 2,943 | 0,029 | +1,2 / +33 | 12,6 % |
| V = 0,1 m³ (parcial, 600–1120 s) | 0,1 / 0,05 m³, τ_L 30 s | **sem ciclo** (oscilação sem mínimos separados) | 0,035 | 2,990 | 0,030 | — | 6 % |
| V = 2 m³ | 2 / 1 m³, τ_L 30 s | 69,81 | 0,180 | 2,878 | 0,008 | +0,25 / −15 | 17,8 % |
| τ_L = 5 s, V = 0,2 m³ | 0,2 / 0,1 m³ | não executado (parada preventiva às 13:37; fila encerrada) | | | | | |
| D3 (p_R = 4 bar) | válvula agulha | 77,44 | 0,204 | 2,853 | 0 | vazão: máx. +0,4 s, p-p 5,3 % | 19,4 % |
| p_R = 3,5 bar (parcial, 600–1072 s) | válvula pouco estrangulada | 77,85 ± 0,05 | 0,204 | 2,854 | 0 | vazão: máx. +0,5 s, p-p 13 % | 19,4 % |
| p_R = 8 bar | válvula estrangulada | 77,19 | 0,2043 | 2,853 | 0 | vazão constante (= D1) | 19,4 % |
| volume 0,05 m³ + válvula a 4 bar | `VOLUME_VALVE` | 77,50 | 0,204 | 2,853 | 0 | vazão p-p 5,4 % | 19,4 % |
| experimento | — | 85,6 | 0,51–0,53 | 2,601 | 0,112 | −8…−12 / +9…+13; vazão máx. −2,5…−5 s, p-p 60 % | ≈ 47 % |

**Leitura.** O sinal do efeito do separador depende da dinâmica do nível. Com controle lento, o slug que chega acumula no
vaso, comprime o gás e P_s sobe no blowout: o ciclo fica mais curto e mais fraco (estabilizador), tanto mais quanto mais
lento o controle e menor o volume. Com controle ideal, V_g fica constante; durante a selagem não chega gás e a válvula
continua drenando, P_s cai ≈ 0,07 bar até o blowout, e a expansão é mais funda: período e amplitude **crescem** (82,5 s,
0,30 bar), na direção do experimento — mas a fase de P_s é a oposta (mínimo antes do mínimo de P_b, máximo depois), e
nem período nem amplitude chegam aos valores medidos. A alimentação estrangulada é equivalente à vazão constante; uma
válvula pouco estrangulada aumenta a sensibilidade da vazão (13 % a 3,5 bar contra 5 % a 4 bar e 60 % medidos), sem mudar a amplitude e com o pico depois, não antes, do mínimo de P_b. Um separador pequeno (0,1 m³) com controle lento suprime o SS1 (oscilação de 0,035 bar), o extremo do efeito estabilizador da compressão no topo descrito por BBN. **Nenhum** conjunto testado reproduz
simultaneamente período, amplitude e as fases experimentais; os parâmetros não foram ajustados.

### 4.7 SS1 autônomo (P2.7) — EXPLORATORY (capacidade preditiva avaliada; não reproduz o experimento)

Configuração acoplada sem nenhuma série experimental imposta: D4 (separador dinâmico + válvula de alimentação), só o
suprimento externo (reservatório a pressão constante, bomba de líquido a vazão constante) e o controle de nível
documentado. 15 ciclos estabelecidos (critério a priori: 17 no último trecho), período regular (desvio 0,06 s):

| Grandeza | D4 autônomo | D1 (contornos constantes) | Forçado R23 (C4, P_s e Q_g experimentais) | Modelo BBN | Experimento |
|---|---|---|---|---|---|
| período (s) | 50,9 | 77,2 | 81,8 / 81,1 / 90,8 (irregular) | 80,4 | 85,6 (FFT), 80–84 (janela) |
| ΔP de P_b (bar) | 0,118 | 0,204 | 0,527 | 0,22 | 0,51 (Tabela 3), 0,53 (janela) |
| P_b mín. / máx. (bar) | 2,935 / 3,052 | 2,853 / 3,057 | 2,590 / 3,117 | — | 2,601 / 3,134 |
| P_s (bar): média, p-p | 2,081, 0,025 | 2,08, 0 | imposto | 2,013 (cte.) | 2,074, 0,112 |
| fase de P_s | máx. +0,25 s após o mín. de P_b | — | imposta | — | máx. −8…−12 s, mín. +9…+13 s |
| vazão de gás: p-p relativo, fase do máx. | 3,3 %, +0,4 s | 0 | imposta | 0 | 60 %, −2,5…−5 s |
| líquido retirado do riser no blowdown | 13 % | 19 % | 41 % | — | ≈ 47 % (inferido) |
| formação / produção (s) | 14,7 / 17,5 | 16,1 / 41,6 | — | — | — |
| penetração máx. da frente (m) | 1,17 | 2,68 | — | 2,92 | — |

Correspondência ciclo a ciclo: não se aplica (o caso autônomo não está em fase com o experimento; períodos diferentes).

**Avaliação.** Com os parâmetros sintéticos e as hipóteses mínimas sustentadas pela fonte (restrição de gás fixa,
controle de nível proporcional lento), o SS1 autônomo **se afasta** do experimento: o separador passivo estabiliza o
ciclo. O mínimo de pressão também não é reproduzido. Os dados experimentais (P_s cai durante o blowdown; a vazão de gás
sobe 60 % antes do mínimo de P_b) indicam uma instalação com (i) controle do separador que reduz P_s durante o blowdown e
(ii) alimentação gasosa muito mais sensível à pressão de entrada do que uma válvula a 4 bar — hipóteses físicas
**não verificáveis** com as fontes disponíveis (sem volume, ganhos, pressão do reservatório). A sensibilidade (§ 4.6)
delimita o efeito de cada parâmetro. Nada foi ajustado ao período nem à amplitude.

## 5. P3 — Convergência numérica (contornos constantes, EOS de Burr)

Métricas `r23_cycles.py` (mínimos de P_b > 40 s, últimos 4 ciclos após 250 s; dispersão = desvio ciclo a ciclo),
`r24_conv_table.py` (`evidence/r24/analysis/conv/`).

### 5.1 BDF2/MUSCL N51–N201 (P3.1)

| Método (Δt_max 0,0625) | N51 | N101 | N201 | α_B da cabeça (N201) | ordem aparente |
|---|---|---|---|---|---|
| Euler/Roe | 77,187 ± 0,07 | 77,581 ± 0,05 | 77,865 ± 0,03 | 0,041 | 0,47 (não assintótica) |
| Euler/MUSCL | 78,018 ± 0,02 | 78,075 ± 0,06 | 78,167 ± 0,10 | 0,040 | não monotônica (diferenças ≤ dispersão) |
| BDF2/Roe + RESTART | 77,905 ± 0,06 | 78,258 ± 0,06 | **78,488 ± 0,08** (novo) | **0,043** (sem pico) | 0,62 (não assintótica) |
| BDF2/MUSCL + RESTART | — | 78,729 ± 0,06 | **78,744 ± 0,03** (novo) | 0,044 | N101 → N201: +0,015 s, abaixo da dispersão |

O BDF2 + RESTART em N201 (650 s, 857 rejeições) não tem o pico de vazio da R22 (α_B 0,043 contra 0,041 do Euler):
método **qualificado em N201**; o BDF2/MUSCL + RESTART em N201 também (α_B 0,044) e muda só 0,015 s de N101 para N201. Fallback para Euler: § 3.5.

### 5.2 Refinamento temporal (P3.2)

| Esquema, N51 | Δt 0,125 | 0,0625 | 0,03125 | 0,015625 | ordem (3 últimos) | limite |
|---|---|---|---|---|---|---|
| Euler/Roe | 76,430 | 77,187 | 77,562 | **77,738** (novo) | 1,09 | Richardson **77,89** |
| BDF2/Roe + RESTART | 77,702 | 77,905 | 77,969 | **77,957** (novo) | 1,67 (0,125–0,03125) | 77,96–78,00 (Δt 0,03125 → 0,015625: −0,012 s, abaixo da dispersão 0,055) |

Passos aceitos e eventos por nível: § 3.5 (reinícios por evento constantes por ciclo, fração em Euler 14 → 3,8 %).
Os dois integradores convergem para o mesmo limite temporal em N51, 77,89–78,00 s (diferença 0,07 s ≈ dispersão).

### 5.3 N401 (P3.3) — NOT_VERIFIED

Não executado: com o limite de 4 corridas, a redução para 2 durante os eventos de disco e a pausa após a parada
preventiva das 09:26, o orçamento de processamento (≈ 3 h por corrida N401) não coube. A capacidade de armazenamento
existe (≈ 0,5 GB por corrida, na folga do VHDX).

### 5.4 Ordem espacial (P3.4) — ausência de regime assintótico demonstrada até N201

Com o erro temporal estimado em N51 (BDF2 Δt 0,0625 → 0,015625: +0,06 s; a verificação em N101, corrida
`H2_F_N101_dt0.03125`, parou em 137 s na parada preventiva das 09:26 e não foi retomada), as razões de diferenças em
malha dão ordens 0,47 (Roe/Euler) e 0,62 (Roe/BDF2): abaixo da ordem formal 1 do esquema de primeira ordem e não
monotônicas com MUSCL. Os eventos crescem com 1/h (travessias da cabeça 58 → 125 por ciclo de N51 para N101), as
faces da junção, das frentes e do limitador são de primeira ordem, e o α_B na saída muda com a malha (0,059 → 0,041):
a convergência espacial do período ainda não está no regime assintótico em N201. Não se calcula GCI.

### 5.5 Convergência conjunta (P3.5) — EXPLORATORY

Q(h, Δt) = Q∞ + C_h h^p + C_t Δt^q: temporal em N51 bem determinado (+0,70 s do Euler Δt 0,0625 para o limite;
+0,06 s do BDF2); espacial N51 → N201 +0,68 s (Euler), +0,58 s (BDF2), sem ordem identificável. Somando a correção
temporal ao N201 BDF2 (≈ +0,05 s) e uma correção espacial residual entre 0 (diferenças já pequenas) e a última
diferença (+0,23 s, ordem ≈ 0,5–1): **T∞ ≈ 78,5–78,8 s** (Roe) e ≈ 78,7–79,0 s (MUSCL N101 + correção temporal),
dentro do envelope da R23 (78,6–79,3 s), sem GCI. A série BDF2/MUSCL, que já não muda de N101 para N201 (78,73 → 78,74 s), mais a correção temporal do BDF2 em Δt 0,0625 (≈ +0,06 s em N51), dá a estimativa mais apertada **T∞ ≈ 78,8 ± 0,1 s** (EXPLORATORY: a ordem espacial formal não foi demonstrada). Amplitude de P_b (0,204 → 0,208 bar de N51 a N201), mínimo
(2,853 → 2,852 bar) e inventários variam menos que 2 %; a incerteza numérica não explica a diferença para o
experimento (85,6 s, 0,51 bar).

## 6. P4 — Fechamento e validação

### 6.1 Chexal e contracorrente inclinada (P4.1) — BLOCKED com impossibilidade específica demonstrada

Estado crítico (fixture 1071, célula 94 de `A14_C2_CPL_N51`, 64,494 s): ar–água, D = 52,54 mm, 16,85° da vertical,
α = 0,4296, j = 0,445 m/s, velocidade do líquido → 0 (reversão), ρ_l 997,10, ρ_g 1,883 kg/m³. Investigação nova:

**Fontes.** Chexal–Lellouche (1992) exclui contracorrente inclinada (p. 262; guarda 1071 preservada,
`CHEXAL_PUBLISHED`, `NEMOTO_PRINTED`, `NEMOTO_JF0` intactos). Novas fontes verificadas nesta rodada: Bhagwat &
Ghajar (2014, IJMF 59, PDF local) — correlação independente do padrão para escoamento **cocorrente** ascendente e
descendente, incluindo inclinações e a inversão do sinal de U_gm no descendente; não cobre contracorrente; Kinoshita,
Schlegel & Hibiki (2019, J. Nucl. Sci. Technol., PDF local) — feixes de varetas, 0 ≤ ⟨j_f⟩ ≤ 1,03 m/s, sem
contracorrente; Ghiaasiaan et al. (1995, Nucl. Sci. Eng. 119) — o estudo mais próximo: contracorrente ar–água
em canais verticais e inclinados (0–60°), mas com D = 19 mm (fator 2,8 no diâmetro); coeficientes não obtidos (só o
resumo está acessível) e não transportáveis sem fundamento; experimentos de Kobe em 40 mm, só verticais (CCFL).
Ozaki/Hibiki para contracorrente inclinada em ≈ 50 mm: não encontrado. Nenhuma fonte acessível sustenta um
fechamento de deriva para este estado.

**Recuperação conservativa** (`r24_chexal_recovery.py`, 30 dígitos; `evidence/r24/p41/`): a fração e as densidades
fixas, U3 = ρ_l j_l + ρ_g j_g(j_l), com j_g(j_l) raiz de j_g = α(C0 j + V_gj); a recuperação é uma função se e só se
U3(j_l) é estritamente monótona (é o H(j) do enunciado escrito em j_l), e a velocidade cinemática da onda de vazio
c_k = ∂j_g/∂α|_j (velocidade característica do sistema de deriva) deve ser finita. 73 valores de j_l em ±(10⁻³⁰ … 10⁻¹) m/s:

| Fechamento | avaliável | dU3/dj_l | trocas de sinal | raízes no U3 do estado | c_k (m/s) |
|---|---|---|---|---|---|
| Chexal 1992 pelo caminho da listagem EPRI-PCLV (Nemoto 2008, sem guarda) | 47/73 | −2,3·10¹⁰ … 9,1·10²⁶ | 2 | **3** | 1,6·10⁻⁶ … 1,54 |
| Bendiksen, forma de BBN 2010 Eqs. 32–36 (`closure_riser = 2`) | 73/73 | 0 … 1,2·10⁴ (monótona) | 0 | 1 | 0,48 … 0,97 |
| Montgomery 2002, p. 151 (id 4) | 73/73 | monótona | 0 | 1 | 0,48 … 0,96 |

Margem de afogamento de Wallis no estado: √j_g* + √j_l* = 0,164, muito abaixo de C = 0,7–1,0: o estado é
fisicamente admissível (não há limitação CCFL); a recusa é constitutiva. O CCFL não determina o deslizamento.

**Conclusão.** Com a mudança de ramo do Chexal na troca de sinal de j_l (C3 2 → 1, R15), a recuperação deixa de ser
função (3 raízes, derivada que troca de sinal) e a onda de vazio degenera: estender o Chexal por continuidade seria
inventar um fechamento. As formas contínuas em j (Bendiksen/Montgomery) são inversíveis e hiperbólicas no estado
crítico, mas não têm validação de filme contracorrente (comentário do próprio `module_closure_law`) e Montgomery não é
compatível com o conjunto de trabalho (`riser_front='HEAD'` exige `closure_riser = 2`). **Nenhum candidato opt-in foi
implementado**: falta sustentação experimental para 52 mm em contracorrente inclinada. Bloqueio específico: ausência de
dados de fração de vazio em contracorrente inclinada para D ≈ 50 mm (o único conjunto inclinado encontrado é de 19 mm).

### 6.2 DOE contorno × fechamento (P4.2) — BLOCKED

Sem fechamento alternativo admissível e qualificado, F3/F4 não existem; F1/F2 (Bendiksen com contorno constante e
dinâmico) são os casos D1 e D4 do § 4.4. O DOE completo não foi forçado.

### 6.3 Decomposição do blowdown (P4.3) — PASS (mecanismos quantificados nos casos simulados)

`r22_physics.py` (K = R T = 84 162,75 m²/s²), último ciclo estabelecido de cada caso; Δp_h = g ∫ ρ_m sin θ ds no riser,
inventários M_l = ∫ A (1 − α) ρ_l ds:

| Caso | amplitude (bar) | gravidade | atrito | inércia | convecção | α médio do riser no mín. | tempo selado / ΔM/ṁ_g (s) | formação / produção (s) | x_max (m) | ciclos estabelecidos |
|---|---|---|---|---|---|---|---|---|---|---|
| D1 constante | 0,204 | 0,194 | 0,001 | 0,008 | 0,0005 | 0,188 | 57,6 / 57,6 | 16,1 / 41,6 | 2,68 | 11 |
| D2 separador | 0,117 | 0,135 | 0,001 | 0,003 | 0,0003 | 0,129 | 32,2 / 32,1 | 14,7 / 17,4 | 1,17 | 17 |
| D3 alimentação | 0,204 | 0,194 | 0,001 | 0,008 | 0,0005 | 0,188 | 57,8 / 57,5 | 16,0 / 41,7 | 2,66 | 11 |
| D4 ambos | 0,117 | 0,135 | 0,001 | 0,003 | 0,0002 | 0,130 | 32,3 / 32,0 | 14,7 / 17,5 | 1,17 | 17 |
| R23 C3 (P_s experimental imposto) | 0,507 | — | — | — | — | 0,37 (C4) | — | — | — | (sem concordância ciclo a ciclo) |
| experimento | 0,51–0,53 | — | — | — | — | ≈ 0,47 (inferido de P_b mín.) | — | — | — | — |

A amplitude é gravitacional em todos os casos (95 % em D1). Com separador dinâmico P_b = P_s + Δp_riser: a soma dos
termos (0,139 bar) excede a amplitude porque P_s sobe 0,022 bar no mínimo de P_b. Cadeia causal no D2: a compressão no
separador durante o blowout retém líquido no riser (α médio 0,129 contra 0,188) → a queda hidrostática é menor →
o ciclo seguinte precisa acumular menos gás para vencer a coluna (ΔM 9,2 g contra 16,5 g) → selagem de 32 s contra
58 s, produção de 17 s contra 42 s, frente penetra 1,2 m contra 2,7 m. O tempo selado é exatamente ΔM/ṁ_g nos quatro
casos (balanço de gás do oleoduto). A pressão imposta da R23 aprofunda o blowdown pelo mecanismo oposto (P_s cai durante
o blowdown). Não houve transferência de massa entre fases (modelo sem mudança de fase), nem ciclo pulado nos casos
autônomos (15–17 ciclos regulares, desvio de período ≤ 0,06 s). O fechamento não foi descartado: a diferença
para o experimento (α ≈ 0,47 no mínimo) continua sem explicação física completa (ver § 8).

### 6.4 Casos independentes (P4.4) — reprodução condicionada PASS; validação preditiva: mesma discrepância

Mesma bancada (Wordsworth et al., 1998), BBN 2010 Tabela 4 (P_s nominal 2 bar g), casos SS1 com período moderado;
contornos constantes (os parâmetros dos equipamentos não são conhecidos e não foram transportados), EOS de Burr, Euler,
Roe, N51, Δt_max 0,0625 s, estacionário discreto de cada deck + semente padrão, 1000 s; vazão de líquido = ρ_l0 j_l
(mesma base do SS1), de gás = ρ_std j_g0; T do gás = T da tabela. Geometria idêntica ao SS1.

| Caso | P_s (bar abs), T (°C), j_g0, j_l0 (m/s) | PRIMS-F: T (s), ΔP (bar), x_max (m), ciclos estab. | modelo BBN: T, ΔP, x_max | experimento: T, ΔP, α_p |
|---|---|---|---|---|
| T4 caso 8 | 2,69, 17,8, 0,07, 0,29 | 142,2, 0,202, 2,45, 4 | 137, 0,19, 2,32 | 109, 0,68, 0,89 |
| T4 caso 11 | 2,73, 17,4, 0,10, 0,26 | 146,3, 0,291, 3,46, 5 | 143, 0,28, 3,32 | 126, 0,71, 0,71 |
| T3 caso 2 (SS1, referência) | 2,08, 19,7, 0,11, 0,528 | 77,2 (Δt 0,0625; T∞ ≈ 78,5–79), 0,204, 2,68 | 80,4, 0,22, 2,92 | 85,6, 0,51, 0,55 |

Separação: **verificação** (o PRIMS-F com a EOS de Burr reproduz o modelo de referência de BBN nos três casos: período
−4 % a +4 %, ΔP ±7 %, x_max ±8 %) contra **validação preditiva** (contra o experimento o ΔP fica em 0,3–0,4× nos três
casos e o período erra com sinal variável: −10 % no SS1, +13–30 % nos casos de 2 bar g). A discrepância de amplitude é
sistemática e comum ao modelo BBN e ao PRIMS-F, o que aponta para algo que os dois não representam (instalação e/ou
fechamento), e não para a discretização. Nemoto (2008), Malekzadeh (2012) e a dissertação descrevem outras bancadas
(geometrias e equipamentos diferentes): não foram simulados nesta rodada (orçamento de processamento) e nenhum parâmetro
de equipamento foi transportado entre bancadas.

### 6.5 Mapas de estabilidade (P4.5) — NOT_IMPLEMENTED

Não executado: um mapa mínimo em (j_l0, j_g0) com classificação SS1/SS2/SS3/estável exige ≥ 20 pontos de ≥ 600 s
(≈ 10 h de processamento com o limite de 4 corridas, reduzido a 2 durante os eventos de disco). Classificação proposta
e critérios estão no relatório da R23; nenhuma falha de solver seria classificada como estabilidade.

## 7. Regressões — PASS

Por commit: `9046dd2` com `test_equipment_lumped` (1605 verificações), testes de fumaça e a qualificação do
acoplamento (§ 4.4); `39c461a` com as corridas de qualificação do limite GAS (§ 3.1). Regressão final com
`prims_f_r24_final` (HEAD `39c461a`, árvore limpa), `final24.sh`, `evidence/r24/regression/summary.txt`:

| Verificação | Resultado |
|---|---|
| testes Fortran (`run_unit_tests.py --timeout 1500`, build de depuração com `-fcheck=all` e captura de NaN) | **39/39 PASS** (o `test_junction_seal` excedeu os 180 s padrão com a máquina carregada numa execução anterior; passa com prazo maior) |
| caminho padrão, N51 20 s | monitor, conservation, fields, boundary_conditions, junction_transmission, momentum_ledger, checkpoint, rejected_proposals e run_status (exceto tempos) **idênticos** |
| opções das rodadas 13–18 (ASM, CS, PW, DELTA, IJU2, MEMO, NEWTON, SPLIT, BDF2, PICARD, COUPLED+SPLIT, Bendiksen, DYNAMIC_BURR, SUBCELL, LIMITED) | bit a bit contra as corridas de referência |
| `R18_SS1_BASELINE` N51 130 s | PASS (9 saídas bit a bit) |
| restart nativo Euler / BDF2 | PASS (passos 509, 841 / 985, 1626; recusas de arquivo truncado e de opção; arquivo Euler lido pelo BDF2) |
| livro-razão BDF2 dos remapeamentos (P0.3 da R23) | PASS: 2 saídas, 6 reinícios, 4,2·10⁻¹² / 4,9·10⁻¹⁴ kg; restart através da saída bit a bit |
| R22 `XF_BDF2_130` | bit a bit contra `r22f` |
| DOE da R21, pontos A e C (19,9 s) | bit a bit contra `r21e` |
| opções da R23 com o binário R24 | FLUX (`P11V`, 30 s), contornos tabelados (`DOE_C4_GAS_PS`, 414–444 s) e BDF2 + RESTART (`T2_F_dt0.0625`, 60 s): linhas de monitor, fields e conservation **bit a bit** contra as corridas da R23 |
| DOE R24 com o binário de campanha | `D1` (r24b) bit a bit contra `BCREF_E_N51` (R23) de 414 a 800 s; `r24c`/`r24_final` contra `r24b`: saídas do solver e estados dos equipamentos bit a bit (só as colunas acumuladas do balanço diferem, correção contábil) |
| pytest `tests/` (`PYTHONPATH=scripts`; `scripts/run_unit_tests.py` mudou no `9046dd2`) | **123 PASS** |
| pytest diagnósticos (`test_preflight`, `test_make_deck`, `PRIMS_BIN` = `prims_f_r24_final`, `PRIMS_BASE` = deck T95) | **22 PASS**, nenhum pulado (integração real do preflight por parse) — `evidence/r24/regression/pytest.log` |

## 8. Conclusões, bloqueios e próximos passos

**O que a rodada estabelece.** (i) A diferença de amplitude e de período entre o modelo (PRIMS-F e BBN, que concordam
entre si em três casos) e o experimento **não é numérica**: o período converge para 78,8 ± 0,1 s (EXPLORATORY) e a
amplitude muda < 2 % com o refinamento. (ii) **Um separador passivo pode estabilizar ou amplificar o ciclo, conforme o controle de nível**: com restrição de gás fixa e controle lento (τ_L ≥ 10 s) o slug comprime o gás do vaso e o ciclo fica mais curto e mais fraco (até a supressão do SS1 com 0,1 m³); com controle ideal (V_g constante) o gás drenado durante a selagem baixa P_s antes do blowout e o ciclo cresce (82,5 s, 0,30 bar), na direção do experimento, mas com a fase de P_s oposta à medida e sem atingir 85,6 s / 0,51 bar. (iii) **Uma alimentação estrangulada é
equivalente à vazão constante** (8 bar reproduz as métricas de D1); uma válvula pouco estrangulada (3,5 bar) torna a
vazão sensível à pressão (13 %), mas não reproduz a oscilação de 60 % medida nem a sua fase. (iv) O experimento exige, ao
mesmo tempo, **queda de P_s durante o blowdown** (que aprofunda a expulsão de líquido, como a imposição da R23 mostrou) e
**vazão de gás crescente antes do mínimo de P_b** — comportamento de equipamentos com controle ativo e/ou volumes que
as fontes acessíveis não descrevem.

**Bloqueios específicos.** Parâmetros da instalação de Cranfield (volume do separador, controle de pressão, ganhos do
controle de nível, pressão do reservatório, volume entre a válvula agulha e a câmara de mistura) não estão em BBN 2010;
Wordsworth et al. (1998) e Montgomery (2002) não foram acessíveis (o repositório recusou o download; o usuário pode
obter o PDF da tese, handle 1826/3965). Chexal em contracorrente inclinada: sem dados de 52 mm. 3621/RESERVOIR, N401,
Jacobianos quádruplos e mapas de estabilidade não executados.

**Próximo passo físico recomendado.** Obter a descrição do separador e da linha de gás de Cranfield (Montgomery 2002,
cap. de instalação) e, se houver controle de pressão, implementar o controlador (PI na abertura da válvula de gás, com
história implícita no mesmo esquema temporal) com ganhos da fonte — nunca ajustados ao SS1. Com esses dados, repetir D4
como campanha representativa e testar a correspondência ciclo a ciclo com P_s e Q_g previstos (não impostos).

## 9. Entregáveis e evidências

- Relatório: este arquivo. Handoff: `docs/CODEX_HANDOFF_STATE.md` (entrada da rodada 24).
- Evidências: `validation/diagnostics/ss1_mesh_20261123/evidence/r24/` (`SHA256SUMS`): `runs/` (status, contratos,
  monitor/equipment comprimidos), `manifests/` (deck + manifesto de cada corrida), `analysis/` (auditoria do Jacobiano,
  eventos BDF2, P0.4, Fig. 10, Chexal, convergência, DOE, sensibilidade, decomposição, casos independentes, P1.1, ablação),
  `fig/` (DOE, equipamentos × experimento, GIFs PyVista dos ciclos D1 e D4 na geometria física), `regression/`,
  `operations/` (guarda: amostras, testes, STOP; incidentes; logs de verificação do backup), `tools/` (scripts R24),
  `logs/jobs/` (todas as filas e lançadores).
- Baseline: `baselines/R23_SS1_BASELINE.json`. Teste novo: `tests/test_equipment_lumped.f90`.
- MP4: não gerado (sem ffmpeg; não bloqueia). Resultados brutos: `RES/r24` (≈ 3 GB, na folga do VHDX).
