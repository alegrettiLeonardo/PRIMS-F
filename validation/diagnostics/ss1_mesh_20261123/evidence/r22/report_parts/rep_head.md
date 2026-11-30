# PRIMS-F — Rodada 22 | EOS isotérmica de Burr, robustez BDF2/MUSCL, DOE 2³ e validação do SS1

Data: 26/11/2026. Worktree `~/Documentos/PRIMS-F-ss1-mesh-20261123`, branch
`implementation/ss1-mesh-muscl-countercurrent-20261123`. Commits locais desta rodada: `a2a3150` (opções de
robustez, teste, linhas de base, ferramentas), `6bc0cc8` (correção do remapeamento de saída com BDF2) e o
commit de relatório/evidências que segue `6bc0cc8`. Sem push, sem merge; `main` (`f3717dd`) e PR #5 intocados.
Continua a rodada 21 (`e741697`, `72f95ce`, `12686e8`, `5316047`).

Convenções: **implementação** (código existe e compila), **verificação** (o código faz o que a equação diz,
contra referência independente), **qualificação numérica** (o resultado é estável sob refinamento e critérios
fixados a priori), **validação** (comparação com experimento ou modelo publicado). Estados:
PASS / FAIL / BLOCKED / EXPLORATORY / NOT_IMPLEMENTED / NOT_VERIFIED.

## 1. Resumo

1. **A EOS isotérmica de Burr está qualificada e é a referência para o SS1/BBN.** O solver já representava as
   duas EOS por um único coeficiente dp/dρ; a recuperação de pressão coincide com uma inversão independente em
   40 dígitos (≤ 10⁻¹⁵). O estado estacionário isotérmico reproduz o estacionário publicado no BBN (p_base
   3,015 contra 3,02 bar; α na base 0,0367 contra 0,0381; j_g no topo 0,0536 contra 0,0541 m/s) dentro das
   diferenças de vazão do deck (≈ 1 %). A EOS da dissertação e todos os padrões ficaram intactos.
2. **Linha de base isotérmica do SS1** (`BURR_ISOTHERMAL_SS1_BASELINE`, N51, Euler/Roe, Δt máx. 0,0625 s):
   T = 77,19 s, 7 ciclos estabelecidos, o mesmo ciclo-limite da corrida exploratória da rodada 21 (que partiu
   de outro estado inicial).
3. **DOE 2³ concluído, 8 de 8 casos com ciclo-limite qualificado.** Efeitos no período: EOS +5,57 s, BDF2
   +1,26 s, MUSCL +0,75 s; todas as interações ≤ 0,07 s, abaixo da dispersão ciclo a ciclo (0,16 s). Os quatro
   casos A–D foram reproduzidos **bit a bit** com o binário desta rodada.
4. **Os quatro bloqueios da rodada 21 têm causa demonstrada e correção opt-in:**
   - 3133 não era refluxo: era o fluxo de saída do passo em que a frente de gás deixa o riser
     (`riser_head_exit='REMAP'`);
   - 9623 e o "piso" do fluxo gasoso de Roe têm a mesma causa: arredondamento da componente gasosa dos
     autovetores acústicos do LAPACK quando o gás é evanescente (`eigen_gas_row='STRUCTURED'`, verificado
     contra referência de 60 dígitos);
   - 6200 com Δt pequeno: referência da frente abaixo do conteúdo de gás da célula
     (`riser_head_dissolve='NO_JUMP'`);
   - 6204: ponto de partida da secante na lacuna de Froude do fechamento de Bendiksen
     (`front_split_start='ROBUST'`).
   Com o conjunto robusto, N101 com BDF2 e com BDF2 + MUSCL e BDF2 com Δt 0,125 s completam as janelas que
   antes paravam; em N51 o ciclo não muda (ΔT ≤ 0,002 s).
5. **Física do ciclo.** O intervalo selado vale V_g Δp/(K ṁ_g0) (identidade de massa + gás quase uniforme), o
   que explica os +5,5 s da EOS: 40 % mais massa por pascal, 22 % menos pascal a ganhar. A excursão de pressão
   é 95 % hidrostática e mede o líquido retirado no blowdown: os dois modelos (PRIMS-F e BBN) esvaziam
   20–25 % do riser, o experimento ≈ 50 %. A origem dessa diferença (fechamento × condições de contorno do
   experimento) **não foi determinada**.
6. **Limites que permanecem:** BDF2 com Δt 0,015625 s para em 25,3 s (selo intermitente, 9621); BDF2 com Δt
   0,125 s não estabelece ciclo; o resíduo gasoso em escala de fluxo (`FLUX`) ainda falha em 60 s (derivada do
   limitador ausente no Jacobiano, não arredondamento); refluxo real é bloqueado pela junção (3621); ordem
   espacial não identificada (dois níveis); P3.4 e P3.5 não foram executados.
7. **Estimativa numérica do período (exploratória, não certificada):** @TINF_SUMMARY@

## 1.1 Matriz de aprovação por gate

| Gate | Estado | Evidência |
|---|---|---|
| P0.1 linha de base R21 congelada, DOE reproduzido | **PASS** | `R21_SS1_BASELINE.{overrides,json}`; A–D idênticos bit a bit às corridas da R21 (12–14 arquivos cada) |
| P0.2 EOS isotérmica | **PASS** (verificação); líquido incompressível **NOT_IMPLEMENTED** | um coeficiente no código; inversão independente em 40 dígitos; restart BDF2 isotérmico bit a bit |
| P0.3 vazões e condições físicas | **PASS** (auditoria); diferenças deck × BBN documentadas | tabela fonte × deck × efetivo; corrida com parâmetros do BBN |
| P0.4 estados estacionários | **PASS** | estacionários discretos das duas EOS; comparação com o BBN |
| P0.5 linha de base isotérmica do SS1 | **PASS** | `D8_E_N51`: 77,19 s, 7 ciclos estabelecidos, balanço ≤ 1,5·10⁻¹⁰ kg |
| P1.1 contorno de saída | **PASS** para o 3133 do SS1; reservatório **EXPLORATORY/BLOCKED** | `REMAP` com RH a 10⁻¹³; `RESERVOIR` aceita entrada em refluxo; ciclo completo bloqueado pela junção (3621) |
| P1.2 falha 6204 | **PASS** | fixtures N101 passam; raiz e tolerância inalteradas |
| P1.3 falha 6200 | **PASS** com Euler; **FAIL parcial** com BDF2 (novo limite 9621 em 25,3 s) | `X6200_NJ`, `X6200A_ROB2`; `X6200B_ROB` |
| P1.4 falha 9623 | **PASS** | fixture passa; BDF2 Δt 0,125 s completa 800 s (sem ciclo estabelecido) |
| P1.5 fluxo gasoso estável | **PASS** (arredondamento ∝ U2, referência de 60 dígitos); **FAIL** para o resíduo `FLUX` (outra causa) | teste unitário, `r22_eigen_reference.py`; `X_FLUX*` |
| P1.6 Jacobianos | coluna U3: sem defeito demonstrado, causa do patamar **NOT_VERIFIED**; quádrupla MUSCL **NOT_VERIFIED** | experimento do passo interno; estimativas de erro da referência |
| P2.1 DOE 2³ | **PASS** | 8/8 qualificados; efeitos e interações |
| P2.2 limitadores | **PASS** | minmod / van Leer / MC nas duas EOS |
| P2.3 refinamento temporal | **PASS** para Euler (3 níveis, ordem 1,00); BDF2 **FAIL parcial** (2 níveis qualificados) | `T_*`, `R_*` |
| P2.4 refinamento espacial | **EXPLORATORY** (2 níveis; ordem não identificada) | `S_E_N101`, `S_H_N101` |
| P2.5 convergência conjunta | **EXPLORATORY** | envelope, sem GCI |
| P3.1 decomposição em etapas | **PASS** | tabela de etapas; mecanismo do intervalo selado |
| P3.2 amplitude de pressão | mecanismo **PASS**; origem da discrepância **NOT_VERIFIED** | balanço de momento do riser |
| P3.3 blowdown | **EXPLORATORY** | localização de α e Fr máximos; hipóteses classificadas |
| P3.4 Chexal contracorrente | **NOT_IMPLEMENTED** | sem evidência nova |
| P3.5 casos independentes e mapas | **NOT_IMPLEMENTED** | — |
| Regressões | **PASS** | @REGR_SUMMARY@ |

## 1.2 Proveniência

| Binário | SHA-256 (16) | Fonte | Uso |
|---|---|---|---|
| `prims_f_r21e` | `4aa499368152d8b9` | `72f95ce` | DOE A–D da rodada 21 (referência da reprodução) |
| `prims_f_r22d` | `4a78dd247847d46e` | `5316047` + patches 22a–22d (árvore suja) | DOE A–H desta rodada (só opções R21: caminho idêntico bit a bit ao r21e), `SS_ISO_N51` |
| `prims_f_r22e` | `36a15eb47e05a0b0` | `a2a3150` | `R_A_N51`, `R_E_N51`, fixtures 6200/6204/FLUX, primeira regressão completa |
| `prims_f_r22f` | `e7022b44e14e7108` | `6bc0cc8` | **final**: todas as corridas com BDF2 + `REMAP`, refinamentos, limitadores, N101, parâmetros do BBN, regressão final |
| `prims_f_dbg22*`, `prims_f_fcj*` | — | cópias das fontes com impressões / passo interno alterado | só diagnóstico (P1.2, P1.4, P1.6); nunca em campanha |

`r22e` e `r22f` diferem apenas no tratamento do remapeamento de saída (história do BDF2 e livro-razão); com
Euler os resultados são idênticos (verificado linha a linha em 120 s). Toda corrida passou por
`run_preflight.sh` (manifesto em `evidence/r22/manifests/`). **Incidente de infraestrutura:** o disco C: do
Windows encheu duas vezes durante a rodada (o VHDX do WSL e o arquivo de paginação ficam nele); as corridas
interrompidas foram descartadas e refeitas do início, nenhuma evidência parcial foi usada.
