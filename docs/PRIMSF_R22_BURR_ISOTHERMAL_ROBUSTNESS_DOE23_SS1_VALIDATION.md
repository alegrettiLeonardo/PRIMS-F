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
7. **Estimativa numérica do período (exploratória, não certificada):** EOS de Burr: T∞ ≈ 78,8 s (envelope 78,6–79,0 s), isto é, 2 % abaixo do modelo BBN (80,4 s) e 8 % abaixo do
   experimento (85,6 s); EOS da dissertação: 73,2 ± 0,2 s (rodada 21, mantida). Os 80,2 s obtidos com BDF2 em
   N101 não são convergidos no tempo.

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
| Regressões | **PASS** | 36/36 testes unitários; caminho padrão e 15 opções das rodadas 13–18 bit a bit; baseline R18; restart Euler e BDF2 (dissertação e Burr) |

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

## 2. P0 — Equação de estado e linha de base física

### 2.1 Linhas de base congeladas (P0.1)

| Configuração | Arquivo (`validation/diagnostics/ss1_mesh_20261123/baselines/`) | Conteúdo |
|---|---|---|
| `R18/R19/R20_SS1_BASELINE` | `*.overrides`, `*.json` das rodadas 18–20 | preservadas sem alteração |
| `R21_SS1_BASELINE` | `R21_SS1_BASELINE.overrides`, `R21_SS1_BASELINE.json` | conjunto de opções do DOE da rodada 21 (idêntico ao R20), perfil físico THESIS_BAROTROPIC |
| `BURR_ISOTHERMAL_SS1_BASELINE` | `BURR_ISOTHERMAL_SS1_BASELINE.overrides`, `.json` | R21 + `gas_eos='ISOTHERMAL'`; estado inicial próprio (`fixtures/U_ISO_N51_dp250.txt`) |
| `R22_SS1_ROBUST`, `BURR_ISOTHERMAL_SS1_ROBUST` | `*.overrides` | as duas anteriores com as quatro correções de robustez desta rodada (§3), todas opt-in |

Lançador único: `baselines/run_baseline.sh NOME ID WALL [overrides]` (passa por `run_preflight.sh`: manifesto
JSON com SHA do código, hash do binário, deck efetivo lido pelo próprio solver e diretório exclusivo). Os JSON
registram, para cada linha de base: SHA e hash do executável, compilador e bibliotecas, EOS e propriedades,
vazões resolvidas (`inlet_contract.txt`), estado inicial e seu hash, contornos, opções TRACE / NO_LIQUID /
FIXED_POINT, SUBCELL/ALE, Roe/MUSCL, Euler/BDF2, DELTA/PRESSURE, LAGGED (COUPLED/SPLIT só em regressão), fluxo
`LIMITED`, restart e recuo do BDF2, e as corridas de referência com hash de `monitor.csv` e `checkpoint.dat`.

### 2.2 As duas equações de estado do gás (P0.2)

O solver representa o gás por **um único coeficiente** K = dp/dρ_g (ρ_g = p/K), resolvido em `main.f90`
(`gas_eos_coefficient`) e levado adimensional em `cfg%nCg`. Todo o restante do código — recuperação de pressão,
densidades, derivadas termodinâmicas, `DFduj`, autovalores, matriz de Roe, fechamentos, atrito, contornos,
junção T1/H4/H7, Rankine–Hugoniot das frentes, SUBCELL/ALE e restart — lê apenas `cfg%nCg`. Não há constante
343 nem R·T fora desse ponto (verificado por busca no código-fonte); a troca de EOS é, portanto, a troca de um
escalar, e a arquitetura existente foi reutilizada sem alteração.

| Perfil | Lei | K = dp/dρ (m²/s²) | c = √K (m/s) | ρ_g a 2,08 bar (kg/m³) |
|---|---|---:|---:|---:|
| THESIS_BAROTROPIC (`gas_eos='BAROTROPIC'`, `Cg_fixed=343`) | ρ_g = p/C_g², C_g = 343 m/s | 117 649 | 343,00 | 1,768 |
| BURR_ISOTHERMAL (`gas_eos='ISOTHERMAL'`, R = 287, T = `Tgas` = 293,25 K) | ρ_g = p/(R T) | 84 162,75 | 290,11 | 2,471 |
| isentrópico (não implementado) | p ∝ ρ^γ, c_s² = γ R T | 117 828 (em T = 293,25 K) | 343,26 | — |

- ρ_g(dissertação)/ρ_g(Burr) = R T/C_g² = **0,7154** com T = 293,25 K do deck (0,7148 com T = 293 K).
- O coeficiente da dissertação (343² = 117 649) é numericamente a velocidade do som **isentrópica** do ar
  (γ R T = 117 828 a 293,25 K) usada como se a lei do gás fosse linear, ρ = p/c_s². Isso não é um gás ideal
  isentrópico (que teria p ∝ ρ^γ, com dp/dρ variável) nem o gás isotérmico de Burr: é uma terceira lei,
  barotrópica linear, 28,5 % menos densa que o gás ideal à mesma pressão. A EOS isentrópica **não** foi
  implementada: nenhuma evidência desta rodada a exige, e trocar a EOS termodinâmica por p = γ R T ρ seria
  repetir o erro de identificação acima.
- Compressibilidade do líquido mantida (C_l = 1498 m/s) nos dois perfis, para isolar o efeito do gás.
  **Líquido incompressível de Burr: NOT_IMPLEMENTED.** A formulação conservativa do PRIMS-F recupera a pressão
  de U1 e U2 pelas duas EOS; o limite C_l → ∞ é singular nessa recuperação e não equivale a adotar um C_l
  arbitrariamente alto. Estimativa da ordem de grandeza (não é simulação): no ciclo SS1 a variação do volume
  de líquido do oleoduto por compressibilidade, V_l Δp/(ρ_l C_l²) ≈ 6·10⁻⁷ m³, é 10⁻⁴ da variação equivalente
  do gás, V_g Δp/p ≈ 6·10⁻³ m³.

**Verificação independente** (`r22_eos_audit.py`, sem usar código do solver): para cada célula do último campo
gravado, a pressão que resolve U1/ρ_l(p) + U2/ρ_g(p) = 1 é recalculada em 40 dígitos (mpmath) a partir do
estado conservativo de `checkpoint.dat` e comparada com p, ρ_l, ρ_g e α escritos pelo solver.

| Estado | K (m²/s²) | p | ρ_g | ρ_l | α | ρ_g vs p/K |
|---|---:|---:|---:|---:|---:|---:|
| estacionário, dissertação (`SS_BEN_N51`) | 117649,00 | 5,9e-16 | 7,2e-16 | 1,6e-16 | 2,8e-16 | 2,2e-16 |
| estacionário, Burr (`SS_ISO_N51`) | 84162,75 | 1,0e-15 | 8,8e-16 | 1,4e-16 | 2,7e-16 | 3,9e-16 |
| transiente em 800 s, Burr (`D8_E_N51`) | 84162,75 | 2,3e-13 | 2,3e-13 | 1,5e-16 | 3,5e-16 | 2,8e-16 |
| estacionário, parâmetros do BBN (`SS_BBNP_N51`) | 84047,95 | 1,7e-15 | 1,7e-15 | 1,6e-16 | 2,7e-16 | 1,8e-16 |

### 2.3 Fontes × deck × valor efetivo (P0.3)

Fontes lidas diretamente nesta rodada: Baliño, Burr & Nemoto (2010) [BBN], Tabela 3 (p. 653), §7 (p. 654–656),
Figs. 10, 19 e 20; dissertação [D], Tabelas 6.1 e 6.2 (p. 106–107). Deck: `fixtures/BEN_N51_dt0.125.nml`.
Valor efetivo: `inlet_contract.txt`/`run_metadata.txt` das corridas.

| Grandeza | BBN 2010, caso 2 | Dissertação | Deck SS1 | Valor efetivo no solver | Status |
|---|---|---|---|---|---|
| Pressão do separador | 2,08 ± 0,03 bar **abs** | 2,08 bar | `Ps=208000` Pa | 208 000 Pa abs, constante | IGUAL |
| Temperatura | 19,7 ± 0,1 °C (292,85 K) | 20,1 °C (é a do caso 3 da Tab. 3 do BBN) | `Tgas=293.25` K | só entra na EOS isotérmica: R T = 84 162,75 (com 292,85 K: 84 047,95, −0,14 %) | DIFERE (−0,14 % em ρ_g) |
| Vazão de gás | j_g0 = 0,11 ± 0,01 m/s (padrão); **ṁ_g0 = 2,9·10⁻⁴ kg/s** (§7) | j_g = 0,11 m/s | `jg=0.11`, `gas_flow_basis='STANDARD'`, `P_standard=101300`, `T_standard=293.15`, `mug=0.1324434` kg/(m² s) | `gas_resolved=MASS`: ṁ_g = **2,8714·10⁻⁴ kg/s**, igual nas duas EOS | DIFERE (−1,0 %: 2,90·10⁻⁴ deduzido de j_gu = 0,0541 e j_gb = 0,0373 do BBN) |
| Vazão de líquido | j_l0 = 0,528 ± 0,008 m/s; **Q_l0 = 1,14·10⁻³ m³/s** (§7) | j_l = 0,53 m/s | `jl=0.53`, `mul=528.4365` kg/(m² s) | `liquid_resolved=MASS`: ṁ_l = 1,1457 kg/s (Q = 1,1491·10⁻³ m³/s) | DIFERE (+0,8 % em volume) |
| Diâmetro | 5,25018·10⁻² m | 0,05254 m | `D=0.05254` | A = 2,16804·10⁻³ m² (BBN: 2,16490·10⁻³) | DIFERE (+0,15 % em área) |
| Rugosidade | 4,6·10⁻⁵ m | 4,6·10⁻⁵ m | `eps=4.6e-5` | idem | IGUAL |
| Oleoduto | L = 57,4 m, β = 2° descendente, L_e = 0 (sem volume de buffer) | 57,4 m, −2° | `Lp=57.4`, `beta_deg=2.0` | idem, sem buffer | IGUAL |
| Riser (catenária) | Z = 9,886 m, X = 6,435 m, s_t = 12,5463 m | idem | `Z=9.886`, `X=6.435` | L_r = 12,546254 m | IGUAL |
| Densidade do líquido | 1000 kg/m³, incompressível | 997,05 kg/m³ a 101 325 Pa, C_l = 1498 m/s | `rho_l0=997.05`, `Cl=1498` | compressível | DIFERE (−0,3 %; extensão compressível) |
| Viscosidades | μ_l = 1,0·10⁻³, μ_g = 1,8·10⁻⁵ Pa s | 0,89·10⁻³, 1,85·10⁻⁵ | idem dissertação | idem | DIFERE (−11 % e +2,8 %) |
| Gás | ideal isotérmico, R_g = 287 (Eq. 19) | C_g = 343 m/s (Tab. 6.1) | `gas_eos='BAROTROPIC'`, `Cg_fixed=343` | K = 117 649 (dissertação) ou 84 162,75 (Burr) | **fator do DOE** |
| Gravidade | não impresso | 9,81 m/s² | `G=9.81` | idem | NOT_VERIFIED no BBN |
| Atrito | Fanning homogêneo, Chen (1979), μ_m linear (Eqs. 20–24) | — | — | Fanning homogêneo, μ_m linear, laminar 16/Re, transição 2000–2300 | IGUAL na forma |
| Fechamento do riser | Bendiksen (Eqs. 32–36) | — | `closure_riser=2` | Bendiksen | IGUAL |
| Oleoduto: modelo | concentrado, α_p constante (Eq. 7), sem inércia, pressão do gás uniforme | distribuído | — | distribuído estratificado, com inércia | **diferença de modelo** |
| Riser: momento | sem inércia (NPW, Eq. 17) | com inércia | — | com inércia | **diferença de modelo** |
| Junção | continuidade de p, j_g e j_l (Eqs. 39–41) | — | `junction_transmission='T1'` | G_l, G_g e F3 contínuos; p pode saltar | **diferença de modelo** (preservada) |
| Entrada | Q_l0 e ṁ_g0 constantes | idem | fluxos de massa prescritos | idem | IGUAL ao modelo; o **experimento** oscila (Fig. 10a) |
| Amplitude ΔP | pressão na **base do riser**, máx. − mín. (sensor P4, Fig. 9) | — | — | `p_riser_base_Pa` (e `p_in_Pa`) de `monitor.csv` | definição alinhada nesta rodada |

Os casos A–E de Nemoto (2008) têm vazões de gás cerca de 3× as do BBN 2010 (rodada 15) e **não** são usados.

**Equivalência entre EOS.** As duas EOS usam o mesmo deck e a mesma vazão mássica de gás (`gas_resolved=MASS`,
`initial_gas_mass_flux_kg_m2_s = 1,3244340430539120E-01` nos dois `inlet_contract.txt`); j_g local não é fixado
e muda com a densidade (j_g na base: 0,0513 → 0,0365 m/s). Para medir quanto dos desvios em relação ao BBN vem
das entradas, a corrida exploratória `P_BBNP_N51` usa os valores impressos no BBN (D, ρ_l, μ, T, Q_l0, ṁ_g0),
com estado estacionário próprio (§5.4).

### 2.4 Estados estacionários (P0.4)

Estado estacionário **discreto** de cada EOS: corrida de Euler implícito com Δt = 10⁴ s até 10⁵ s
(`SS_BEN_N51`, rodada 13; `SS_ISO_N51`, esta rodada); os campos não mudam entre os dois últimos instantes
gravados. A semente é a mesma nos dois casos: +250 Pa no oleoduto, perfil tanh de largura 2 m centrado na
junção, aplicada a ρ_l e ρ_g com a EOS de cada caso (`make_perturbed_ic.py`, c_g = 343 ou 290,108 m/s).

| Grandeza | BBN 2010 (§7) | Dissertação (barotrópica) | Burr isotérmica | Burr + parâmetros do BBN |
|---|---:|---:|---:|---:|
| Pressão na base do riser (bar) | 3,0200 | 3,0005 | 3,0153 | 3,0176 |
| α médio do oleoduto | 0,5580 | 0,5598 | 0,5591 | 0,5586 |
| α na base do riser | 0,0381 | 0,0507 | 0,0367 | 0,0371 |
| α no topo do riser | 0,0526 | 0,0707 | 0,0519 | 0,0526 |
| j_g na base (m/s) | 0,0373 | 0,0513 | 0,0365 | 0,0368 |
| j_g no topo (m/s) | 0,0541 | 0,0749 | 0,0536 | 0,0541 |
| j_l na base (m/s) | 0,5260 | 0,5296 | 0,5296 | 0,5261 |
| Massa de gás no oleoduto (kg) | — | 0,1756 | 0,2464 | 0,2463 |
| Volume de gás no oleoduto (m³) | — | 0,06967 | 0,06958 | 0,06941 |

O estado estacionário isotérmico reproduz o estado estacionário publicado no BBN dentro das diferenças de
entrada (ṁ_g −1,0 %, Q_l +0,8 %): é a evidência mais direta de que `BURR_ISOTHERMAL` é a referência correta
para comparar com o BBN. Igualdade exata não é esperada (líquido compressível, inércia, junção conservativa).

## 3. P1 — Robustez numérica

Cada falha da rodada 21 foi **reproduzida a partir do seu restart com as opções originais** antes de qualquer
alteração, a causa foi localizada com um binário de depuração construído numa cópia das fontes (nunca usado em
campanha) e a correção é uma opção nova, desligada por padrão. Nenhuma correção usa piso, recorte, remoção de
massa ou relaxamento de tolerância; as recusas originais continuam valendo quando a opção está desligada.

| Falha (R21) | Fixture | Causa demonstrada | Opção (padrão → nova) | Resultado na fixture |
|---|---|---|---|---|
| 3133, N101 BDF2, 113,84 s | `r21/DOE_B_N101/restart.dat` (`X3133_REPRO`) | passo de saída da frente do riser: traço líquido na saída durante o passo inteiro | `riser_head_exit` NONE → `REMAP` | passa (`S_B_N101`: N101/BDF2 completa 260 s com 3 saídas) |
| 6204, N101 BDF2+MUSCL, 115,23 s | `XD_N101_FIX/restart_step916.dat` (`X6204_DBG2`) | chute inicial da secante da decomposição na lacuna de Froude de Bendiksen | `front_split_start` CELL → `ROBUST` | passa (125 s; 396 partidas alternativas) |
| 6200, Δt 0,015625 s, 24,47 s (Euler) e 24,38 s (BDF2) | `r21/TR_A_N51_dt0.015625_T40`, `TR_B_N51_dt0.015625` | referência da frente (traço da junção) cai abaixo do conteúdo de gás da célula: não é cruzamento | `riser_head_dissolve` NO_LIQUID → `NO_JUMP` | Euler: passa (`X6200_NJ` 40 s; `X6200A_ROB2` 130 s, um ciclo completo); BDF2: passa o ponto da falha e para em 25,33 s com 9621 (§3.3) |
| 9623, BDF2 Δt 0,125 s, 28,398 s | `r21/TR_B_N51_dt0.125/restart.dat` (`X9623_REPRO`, `X9623_DBG`) | componente gasosa do autovetor acústico é arredondamento em U2 = 1,5·10⁻³⁹ | `eigen_gas_row` LAPACK → `STRUCTURED` | passa (60 s, `X9623_SGR2`) |

### 3.1 Saída da frente do riser e refluxo (P1.1)

**O 3133 da N101 não é refluxo.** Os campos antes da parada mostram a frente de gás chegando ao topo, no
primeiro blowdown, com um pico estreito de vazio logo atrás dela (α_B = 0,53–0,55 em N101 com BDF2; 0,62 com
BDF2 + MUSCL; com Euler, α_B ≈ 0,05 em N51 e em N101), produzido pelo BDF2, que não é monótono (§4.4). Com
`riser_head_outlet='TRACE'` a face de saída vê o traço líquido enquanto a frente está na última célula — durante
o **passo inteiro**, mesmo quando a frente cruza a face no meio dele. No passo 1860 a parte líquida tinha 19,6 mm
e a frente andou 105 mm: a face só deveria ver líquido em 19 % do passo. O líquido retirado em excesso levou a
célula de saída de α ≈ 0,5 para 0,85, além do ponto singular do fechamento de Bendiksen (α C₀ = 1), com
u_l = −2,0 m/s; a análise espectral do contorno recusou o estado (133 = espectro inválido).

Nas faces internas o mesmo excesso é desfeito pelo remapeamento conservativo do cruzamento. Na saída não havia
célula seguinte. A integral exata do fluxo de saída no passo é

  τ F_L + (Δt − τ) F_B = Δt F_L − (Δt − τ)(F_L − F_B) = Δt F_L − (Δt − τ) s (U_L − U_B),

pela condição de Rankine–Hugoniot da frente (F_L − F_B = s (U_L − U_B)), e (Δt − τ) s = |φ| Δx é o avanço além
da face. Como a média da célula é U = U_B + φ (U_L − U_B), a correção é exatamente **U := U_B**: o mesmo
remapeamento de `riser_move`, com a célula além da face fora do domínio. `riser_head_exit='REMAP'` faz isso,
registra a quantidade em `riser_head_exit.csv` (com os resíduos de Rankine–Hugoniot do par usado) e ela aparece
na coluna de bookkeeping do balanço global como correção da integral do fluxo de saída. Não é remoção nem
criação de massa: é líquido que não saiu.

| Corrida | passo | t (s) | φ | α_B | avanço além da face (mm) | líquido devolvido (g) | RH líquido (kg/m²s) | RH momento (Pa) | α da célula antes → depois |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---|
| `X6204_ROB` | 2023 | 116,098 | -0,0792 | 0,6232 | 9,84 | 13,253 | 3,5e-13 | -2,0e-07 | 0,6726 → 0,6232 |
| `X6204B_ROB` | 1863 | 113,753 | -0,1109 | 0,5176 | 13,78 | 15,413 | 0,0e+00 | 2,1e-07 | 0,5750 → 0,5176 |
| `X6204B_ROB` | 3069 | 188,321 | -0,3883 | 0,6153 | 48,24 | 64,158 | 1,2e-13 | 3,7e-07 | 0,8542 → 0,6153 |
| `S_B_N101` | 697 | 41,608 | -0,3986 | 0,0875 | 49,51 | 9,364 | -1,2e-13 | 3,1e-07 | 0,1224 → 0,0875 |
| `S_B_N101` | 1862 | 113,726 | -0,0688 | 0,5295 | 8,54 | 9,780 | 0,0e+00 | -4,0e-07 | 0,5659 → 0,5295 |
| `S_B_N101` | (3 saídas) | | φ mín. -0,633 | | | | | máx. 4,0e-07 | |
| `S_D_N101` | 788 | 42,471 | -0,0290 | 0,1471 | 3,60 | 1,145 | 0,0e+00 | 2,5e-07 | 0,1514 → 0,1471 |
| `S_D_N101` | 2000 | 116,169 | -0,0009 | 0,6450 | 0,11 | 0,152 | -1,2e-13 | -1,1e-07 | 0,6456 → 0,6450 |
| `S_D_N101` | (3 saídas) | | φ mín. -0,109 | | | | | máx. 2,5e-07 | |
| `R_A_N51` | 1759 | 108,826 | -0,2216 | 0,0799 | 54,52 | 9,421 | -1,2e-13 | -1,8e-07 | 0,0977 → 0,0799 |
| `R_A_N51` | 2906 | 180,514 | -0,2294 | 0,0801 | 56,44 | 9,770 | -1,2e-13 | 2,4e-09 | 0,0984 → 0,0801 |
| `R_A_N51` | (10 saídas) | | φ mín. -0,229 | | | | | máx. 2,9e-07 | |
| `R_E_N51` | 718 | 43,764 | -0,2251 | 0,0436 | 55,37 | 5,216 | 1,2e-13 | 7,1e-08 | 0,0534 → 0,0436 |
| `R_E_N51` | 1947 | 120,576 | -0,2406 | 0,0597 | 59,20 | 7,640 | 0,0e+00 | -2,0e-07 | 0,0741 → 0,0597 |
| `R_E_N51` | (10 saídas) | | φ mín. -0,241 | | | | | máx. 4,7e-07 | |
| `S_E_N101` | 2161 | 131,804 | -0,4425 | 0,0544 | 54,97 | 6,467 | 0,0e+00 | -1,2e-07 | 0,0785 → 0,0544 |
| `S_E_N101` | 3457 | 209,354 | -0,3992 | 0,0529 | 49,59 | 5,676 | 0,0e+00 | -2,6e-07 | 0,0741 → 0,0529 |
| `S_E_N101` | (7 saídas) | | φ mín. -0,661 | | | | | máx. 2,6e-07 | |
| `S_H_N101` | 2031 | 115,909 | -0,2220 | 0,3744 | 27,58 | 22,321 | -5,9e-14 | -2,4e-07 | 0,4575 → 0,3744 |
| `S_H_N101` | 3381 | 195,774 | -0,3770 | 0,4428 | 46,83 | 44,836 | -1,8e-13 | 2,9e-09 | 0,6098 → 0,4428 |
| `S_H_N101` | (7 saídas) | | φ mín. -0,377 | | | | | máx. 2,4e-07 | |

**Refluxo verdadeiro: contorno de reservatório (EXPERIMENTAL).** Na saída, a característica acústica u − c
sempre entra (1 dado: P_s). Quando a onda de vazio λ₂ também entra são necessários 2 dados; o segundo é a
composição do fluido do reservatório. `outlet_backflow='RESERVOIR'` exige `outlet_reservoir_alpha` ∈ (0,1) (não
há valor padrão) e constrói o estado da face com P_s, α do reservatório e o fluxo volumétrico j do candidato de
saída, de modo que os dois fluxos de massa são contínuos onde a onda de vazio para; o estado só é usado se o seu
próprio espectro também tiver duas características entrando, senão a recusa original (132) permanece.

Fixtures: estado estacionário barotrópico N51 (`U_BEN_N51_dp250`) com a pressão do separador elevada em t = 0.

| Corrida | P_s (bar) | Saída | α do reservatório | Resultado |
|---|---:|---|---:|---|
| `XR_REFUSE` | 2,28 | `REFUSE` (padrão) | — | propostas de Newton recusadas com 3132 (dado de contorno necessário) em 0,570 s, quando a onda de vazio inverte |
| `XR_RES_BE` | 2,28 | `RESERVOIR` | 0,95 | recusado com 3133: estado do reservatório fora do domínio regular de Bendiksen (α C₀ > 1) |
| `XR_BE_a05` | 2,28 | `RESERVOIR` | 0,05 | refluxo aceito de 0,576 a 0,670 s (j_g mín. −0,0067 m/s, j_l mín. −0,386 m/s na saída); balanço global por passo ≤ 9,9·10⁻¹⁴ kg (líquido), 2,1·10⁻¹⁶ kg (gás), 2,3·10⁻¹⁰ relativo (momento); parada em 0,670 s com 3621 na **junção** |
| `XR_BE_a50` | 2,28 | `RESERVOIR` | 0,50 | idem, parada em 0,669 s (3621 na junção) |
| `XR_BDF2_a05` | 2,28 | `RESERVOIR`, BDF2 | 0,05 | idem, 0,628 s (3621) |
| `XR_MUSCL_a05` | 2,28 | `RESERVOIR`, MUSCL | 0,05 | idem, 0,663 s (3621) |
| `XR_P214000_*` | 2,14 | ambos | 0,05 | 3621 na junção em 2,128 s **antes** de qualquer refluxo na saída (j_g mín. +0,0375 m/s) |
| `XR_P218000_*` | 2,18 | ambos | 0,05 | 3621 na junção em 1,359 s; j_l na saída chega a −0,117 m/s com j_g > 0 (uma só característica entra: aceito pelo contorno padrão) |

Qualificado: entrada em refluxo (saída → refluxo) com Euler, BDF2 e MUSCL, fluxo único por face, conservação e
positividade no intervalo de refluxo. **Não qualificado: refluxo → saída, TRACE/SUBCELL e restart em refluxo**
(BLOCKED pela junção, status 3621). O gate P1.1 fica **PASS para o 3133 do SS1** (causa removida) e
**EXPLORATORY/BLOCKED para o contorno de reservatório**.

Limites encontrados: (i) uma composição de gás quase puro (α = 0,95) está fora do domínio regular do fechamento
de Bendiksen (α C₀ > 1) e é recusada (133); (ii) a sequência saída → refluxo → saída **não pôde ser fechada**:
como o riser está quase cheio de líquido, j é praticamente uniforme ao longo dele e a inversão no topo chega à
junção em menos de 0,1 s, onde o solver T1/H4/H7 recusa a configuração de ondas (3621: exige λ₂, λ₃ > 0 no
riser). O bloqueio para refluxo real é a junção, não o contorno de saída. **No SS1 não ocorre refluxo na saída
em nenhuma corrida desta rodada** (j_l mínimo na saída > 0; §5).

### 3.2 Decomposição da célula da frente (P1.2)

A decomposição com Rankine–Hugoniot resolve uma equação escalar g(m_S) = 0 para o momento da parte de mistura,
por secante iniciada no momento da média da célula. Esse valor não é um estado da parte de mistura: numa
célula 81 % líquida, a mistura (α_B = 0,51, metade da densidade) recebe o dobro da velocidade, u_l = 1,71 m/s,
u_g = 3,46 m/s, j = 2,60 m/s, Fr_j = 3,62. No ramo Fr ≥ 3,5 de Bendiksen o mesmo momento dá j = 2,46 m/s,
Fr_j = 3,42: nenhum dos dois ramos é consistente (a lacuna do fechamento descontínuo, já conhecida da rodada
15), a recuperação de velocidades devolve "sem raiz" e a decomposição era dada como inexistente. A raiz existe
(j_S ≈ velocidade do líquido à frente, ≈ 0,9 m/s, Fr ≈ 1,3). `front_split_start='ROBUST'` troca o ponto de
partida não avaliável pelo próximo avaliável de (1−α) m, (1−α) m/2, 0 e, se um iterado cair na lacuna, divide o
passo ao meio em direção ao último ponto avaliável (≤ 40 vezes). A equação, a tolerância (10⁻¹⁰ relativo) e a
raiz aceita não mudam; sem caminho avaliável a falha continua sendo reportada. Não há redução de ordem: a
reconstrução MUSCL não é tocada (as faces de células rastreadas já eram de primeira ordem).

### 3.3 Formação do selo com Δt pequeno (P1.3)

Em 24,4 s (primeiro desbloqueio da partida) um filete marginal de gás passa pela junção por poucos passos; a
frente é criada na célula da base com α_B = 0,0275 e, 1,3 ms depois, a junção quase fecha e o traço cai para
α_B = 0,0013, abaixo do vazio médio já presente na célula (0,005). A decomposição (α_B | líquido) passa a exigir
φ = 1 − w/α_B = −3,06, fora do intervalo (−1, 2) de "no máximo uma face por passo": status 6200, em qualquer Δt
(não é cinemático: a frente andou 0,7 mm, 0,3 % da célula). Com Δt maior o mesmo filete é difundido e o caso
cai na dissolução `NO_LIQUID` da rodada 20. `riser_head_dissolve='NO_JUMP'` acrescenta um critério sem
parâmetro: φ ≤ −1 **e** s Δt < Δx (a frente não pode ter cruzado uma célula inteira) ⇒ a referência não é o
estado atrás da frente, o salto (α_B | líquido) não existe; a frente deixa de ser rastreada e nenhum estado é
alterado. Um φ ≤ −1 com s Δt ≥ Δx continua recusado (6200) e o passo é refeito com Δt menor.

| Corrida | Esquema, Δt máx. | Opções | Resultado |
|---|---|---|---|
| `r21/TR_A_N51_dt0.015625_T40` | Euler, 0,015625 s | R21 | 6200 em 24,470 s (φ = −3,06 com α_B 0,0275 → 0,0013 num passo de 1,3 ms) |
| `X6200_NJ` | Euler, 0,015625 s | R21 + `NO_JUMP` | completa 40 s; 1 dissolução por ausência de salto; balanço 1,0·10⁻¹² kg |
| `X6200A_ROB2` | Euler, 0,015625 s | conjunto robusto | completa 130 s (um ciclo inteiro, incluindo a saída da frente) |
| `r21/TR_B_N51_dt0.015625` | BDF2, 0,015625 s | R21 | 6200 em 24,382 s (φ = −16,8) |
| `X6200B_NJ`, `X6200B_ROB` | BDF2, 0,015625 s | R21 + `NO_JUMP`; conjunto robusto | passam 24,38 s com 6 criações/dissoluções da frente; **param em 25,333 s com 9621** |

O novo limite do BDF2 com esse Δt é outro fenômeno: nos passos 1658–1660 a junção sela, desbloqueia e sela de
novo em três passos consecutivos (frente do oleoduto formada, chega à junção, selo), e a preparação da
dissipação no estado aceito encontra a configuração de ondas da junção violada (1621). Com Euler o mesmo
instante é atravessado. Não resolvido nesta rodada (**FAIL parcial** do gate P1.3 para BDF2); o refinamento
temporal do BDF2 fica limitado a Δt ≥ 0,03125 s.

### 3.4 Ponte líquida quase degenerada e fluxo gasoso (P1.4, P1.5)

O estado da falha 9623 não é degenerado pela largura da ponte (φ = 8,9·10⁻⁵): o solve da junção
(líquido | riser, incógnitas p_L*, p_M) tem resíduo **linear** ao longo da direção de Newton e o passo completo
o anula, mas qualquer passo positivo, até 10⁻⁹ dele, falha na avaliação. A célula da base do riser tem
U2 = 1,5·10⁻³⁹; a curva acústica linearizada U_M = U_R + Δp r₃/(∇p·r₃) usa o autovetor do `dgeev`, cuja
componente gasosa tem erro absoluto ε|r| ~ 10⁻¹⁶ (o QR deflaciona acoplamentos abaixo de ε‖A‖), muito maior
que o valor verdadeiro, proporcional a U2. Para um dos sinais de Δp a massa de gás fica negativa. Não há
raiz múltipla nem troca de ramo: a raiz de Newton é a única do sistema linear.

A linha do gás de A = ∂F/∂U é A(2,:) = u_g e₂ + U2 ∇u_g, já montada nessa forma fatorada por `DFduj`. Para
um autopar (λ, r) com λ ≠ A₂₂ vale a identidade exata

  r₂ = (A₂₁ r₁ + A₂₃ r₃)/(λ − A₂₂),

que `eigen_gas_row='STRUCTURED'` usa para os dois autovetores acústicos (o da onda de vazio, com r₂ = O(1), é
mantido), com a inversa L = R⁻¹ por cofatores (cada entrada é soma de dois produtos de entradas de R, o que
preserva a escala ∝ U2; a eliminação gaussiana não garante isso). Em aritmética exata os autopares são os
mesmos. É a mesma causa do "piso de arredondamento" do fluxo gasoso de Roe das rodadas 19–21: a linha do gás de
|A| = R|Λ|L tinha entradas fora da diagonal com erro absoluto ~10⁻¹⁶ em vez de O(U2).

**Referência independente** (`r22_eigen_reference.py`, mpmath, 60 dígitos; a matriz em dupla precisão é tomada
como exata; autovetor = produto vetorial de duas linhas de A − λI):

| U2 (adim.) | r₂ acústico: LAPACK | r₂: STRUCTURED | linha do gás de \|A\|: LAPACK | linha do gás: STRUCTURED | outras linhas (ambos) |
|---:|---:|---:|---:|---:|---:|
| 1e-36 | 1,0e+00 | 3,1e-16 | 3,3e+17 | 8,9e-13 | 1,3e-09 |
| 1e-30 | 1,0e+00 | 2,5e-16 | 3,3e+11 | 1,9e-12 | 1,3e-09 |
| 1e-26 | 1,0e+00 | 3,8e-16 | 3,3e+07 | 1,7e-12 | 1,3e-09 |
| 1e-20 | 9,9e-04 | 4,5e-16 | 3,3e+01 | 1,7e-12 | 1,4e-09 |
| 1e-16 | 4,2e-06 | 4,6e-16 | 3,4e-03 | 2,4e-12 | 1,4e-09 |
| 1e-12 | 4,5e-10 | 8,2e-16 | 3,4e-07 | 3,0e-12 | 7,9e-10 |
| 1e-08 | 6,6e-14 | 5,8e-16 | 5,2e-10 | 1,6e-12 | 6,2e-11 |
| 1e-04 | 1,1e-15 | 1,2e-15 | 2,5e-13 | 1,6e-13 | 3,1e-14 |

**Arredondamento do fluxo gasoso: PASS.** Teste unitário `tests/test_structured_gas_row.f90` (1010 verificações,
96 estados, 24 faces): com `STRUCTURED` o fluxo gasoso de Roe entre dois estados diluídos é homogêneo de grau 1
na escala do gás (variação relativa 8,9·10⁻¹⁶ entre as escalas 10⁻³⁰ e 10⁻²², contra 5,4·10⁶ com LAPACK); os
fluxos de líquido e de momento mudam 2,2·10⁻¹⁶ relativo; os autovalores e as demais componentes são idênticos
bit a bit. A fixture 9623 passa.

**Resíduo gasoso em escala de fluxo (`gas_residual_scale='FLUX'`): FAIL, com a causa reatribuída.**

| Corrida | Fluxo gasoso | Autovetores | Resultado |
|---|---|---|---|
| `X_FLUX_LAPACK` | `LIMITED` | LAPACK | Newton sem decréscimo em 59,9992 s |
| `X_FLUX_SGR` | `LIMITED` | `STRUCTURED` | idem, 59,9994 s |
| `X_FLUXUP_LAPACK` | `LIMITED_UP` | LAPACK | idem, 59,9945 s |
| `X_FLUXUP_SGR` | `LIMITED_UP` | `STRUCTURED` | idem, 59,9945 s |

O estado rejeitado mostra a causa: fase selada, cauda de gás no riser com U2 = 6,6·10⁻²⁷ na célula 54 e
1,1·10⁻¹⁵ na célula 55 (11 ordens de grandeza entre vizinhas). O resíduo do gás na célula 54 estaciona em
6,7·10⁻⁶ da escala (conteúdo + vazão) com Δt reduzido a 10⁻⁸ s. Não é arredondamento (o fluxo com `STRUCTURED`
tem erro ∝ U2 e o resultado não muda): na face 54|55 os termos de dissipação de Roe proporcionais ao gás da
célula **vizinha** (|A|₂₁ ΔU1 + |A|₂₃ ΔU3 ~ 10⁻²⁰) são muito maiores que o conteúdo da célula doadora, o limite de
célula doadora do fluxo `LIMITED` fica ativo e a sua derivada (dψ/dU) não está no Jacobiano (lacuna conhecida
da rodada 19). A leitura da rodada 20 ("piso de arredondamento ~3·10⁻²⁰") estava errada na causa: 3·10⁻²⁰ é o
tamanho legítimo desses termos, não ruído. A correção é a derivada do limitador (ou um fluxo de gás a montante
exato nas faces com salto de muitas ordens), **não implementada**. Com a escala padrão (`FLOOR`) o ciclo não é
afetado: o resíduo absoluto dessas células é ≤ 10⁻¹⁸ kg por passo.

Limite do método: as outras linhas de |A| têm erro relativo ~10⁻⁹ nos dois modos (condicionamento de R em
baixo Mach), inalterado. O erro local do gás ε_g monitorado por `gas_residual_scale='FLUX'` continua disponível
em `run_status.txt` (faixas de U2).

### 3.5 Jacobianos (P1.6)

- **Coluna U3 da célula da frente do riser (célula 64, passo 832 de `r20/GBC_N51`).** Hipótese testada: erro da
  diferença central interna de `front_cell_jac` (passo relativo 10⁻⁶), que é como a coluna "analítica" dessa
  célula é montada. Três binários com passo interno 10⁻⁵, 10⁻⁶ e 10⁻⁷ deram o mesmo resultado na auditoria:

  | Passo interno de `front_cell_jac` | Auditoria h = 10⁻⁵ | h = 10⁻⁸ | h = 10⁻¹⁰ |
  |---|---:|---:|---:|
  | 10⁻⁵ | 6,97·10⁻⁸ | 5,83·10⁻⁶ | 7,75·10⁻⁶ |
  | 10⁻⁶ (código) | 6,96·10⁻⁸ | 5,83·10⁻⁶ | 7,75·10⁻⁶ |
  | 10⁻⁷ | 4,54·10⁻⁷ | 5,31·10⁻⁶ | 7,23·10⁻⁶ |
  | estimativa de erro da referência | 7,1·10⁻⁶ | 1,6·10⁻⁵ | 3,4·10⁻⁴ |

  A hipótese está **refutada** (o valor não depende do passo interno). O dado decisivo é outro: nos passos de
  auditoria ≤ 10⁻⁸ a diferença (5,8·10⁻⁶ e 7,8·10⁻⁶) é **menor que a estimativa de erro da própria referência**
  (1,6·10⁻⁵ e 3,4·10⁻⁴), e no passo resolvido (10⁻⁵, erro da referência 7·10⁻⁶) a coluna concorda em 7·10⁻⁸.
  Não há defeito demonstrado nessa coluna. Por que a diferença não cresce como 1/h, como nas colunas vizinhas,
  fica **NOT_VERIFIED** (candidato: erro de término da secante da decomposição, amplitude ~10⁻¹⁴, determinístico
  em pequena escala). A verificação em precisão quádrupla dessa célula exige ler um restart binário de dupla
  precisão no binário quádruplo, o que não existe.
- **Auditoria quádrupla com MUSCL:** não executada nesta rodada (**NOT_VERIFIED**, sem evidência nova); as 37
  colunas de gás evanescente verificadas na R21 permanecem válidas (o caminho padrão é idêntico bit a bit).
- **Contorno com refluxo, EOS isotérmica:** o Jacobiano do contorno é por diferenças do próprio fluxo de
  contorno (inclui o ramo `RESERVOIR`, não suave na troca de ramo); a EOS entra só por `cfg%nCg`.

## 4. P2 — DOE 2³ e convergência

### 4.1 DOE fatorial 2³ (P2.1)

Fatores (−1 / +1): t = integração temporal (Euler implícito / BDF2 com `HISTORY`), h = reconstrução espacial
(1ª ordem / MUSCL van Leer), e = EOS do gás (dissertação / Burr isotérmica). N51, Δt máx. 0,0625 s, 800 s,
mesmas vazões mássicas, mesmo deck, estado inicial = estacionário discreto da própria EOS + 250 Pa. Critérios de
ciclo-limite da rodada 19, congelados (≥ 5 ciclos estabelecidos consecutivos; |ΔT| ≤ 0,5 %, |ΔΔp| ≤ 0,5 %,
|Δx| ≤ 1 %, retorno de Poincaré ≤ 5·10⁻³). Os oito casos usam o conjunto de opções R21 (sem as correções
opt-in desta rodada), para que A–D sejam as mesmas corridas da rodada 21.

**Proveniência e reprodução (gate P0.1).** E–H são corridas novas (`D8_{E..H}_N51`, binário `r22d`). A–D foram
**reexecutadas** com o mesmo binário (`D8_{A..D}_N51`) e comparadas com as corridas da rodada 21 (`r21e`):
12 a 14 arquivos de saída de cada caso são idênticos bit a bit (`monitor`, `checkpoint`, `fields`, `front`,
`riser_front`, `conservation`, `global_balance`, `boundary_conditions`, `junction_transmission`,
`gas_flux_limiter`, `restart`, e `bdf2_*` nos casos B e D; `steps.csv` sem as três colunas de tempo de CPU).
O DOE inteiro é, portanto, de um único binário (`analysis/doe_reproduction.txt`). Balanço de massa máximo em
800 s: ≤ 1,6·10⁻¹⁰ kg (líquido) e ≤ 7·10⁻¹⁴ kg (gás) nos oito casos; retorno de Poincaré do último ciclo
dentro do critério (≤ 5·10⁻³; em E–H, ≤ 2,2·10⁻³).

| Caso | Tempo / espaço / EOS | Ciclos est. | T (s) | ΔP entrada (bar) | ΔP base (bar) | x máx. (m) | α máx. | Fr máx. | Pico ṁ_g (g/s) | Pico ṁ_l (kg/s) | M_g médio (kg) | CPU (s) | Rejeições |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| A | Euler / 1ª ordem / dissertação | 8 | 71,69 | 0,2604 | 0,2630 | 3,316 | 0,326 | 1,409 | 1,220 | 2,074 | 0,1747 | 1511 | 5 |
| B | BDF2 / 1ª ordem / dissertação | 8 | 72,97 | 0,2661 | 0,2692 | 3,436 | 0,337 | 1,454 | 1,246 | 2,199 | 0,1746 | 1451 | 26 |
| C | Euler / MUSCL / dissertação | 8 | 72,50 | 0,2646 | 0,2690 | 3,490 | 0,332 | 1,409 | 1,231 | 2,040 | 0,1746 | 1950 | 3 |
| D | BDF2 / MUSCL / dissertação | 8 | 73,61 | 0,2713 | 0,2752 | 3,616 | 0,343 | 1,449 | 1,251 | 2,155 | 0,1745 | 1996 | 11 |
| E | Euler / 1ª ordem / Burr | 7 | 77,19 | 0,2025 | 0,2043 | 2,681 | 0,260 | 1,209 | 1,279 | 1,808 | 0,2450 | 1312 | 0 |
| F | BDF2 / 1ª ordem / Burr | 7 | 78,57 | 0,2069 | 0,2091 | 2,776 | 0,269 | 1,241 | 1,306 | 1,887 | 0,2448 | 1275 | 16 |
| G | Euler / MUSCL / Burr | 8 | 78,01 | 0,2052 | 0,2088 | 2,813 | 0,269 | 1,217 | 1,302 | 1,781 | 0,2449 | 1731 | 14 |
| H | BDF2 / MUSCL / Burr | 7 | 79,28 | 0,2105 | 0,2139 | 2,916 | 0,284 | 1,255 | 1,327 | 1,863 | 0,2447 | 1771 | 7 |

Efeitos por contraste ±1, E_I = (1/4) Σ_k Q_k Π_{j∈I} x_kj:

| Resposta | Média | t (BDF2) | h (MUSCL) | e (Burr) | t×h | t×e | h×e | t×h×e | Dispersão entre ciclos |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Y1 período (s) | 75,477 | +1,263 | +0,746 | +5,569 | -0,071 | +0,065 | +0,017 | +0,013 | 0,156 |
| Y2 excursão de p na base (bar) | 0,2390 | +0,0056 | +0,0054 | -0,0601 | +0,0001 | -0,0006 | -0,0007 | +0,0000 | 0,0006 |
| Y3 comprimento alagado (m) | 3,131 | +0,111 | +0,157 | -0,668 | +0,003 | -0,012 | -0,020 | +0,001 | 0,011 |
| Y4 α máx. | 0,3025 | +0,0116 | +0,0091 | -0,0639 | +0,0015 | +0,0006 | +0,0026 | +0,0015 | 0,0000 |
| Y5 Fr máx. | 1,330 | +0,039 | +0,005 | -0,199 | +0,000 | -0,003 | +0,007 | +0,003 | 0,000 |
| Y6 blowdown (s) | 8,410 | -0,521 | +0,272 | +0,579 | -0,005 | -0,010 | +0,001 | -0,026 | 0,125 |
| Y7 pico de gás (kg/s) | 0,001270 | +0,000024 | +0,000015 | +0,000066 | -0,000002 | +0,000002 | +0,000007 | +0,000001 | 0,000055 |
| Y8 pico de líquido (kg/s) | 1,976 | +0,100 | -0,032 | -0,282 | -0,002 | -0,020 | +0,007 | +0,004 | 0,030 |
| Y9 inventário médio de gás (kg) | 0,2097 | -0,0002 | -0,0001 | +0,0703 | +0,0000 | -0,0000 | -0,0000 | -0,0000 | 0,0000 |
| Y9 inventário médio de líquido (kg) | 81,96 | +0,05 | +0,03 | +0,17 | -0,00 | -0,01 | -0,00 | +0,00 | 0,00 |
| Y10 custo (s de CPU) | 1625 | -3 | +475 | -205 | +46 | +5 | -17 | -7 | 0 |
| formação (s) | 15,333 | -0,325 | -1,663 | -0,451 | -0,093 | -0,005 | -0,006 | +0,001 | 0,086 |
| produção (s) | 40,920 | +1,481 | +2,125 | +4,921 | +0,016 | +0,062 | +0,002 | +0,018 | 0,125 |
| penetração (s) | 10,814 | +0,628 | +0,012 | +0,519 | +0,012 | +0,019 | +0,020 | +0,020 | 0,125 |

Efeito da EOS no período em cada esquema (E−A, F−B, G−C, H−D): 5,50, 5,60, 5,51, 5,66 s. Efeito do BDF2 com cada EOS (dissertação, Burr): 1,20, 1,33 s. Efeito do MUSCL com cada EOS: 0,73, 0,76 s. Resolução temporal dos eventos: 0,0624 s.

Leitura, com as limitações explícitas:

- **A EOS domina e não interage com a discretização.** No período: e = +5,57 s contra t = +1,26 s e
  h = +0,75 s; todas as interações (≤ 0,07 s) estão abaixo da maior dispersão ciclo a ciclo (0,16 s) e na
  ordem da resolução temporal dos eventos (0,06 s). O efeito da EOS é o mesmo nos quatro esquemas
  (5,50–5,66 s). Os efeitos são aditivos **dentro dessa resolução**; não se deve somar 5,5 s a outros
  resultados fora deste desenho (outra malha, outro Δt) sem verificar.
- **Sem significância estatística.** O desenho é saturado e determinístico: não há réplica nem estimativa
  independente de erro. A "dispersão entre ciclos" é a diferença máx. − mín. da resposta entre os ciclos
  estabelecidos de uma mesma corrida (ciclos sucessivos não são réplicas independentes). Um efeito menor que
  ela ou que um passo de tempo é tratado como não resolvido, não como nulo.
- **Sentidos.** Menos dissipação (BDF2, MUSCL) aumenta período, excursão de pressão, comprimento alagado, α e
  Fr máximos; a EOS de Burr aumenta o período e o inventário médio de gás (0,175 → 0,245 kg, +40 %, a razão das densidades) e reduz excursão, comprimento
  alagado, α e Fr máximos e o pico de líquido. O MUSCL custa +29 % de CPU; o BDF2 não custa nada; a EOS de
  Burr é 13 % mais barata (menos ciclos e blowdown mais fraco).
- **Recuos do BDF2 para Euler** (história não positiva): B 335 recuos (2,9 % dos passos acabam em Euler, contando eventos e rejeições), D 45 (0,6 %), F 249 (2,1 %), H 51 (0,6 %), sempre no gás das células 48–53, junto à junção (`bdf2_fallback.png`). Com Δt 0,03125 s (F): 423 recuos em 25 620 passos (1,8 % em Euler); em N101 (F, H): 246 e 221 recuos (2,6 % e 2,7 % em Euler).

### 4.2 Limitadores (P2.2)

Euler + MUSCL, N51, Δt máx. 0,0625 s, 800 s, conjunto de opções R21, as duas EOS (as corridas minmod/MC da
rodada 21 tinham sido interrompidas; foram refeitas).

| EOS | Limitador | Ciclos est. | T (s) | ΔP entrada (bar) | α máx. | Rejeições | CPU (s) |
|---|---|---:|---:|---:|---:|---:|---:|
| dissertação | minmod | 8 | 72,464 | 0,2641 | 0,3318 | 3 | 1634 |
| dissertação | van Leer | 8 | 72,500 | 0,2646 | 0,3322 | 3 | 1977 |
| dissertação | MC | 8 | 72,494 | 0,2648 | 0,3324 | 86 | 1881 |
| Burr | minmod | 8 | 78,000 | 0,2048 | 0,2675 | 2 | 1803 |
| Burr | van Leer | 8 | 78,008 | 0,2052 | 0,2688 | 14 | 1731 |
| Burr | MC | 7 | 78,024 | 0,2054 | 0,2692 | 79 | 2042 |

A influência do limitador no ciclo estabelecido é de 0,02–0,04 s no período (abaixo de um passo de tempo),
≤ 0,0007 bar em ΔP e ≤ 0,002 em α máx.: dez a vinte vezes menor que o efeito de ligar o MUSCL (+0,75 s). A
ordem é a esperada (minmod mais dissipativo, MC menos). Nenhum dos três produziu massa negativa nem oscilação
que disparasse o limitador de positividade além do já observado com Roe; o balanço de massa é o mesmo
(≤ 1,6·10⁻¹⁰ kg). O MC rejeita 6 a 30 vezes mais passos (79–86 contra 2–14). **Escolha: van Leer**, por
robustez e custo equivalentes ao minmod com dissipação intermediária; o MC não traz ganho que compense as
rejeições. A proximidade do período experimental não entrou na escolha (os três diferem em 0,04 s). A atuação
do limitador célula a célula e a redução local de ordem não são gravadas pelo solver: **NOT_VERIFIED**.

### 4.3 Refinamento temporal (P2.3)

EOS de Burr, N51, conjunto robusto (necessário para o BDF2 com Δt 0,125 s), 800 s. "Δt médio" é o tempo
simulado dividido pelos passos aceitos.

| Esquema | Δt máx. (s) | Δt médio (s) | Rejeições | Ciclos est. | T (s) | ΔP entrada (bar) | x máx. (m) | Passos em Euler |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Euler/Roe | 0,125 | 0,1213 | 86 | 7 | 76,438 | 0,2002 | 2,623 | todos |
| Euler/Roe | 0,0625 | 0,0624 | 1 | 7 | 77,187 | 0,2025 | 2,681 | todos |
| Euler/Roe | 0,03125 | 0,0312 | 0 | 7 | 77,562 | 0,2037 | 2,711 | todos |
| BDF2/Roe | 0,125 | 0,1201 | 75 | **0** | (80,14) | (0,212) | (2,858) | 439 de 6664 (6,6 %) |
| BDF2/Roe | 0,0625 | 0,0622 | 17 | 7 | 78,570 | 0,2068 | 2,775 | 314 de 12 857 (2,4 %) |
| BDF2/Roe | 0,03125 | 0,0312 | 3 | 7 | 78,195 | 0,2056 | 2,755 | 455 de 25 620 (1,8 %) |

- **Euler: três níveis qualificados, ordem observada 1,00** no período (diferenças −0,750 e −0,375 s, razão 2,00;
  ordem 1,03 em ΔP). Extrapolação de Richardson: **T = 77,94 s** em N51 com Roe; o erro temporal da linha de base
  isotérmica (Δt 0,0625 s) é −0,75 s (−1,0 %); GCI do nível fino 0,6 %.
- **BDF2: só dois níveis qualificados.** Com Δt 0,125 s o BDF2 agora completa os 800 s (antes: 9623 em 28,4 s),
  mas não estabelece ciclo (o período oscila; 0 ciclos pelos critérios). Com Δt 0,015625 s para em 25,3 s
  (§3.3). Entre 0,0625 e 0,03125 s o período **desce** 0,375 s: o BDF2 converge por cima, e a Δt 0,0625 s o seu
  erro no período tem o mesmo tamanho que o do Euler, com sinal oposto. Não há ordem observada para o BDF2 no
  SS1 (a ordem 2 em problemas suaves foi demonstrada na rodada 21, fixtures G1/G2). Se a ordem fosse 2, o
  limite seria 78,07 s; os dois esquemas enquadram o limite temporal de N51/Roe em **[77,94; 78,07] s**.
- Não se pode dizer que o BDF2 é mais preciso que o Euler neste problema a Δt 0,0625 s.

### 4.4 Refinamento espacial (P2.4)

EOS de Burr, conjunto robusto, Δt máx. 0,0625 s, espaçamentos reais (oleoduto 57,4 m/N, riser 12,546 m/N); N101
com 650 s (5 ciclos estabelecidos cada). As corridas N101 partem do estado inicial do próprio solver para essa
EOS (o ciclo-limite não depende do estado inicial: o caso E a partir do estacionário discreto + 250 Pa é
idêntico à corrida da rodada 21 a partir do estado inicial amostrado).

| Esquema | T, N51 (s) | T, N101 (s) | Diferença (s) | ΔP entrada N51 → N101 (bar) | x máx. N51 → N101 (m) |
|---|---:|---:|---:|---|---|
| Euler / 1ª ordem | 77,187 | 77,594 | +0,407 | 0,2025 → 0,2035 | 2,681 → 2,746 |
| Euler / MUSCL | 78,008 | 78,056 | +0,048 | 0,2052 → 0,2059 | 2,813 → 2,825 |
| BDF2 / 1ª ordem | 78,570 | 80,054 | +1,484 | 0,2068 → 0,2113 | 2,775 → 2,908 |
| BDF2 / MUSCL | 79,231 | 80,202 | +0,971 | 0,2104 → 0,2144 | 2,914 → 2,982 |

- **Com Euler, as duas discretizações espaciais apontam para o mesmo limite.** O MUSCL praticamente não muda
  com a malha (+0,05 s) e a extrapolação de primeira ordem do Roe (77,594 + 0,407 = 78,00 s) cai no valor do
  MUSCL (78,01–78,06 s). Limite espacial com Euler a Δt 0,0625 s: **78,03 ± 0,03 s**; erro espacial da linha de
  base N51/Roe: −0,84 s. Com dois níveis por esquema a ordem não é medida: a concordância entre as duas rotas é
  a evidência, não uma ordem observada.
- **Com BDF2 a Δt fixo, o período cresce com a malha** (+1,0 a +1,5 s). O efeito do BDF2 passa de +1,30 s em
  N51 para +2,30 s em N101, enquanto o do MUSCL cai de +0,74 para +0,31 s. Como o Euler/MUSCL mostra que o erro
  espacial restante é pequeno, o que cresce é o erro **temporal** do BDF2 a Δt 0,0625 s na malha mais fina
  (número de Courant dobrado, frentes mais nítidas, 2,6 % dos passos em Euler). **Evidência direta**
  (`riser_head_exit.csv`): o vazio logo atrás da frente rastreada, quando ela chega ao topo, é 0,05 com Euler
  (N51 e N101, Roe e MUSCL), 0,08–0,12 com BDF2 em N51 e **0,33–0,36 (Roe) e 0,37–0,56 (MUSCL) com BDF2 em
  N101**, em todos os ciclos. O BDF2 não é monótono: acumula um pico de vazio atrás da descontinuidade
  rastreada, e o pico cresce com o refinamento da malha a Δt fixo. Os 80,05–80,20 s de N101 com BDF2 **não são
  um resultado convergido**, e a proximidade com os 80,4 s do BBN é fortuita. Falta o BDF2 em N101 com
  Δt 0,03125 s (não executado) para medir esse erro.
- N201 e N401 não foram executados com a EOS de Burr (custo ≈ 4× e 16× o de N101): **sem regime assintótico
  demonstrado** além dos dois níveis.

### 4.5 Convergência conjunta e incerteza numérica (P2.5)

Modelo Q(h, Δt) = Q∞ + C_h h^p + C_t Δt^q. O que as corridas permitem afirmar para a EOS de Burr:

| Rota | Estimativa de T∞ (s) | Hipóteses |
|---|---:|---|
| Euler/Roe: Richardson temporal (N51) + erro espacial de 1ª ordem (Δt 0,0625 s) | 77,94 + 0,81 = 78,75 | erros aditivos; ordem espacial 1 suposta (2 níveis) |
| Euler/MUSCL N101 (78,06) + erro temporal do Euler (0,75) | 78,81 | erro temporal igual em N51 e N101 e com MUSCL (não medido) |
| BDF2/Roe N51 em ordem 2 (78,07) + erro espacial (0,84) | 78,91 | ordem 2 do BDF2 suposta (2 níveis) |
| BDF2 em N101 a Δt 0,0625 s | 80,05–80,20 | **não convergido no tempo; não usado** |

**Estimativa: T∞ (Burr) ≈ 78,8 s, com envelope exploratório 78,6–79,0 s.** Não é intervalo certificado: o GCI
só se aplica à série temporal do Euler (0,6 % no nível fino); a ordem espacial não foi observada, a interação
tempo × malha foi vista (o erro do BDF2 depende da malha) e não quantificada para o Euler, e os eventos são
localizados com resolução de um passo. Para a EOS da dissertação, a estimativa da rodada 21 (73,2 ± 0,2 s,
pelas mesmas rotas 1 e 2: 72,32 + 0,78 = 73,10 e 72,53 + 0,63 = 73,16) fica mantida com o mesmo estatuto.
O efeito da EOS no limite, ≈ 5,6 s, coincide com o efeito no DOE (5,57 s).

Domínio qualificado nesta rodada: N51 com Euler (Δt 0,125 a 0,03125 s) e com BDF2 (0,0625 e 0,03125 s), Roe e
MUSCL (três limitadores), as duas EOS; N101 com os quatro esquemas a Δt 0,0625 s (ciclo estabelecido, mas
convergência temporal do BDF2 não demonstrada). Fora dele: BDF2 com Δt 0,125 s (sem ciclo estabelecido) e
≤ 0,015625 s (9621); N ≥ 201 com a EOS de Burr.

Erro numérico da linha de base isotérmica (N51, Euler/Roe, 0,0625 s): ≈ −1,6 s (−2,0 %), metade temporal e
metade espacial, com os mesmos sinais e tamanhos da EOS da dissertação.

## 5. P3 — Validação física do SS1

Referências lidas diretamente: BBN 2010, Tabela 3 (caso 2), §7 e Figs. 10, 17, 19 e 20. Experimento: T = 85,6 s
(FFT da pressão na base), ΔP = 0,51 bar, α_p máx. 0,55. Modelo publicado: T = 80,4 s, ΔP = 0,22 bar,
x máx. = 2,92 m, nível de líquido sempre no topo do riser (s_u = s_t). Nenhum parâmetro do PRIMS-F foi ajustado.

### 5.1 Decomposição em quatro etapas (P3.1)

Eventos (os mesmos do BBN, §7: "o ciclo começa quando a passagem de gás na base do riser é bloqueada"):
selo → riser sem gás (formação) → gás chega à base do riser (produção) → frente de gás chega ao topo
(penetração) → novo selo (blowdown). No PRIMS-F: `seal`/`unseal` de `front.csv`, fim do gás no riser por
`monitor.csv`, saída da frente rastreada por `riser_front.csv` (`r19_cycle_qualification.py`, critérios da
rodada 19 congelados). Resolução dos eventos: um passo aceito (0,0625 s); as durações são médias dos ciclos
estabelecidos nas tabelas do DOE e o último ciclo na tabela abaixo.

| Caso | Formação (s) | Produção (s) | Penetração (s) | Blowdown (s) | Total (s) | Selado (s) | ΔM_g/ṁ_g0 (s) | p_gás no selo → desbloqueio (bar) | V_g (m³) | V_g Δp/(K ṁ_g0) (s) |
|---|---:|---:|---:|---:|---:|---:|---:|---|---:|---:|
| BBN 2010 | 14,3 | 47,3 | 10,5 | 8,3 | 80,4 | 61,6 | — | — | — | — |
| A | 16,50 | 36,69 | 10,25 | 8,25 | 71,69 | 53,19 | 53,13 | 2,7656 → 3,0220 | 0,06967 | 52,88 |
| B | 16,30 | 38,12 | 10,87 | 7,69 | 72,98 | 54,42 | 54,36 | 2,7577 → 3,0220 | 0,06969 | 54,53 |
| C | 14,94 | 38,81 | 10,25 | 8,50 | 72,50 | 53,75 | 53,75 | 2,7598 → 3,0211 | 0,06969 | 53,89 |
| D | 14,50 | 40,25 | 10,87 | 8,00 | 73,62 | 54,75 | 54,63 | 2,7562 → 3,0211 | 0,06968 | 54,65 |
| E | 16,06 | 41,56 | 10,75 | 8,81 | 77,19 | 57,62 | 57,63 | 2,8220 → 3,0207 | 0,06958 | 57,21 |
| F | 15,77 | 43,06 | 11,37 | 8,31 | 78,52 | 58,84 | 58,84 | 2,8153 → 3,0207 | 0,06961 | 59,17 |
| G | 14,50 | 43,62 | 10,75 | 9,11 | 77,98 | 58,12 | 58,13 | 2,8176 → 3,0200 | 0,06960 | 58,27 |
| H | 14,06 | 45,25 | 11,37 | 8,62 | 79,31 | 59,31 | 59,25 | 2,8153 → 3,0200 | 0,06959 | 58,93 |
| RA | 16,48 | 36,69 | 10,25 | 8,25 | 71,67 | 53,17 | 53,11 | 2,7656 → 3,0220 | 0,06967 | 52,87 |
| RE | 16,06 | 41,56 | 10,75 | 8,81 | 77,19 | 57,62 | 57,63 | 2,8220 → 3,0207 | 0,06958 | 57,21 |
| RF | 15,80 | 43,12 | 11,37 | 8,31 | 78,61 | 58,92 | 58,94 | 2,8162 → 3,0207 | 0,06960 | 58,89 |
| BBNP | 16,12 | 41,75 | 10,75 | 8,87 | 77,50 | 57,87 | 57,81 | 2,8204 → 3,0237 | 0,06943 | 57,90 |

**Onde a EOS isotérmica acrescenta os +5,5 s.** Efeito principal da EOS por etapa (DOE 2³): formação −0,45 s,
produção +4,92 s, penetração +0,52 s, blowdown +0,58 s. Ou seja, +4,5 s no intervalo selado (formação +
produção) e +1,1 s na penetração + blowdown.

**Mecanismo do intervalo selado (demonstrado, não ajustado).** Com a junção selada nenhum gás sai do oleoduto:
a duração do intervalo é exatamente ΔM_g/ṁ_g0 (colunas "Selado" e "ΔM_g/ṁ_g0": diferença ≤ 0,12 s, um ou dois
passos). O volume de gás do oleoduto é o mesmo no selo e no desbloqueio (a frente de líquido está na junção nos
dois instantes: V_g = 0,0696–0,0697 m³ em todos os casos) e a pressão do gás é quase uniforme, de modo que
M_g = p V_g/K e

  T_selado ≈ V_g (p_desbloqueio − p_selo) / (K ṁ_g0).

A última coluna mostra que essa expressão reproduz o intervalo selado dos oito casos em ≤ 0,45 s. Dois fatores
com sinais opostos: (i) 1/K: o gás isotérmico é 39,8 % mais denso (K 117 649 → 84 163 m²/s²), então a mesma
subida de pressão exige 39,8 % mais massa; (ii) Δp: a pressão de desbloqueio é a mesma (3,02 bar, coluna cheia
de líquido), mas a pressão no selo é maior com a EOS isotérmica (2,82 contra 2,77 bar), porque o blowdown
esvazia menos o riser (§5.2): Δp cai de 0,256 para 0,199 bar (−22 %). Produto: 1,398 × 0,775 = 1,08, isto é,
+8 % no intervalo selado (53,2 → 57,6 s). A relação concentrada serve só para interpretar os campos do modelo
distribuído; o solver não foi alterado.

**Comparação com o BBN.** O caso H (BDF2 + MUSCL, Burr) dá 14,1 / 45,3 / 11,4 / 8,6 s contra 14,3 / 47,3 /
10,5 / 8,3 s do modelo publicado. A diferença restante de período (−1,1 s em H; −3,2 s em E) está na produção
(−2,0 s em H), e é compatível em sinal e ordem com as entradas do deck (ṁ_g0 1 % menor encurta o intervalo
selado; ver a corrida com os parâmetros do BBN, §5.4).

### 5.2 Amplitude de pressão (P3.2)

Definição alinhada: pressão na base do riser (sensor P4 da Fig. 9 do BBN), máximo − mínimo do ciclo, absoluta.
O balanço de momento da mistura integrado nas células do riser separa p_base − p_topo em gravidade, atrito
(Fanning homogêneo, como no solver), inércia temporal d/dt ∫U3 ds e diferença de fluxo convectivo
(`r22_physics.py`, a partir de `fields.csv` a cada 0,5 s; a soma dos termos fecha com a diferença de pressão
das células em ≤ 0,006 bar, que é o erro de amostragem temporal da derivada).

| Caso | p_base máx. (bar) | p_base mín. (bar) | ΔP (bar) | gravidade | atrito | inércia temporal | convectivo | soma | α médio do riser no mínimo | α médio máx. | α local máx. (s, m) | Fr máx. | j_l saída mín.–máx. (m/s) | j_g saída máx. (m/s) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|---:|---|---:|
| experimento | ≈ 3,1 | ≈ 2,55 | 0,51 | — | — | — | — | — | ≈ 0,5 (inferido) | — | — | — | — | — |
| BBN 2010 | 3,06 | 2,84 | 0,22 | — | — | — | — | — | — | — | 0,30 (topo) | — | 0,18–0,88 | 0,27 |
| A | 3,0582 | 2,7952 | 0,2630 | 0,2501 | 0,0008 | 0,0109 | 0,0006 | 0,2624 | 0,244 | 0,250 | 0,326 (12,42) | 1,408 | 0,145–0,954 | 0,318 |
| B | 3,0588 | 2,7897 | 0,2690 | 0,2558 | 0,0013 | 0,0108 | 0,0007 | 0,2686 | 0,249 | 0,255 | 0,336 (12,42) | 1,446 | 0,131–1,018 | 0,324 |
| C | 3,0617 | 2,7928 | 0,2690 | 0,2542 | 0,0002 | 0,0133 | 0,0007 | 0,2685 | 0,246 | 0,253 | 0,332 (12,42) | 1,409 | 0,136–0,944 | 0,321 |
| D | 3,0633 | 2,7880 | 0,2753 | 0,2585 | 0,0001 | 0,0152 | 0,0008 | 0,2746 | 0,249 | 0,257 | 0,343 (12,42) | 1,436 | 0,119–0,994 | 0,325 |
| E | 3,0573 | 2,8530 | 0,2043 | 0,1942 | 0,0010 | 0,0082 | 0,0005 | 0,2038 | 0,188 | 0,194 | 0,260 (12,42) | 1,208 | 0,210–0,836 | 0,239 |
| F | 3,0578 | 2,8486 | 0,2092 | 0,1992 | 0,0008 | 0,0083 | 0,0004 | 0,2088 | 0,193 | 0,198 | 0,268 (12,42) | 1,239 | 0,198–0,873 | 0,244 |
| G | 3,0602 | 2,8514 | 0,2088 | 0,1975 | 0,0003 | 0,0101 | 0,0005 | 0,2084 | 0,190 | 0,196 | 0,265 (12,42) | 1,207 | 0,201–0,823 | 0,243 |
| H | 3,0615 | 2,8477 | 0,2138 | 0,2010 | 0,0003 | 0,0115 | 0,0006 | 0,2133 | 0,193 | 0,199 | 0,277 (12,42) | 1,240 | 0,183–0,859 | 0,248 |
| RA | 3,0582 | 2,7953 | 0,2629 | 0,2501 | 0,0006 | 0,0110 | 0,0006 | 0,2623 | 0,245 | 0,250 | 0,326 (12,42) | 1,408 | 0,145–0,953 | 0,318 |
| RE | 3,0573 | 2,8531 | 0,2043 | 0,1942 | 0,0010 | 0,0082 | 0,0005 | 0,2038 | 0,188 | 0,194 | 0,260 (12,42) | 1,208 | 0,210–0,837 | 0,239 |
| RF | 3,0578 | 2,8488 | 0,2089 | 0,1986 | 0,0007 | 0,0088 | 0,0004 | 0,2085 | 0,193 | 0,198 | 0,269 (12,42) | 1,235 | 0,196–0,868 | 0,244 |
| BBNP | 3,0603 | 2,8529 | 0,2074 | 0,1971 | 0,0012 | 0,0080 | 0,0006 | 0,2069 | 0,190 | 0,197 | 0,263 (12,42) | 1,210 | 0,205–0,831 | 0,241 |

Leituras sustentadas pelos números:

1. **A excursão é hidrostática.** 95 % de ΔP é a variação do termo de gravidade; a inércia temporal responde por
   4 % (0,008–0,015 bar), o atrito e o termo convectivo por menos de 0,5 %. O máximo (3,06 bar) é a coluna
   cheia de líquido e coincide com o BBN (3,06) e com o experimento (≈ 3,1). **Toda a discrepância está no
   mínimo**: 2,79–2,85 bar no PRIMS-F, 2,84 no BBN, ≈ 2,55 no experimento (lido da Fig. 10b).
2. **ΔP mede quanto líquido o blowdown retira do riser.** Vazio médio do riser no mínimo de pressão: 0,24–0,25
   (dissertação), 0,19 (Burr); ΔP = 0,51 bar exigiria ≈ 0,5 (0,51 bar / 0,967 bar de coluna cheia). O
   experimento esvazia cerca de metade do riser; os dois modelos, entre um quinto e um quarto.
3. **Por que a EOS isotérmica melhora o período e piora a amplitude.** São o mesmo efeito: o gás mais denso
   (K menor) expande menos volume por unidade de massa liberada e o blowdown é mais fraco (Fr máx. 1,41 → 1,21;
   pico de líquido −14 %); o riser fica mais cheio no selo, a pressão no selo é maior (o que reduz ΔP) e o
   intervalo selado seguinte precisa de mais massa por pascal (o que aumenta T).
4. **O que não explica a diferença para o experimento:** a discretização (efeitos de BDF2 e MUSCL em ΔP:
   +0,006 e +0,005 bar), a inércia (0,01 bar; o BBN, sem inércia, dá o mesmo ΔP), o atrito, a EOS (−0,06 bar,
   sinal contrário) e a transmissão conservativa da junção (salto de p ≤ 0,004 bar).
5. **Hipóteses que restam, com a evidência disponível:** (a) fechamento drift-flux de Bendiksen no blowdown —
   é comum ao BBN e ao PRIMS-F, e os dois dão o mesmo ΔP ≈ 0,2–0,26 bar: é o principal suspeito, mas não foi
   testado com outro fechamento (Chexal recusa a contracorrente inclinada, §5.5); (b) condições experimentais
   que o modelo não tem: a vazão de gás de entrada não é constante (Fig. 10a: Q_g0 oscila entre ≈ 0,2 e
   ≈ 0,5 L/s, com pico no blowdown, ≈ +12 % do gás do ciclo concentrado nessa etapa) e a pressão do separador
   oscila ≈ ± 0,07 bar (Fig. 10b), em fase com a descarga. Nenhuma das duas foi simulada (o contorno de
   entrada do PRIMS-F é de vazão mássica constante). **Classificação: causa caracterizada quanto ao mecanismo
   (líquido retirado no blowdown), origem (fechamento × contorno experimental) NOT_VERIFIED.**

### 5.3 Blowdown (P3.3)

- **Onde está o α máximo.** O maior vazio local do ciclo (0,33 com a EOS da dissertação, 0,26–0,28 com Burr)
  ocorre na **última célula do riser, ~4 s depois do selo**, durante a formação: é o gás remanescente do
  blowdown anterior expandindo ao sair pelo topo, não a frente de penetração. O Fr máximo (1,2–1,4, com
  α ≈ 0,08–0,11) ocorre na mesma célula. As rodadas 19–20 reportaram esses valores sem localizá-los.
- **Vazio atrás da frente de penetração.** Nos ciclos estabelecidos a frente nasce com α_B = 0,04–0,06 (o α
  transmitido pela junção, por ponto fixo) e chega ao topo com α_B ≈ 0,05 com Euler (N51 e N101, Roe e MUSCL),
  0,08–0,12 com BDF2 em N51 e **0,33–0,56 com BDF2 em N101**. A diferença é do integrador, não da física: o
  BDF2 não é monótono e acumula um pico de vazio atrás da descontinuidade rastreada (§4.4). Os valores que
  pararam as corridas N101 da rodada 21 (α_B = 0,52–0,55 com BDF2; 0,62 com BDF2 + MUSCL, nos dois primeiros
  blowdowns) são esse pico; era ele que levava a célula de saída além de α C₀ = 1 no passo de saída (§3.1). O
  BBN só mostra α na base e no nível (Fig. 20a–b: máximos 0,245 e 0,30), sem perfil para comparar.
- **Vazões de saída.** j_l na saída: 0,12–0,21 a 0,82–1,02 m/s (BBN, Fig. 20f: 0,18 a 0,88 m/s); j_g máximo
  0,24–0,32 m/s (BBN, Fig. 20e: 0,27 m/s). Com a EOS de Burr os dois intervalos coincidem com os do BBN
  (0,18–0,21 a 0,82–0,87 m/s; 0,24–0,25 m/s). **Não há refluxo na saída em nenhum caso.**
- **Hipóteses.** (1) Discretização: desloca o blowdown em ≤ 0,6 s e ΔP em ≤ 0,006 bar — sustentado como efeito
  pequeno. (2) EOS: efeito grande e explicado (§5.1–5.2) — sustentado. (3) Fechamento: suspeito principal da
  amplitude, não testado — não sustentado nem refutado. (4) Contorno de saída: sem refluxo, sem efeito —
  refutado como causa. (5) Condições experimentais (entrada de gás e separador oscilantes): documentadas na
  fonte, não simuladas. (6) Interações: nulas dentro da dispersão no DOE.

### 5.4 Sensibilidade às entradas publicadas no BBN (EXPLORATORY)

Corrida `P_BBNP_N51`: EOS de Burr, Euler/Roe, N51, Δt 0,0625 s, conjunto robusto, com os valores impressos no
BBN — D = 0,0525018 m, ρ_l = 1000 kg/m³, μ_l = 1,0·10⁻³, μ_g = 1,8·10⁻⁵ Pa s, T = 292,85 K (K = 84 047,95),
Q_l0 = 1,14·10⁻³ m³/s, ṁ_g0 = 2,90·10⁻⁴ kg/s — e estado estacionário próprio (`SS_BBNP_N51`), que reproduz o
do BBN: p_base 3,0176 (3,02) bar, α na base 0,0371 (0,0381), α no topo 0,0526 (0,0526), j_g no topo 0,0541
(0,0541) m/s, j_l 0,5261 (0,526) m/s. O líquido continua compressível e a rugosidade, a geometria e o
fechamento não mudam.

| | T (s) | ΔP base (bar) | x máx. (m) | formação / produção / penetração / blowdown (s) |
|---|---:|---:|---:|---|
| deck SS1 (caso E) | 77,19 | 0,2043 | 2,681 | 16,06 / 41,56 / 10,75 / 8,81 |
| parâmetros do BBN | 77,50 | 0,2074 | 2,718 | 16,12 / 41,75 / 10,75 / 8,87 |
| modelo BBN 2010 | 80,4 | 0,22 | 2,92 | 14,3 / 47,3 / 10,5 / 8,3 |

As diferenças de entrada entre o deck e o BBN valem **+0,31 s** no período: não explicam a distância ao modelo
publicado. Com a estimativa convergida (§4.5: 78,8 s, ou ≈ 79,1 s com as entradas do BBN), o PRIMS-F com a EOS
de Burr fica **1,3–1,6 s (≈ 2 %) abaixo do modelo BBN e ≈ 7,6 % abaixo do experimento** (85,6 s). O que resta
entre PRIMS-F e BBN são diferenças de modelo, não de dados: inércia, líquido compressível, oleoduto distribuído
(α do oleoduto não é constante), junção conservativa. O caso H em N51 (79,3 s) parece mais próximo do BBN
porque o BDF2 erra o período para cima nesse Δt; essa proximidade não deve ser lida como concordância.

### 5.5 Chexal em contracorrente inclinada e casos independentes (P3.4, P3.5)

**NOT_IMPLEMENTED nesta rodada**, por decisão de orçamento (o caminho crítico consumiu a campanha). Nenhuma
evidência nova: valem as conclusões das rodadas 15–21 (Chexal publicado preservado, guarda 1071, variantes
NEMOTO_PRINTED / NEMOTO_JF0 / CHEXAL_PUBLISHED intactas e na suíte de regressão). Casos independentes
(BBN, Nemoto, Malekzadeh) e mapas de estabilidade não foram executados; a corrida com os parâmetros do BBN
(§5.4) é a única extensão além do deck SS1.

## 6. Regressões

Binário final `prims_f_r22f`, reconstruído das fontes do commit `6bc0cc8`.

| Verificação | Resultado |
|---|---|
| Build release (`make`, gfortran 13.3.0, `-std=f2018 -Wall -Wextra`) | binário reconstruído do `HEAD` idêntico a `prims_f_r22f` |
| Testes unitários Fortran (`scripts/run_unit_tests.py`) | **36/36 PASS** (novo: `test_structured_gas_row`, 1010 verificações) |
| Caminho padrão, 20 s (`R0y_DEFAULT` × `R0_N51_dt0.125_T20`) | 8 arquivos + `run_status` idênticos bit a bit |
| Opções das rodadas 11–13: ASSEMBLED, COMPLEX_STEP, PIECEWISE, DELTA, PRESSURE, MEMO, NEWTON (cache), SPLIT, BDF2, PICARD, COUPLED+SPLIT | 11/11 idênticas bit a bit às corridas de referência |
| Bendiksen fixo (r14), DYNAMIC_BURR (r16), SUBCELL (r17), LIMITED (r18, 500 s) | 4/4 idênticas bit a bit |
| `R18_SS1_BASELINE`, N51, 130 s (`check_r18_baseline.sh`) | PASS, 9 saídas idênticas |
| Restart nativo, Euler (`check_restart.sh`) | PASS: 2 reinícios bit a bit, 2 recusas corretas |
| Restart com histórico BDF2 (`check_restart_bdf2.sh`), EOS da dissertação | PASS: 2 reinícios bit a bit (790 e 157 passos BDF2 depois), 2 recusas, leitura de arquivo Euler |
| Restart BDF2, EOS de Burr + `REMAP` + `STRUCTURED` + `ROBUST` | PASS: 2 reinícios bit a bit, 2 recusas, leitura de arquivo Euler |
| Restart Euler, `BURR_ISOTHERMAL_SS1_ROBUST`, atravessando 1 saída com `REMAP` | PASS: 9 saídas e checkpoint bit a bit (`global_balance.csv` difere só nas 3 colunas acumuladas, que nunca foram gravadas no restart) |
| DOE A e C, primeiros 19,9 s, `r22f` × corridas da R21 | idênticos bit a bit |
| DOE A–D completos (800 s), `r22d` × R21 | idênticos bit a bit (12–14 arquivos por caso) |
| Conservação global (`global_balance`) | resíduo por passo ≤ 10⁻¹³ kg; remapeamento de saída lançado na coluna de bookkeeping; livro-razão do monitor ≤ 3,3·10⁻¹⁰ kg em 800 s com `REMAP` (`r22f`) |
| Python / CLI / decks | todas as corridas por `run_preflight.sh` (deck efetivo lido pelo solver); suíte Python de `tests/` **não reexecutada** nesta rodada (NOT_VERIFIED) |
| Build debug (`make check_all`) | **não executado** nesta rodada (NOT_VERIFIED) |

O comportamento padrão é idêntico byte a byte: nenhuma das opções novas altera um caminho existente quando
desligada, e nenhuma entra na assinatura do restart (não mudam o estado nem o formato; a continuação só é bit a
bit quando a opção não muda no reinício).

## 7. Figuras

Em `validation/diagnostics/ss1_mesh_20261123/evidence/r22/fig/` (Matplotlib; campos 1D em s–t ou sobre a
geometria real do oleoduto e da catenária; nada é apresentado como CFD 3D):

| Arquivo | Conteúdo |
|---|---|
| `eos_density.png` | ρ_g(p) das duas EOS (e a isentrópica, só como referência) e coeficientes |
| `steady_states.png` | estacionários das duas EOS com os valores do BBN |
| `doe23_effects.png` | efeitos principais e interações do DOE 2³ para dez respostas |
| `doe23_pressure.png` | pressão na base do riser no último ciclo, oito casos, com BBN e experimento |
| `doe23_stages.png` | decomposição das quatro etapas, oito casos e BBN |
| `outlet_flows.png` | j_l e j_g na saída (A, E, H) com os intervalos do BBN |
| `spacetime_E.png`, `spacetime_A.png` | diagramas s–t de α, p, u_g, u_l |
| `fronts_inventories.png` | trajetórias das frentes e inventários de gás e líquido |
| `momentum_balance.png` | termos do balanço de momento do riser |
| `compression.png` | massa de gás do oleoduto × pressão no intervalo selado, com p V_g/K |
| `refinement.png` | período × Δt e × N (EOS de Burr) |
| `limiters.png` | período, excursão e α máx. por limitador |
| `bdf2_fallback.png` | fração de passos em Euler e localização dos recuos do BDF2 |
| `comparison.png` | período, excursão e comprimento alagado: experimento, BBN, PRIMS-F |
| `cycle_E.gif`, `cycle_E_frames.png`, `cycle_E_profiles.png` | um ciclo estabelecido do caso E sobre a geometria (holdup por célula, frentes rastreadas) |

Não gerados: mapas de estabilidade (P3.5 não executado); visualização PyVista (as figuras sobre a geometria
usam Matplotlib, como na rodada 19).

## 8. Pendências, em ordem de impacto

1. **Amplitude de pressão (0,2 contra 0,51 bar).** Testar o que hoje é só hipótese: (a) entrada de gás e
   pressão do separador variáveis no tempo, com as séries da Fig. 10 do BBN (exige contorno de entrada
   dependente do tempo, não existente); (b) fechamento alternativo no blowdown (bloqueado pela contracorrente
   inclinada de Chexal, P3.4).
2. **Derivada do limitador de positividade no Jacobiano** (dψ/dU): é o que impede `gas_residual_scale='FLUX'`
   e o que estaciona o Newton em células com salto de muitas ordens de grandeza no gás.
3. **Selo intermitente com BDF2 e Δt ≤ 0,015625 s** (9621 em 25,3 s: selo → desbloqueio → selo em três passos
   consecutivos; a configuração de ondas da junção é violada no estado aceito). Sem esse nível, o BDF2 tem só
   dois níveis temporais qualificados.
4. **Refluxo pela junção** (3621): o solver T1/H4/H7 exige λ₂, λ₃ > 0 no riser; sem isso o contorno
   `RESERVOIR` não pode ser qualificado de ponta a ponta.
5. **Ordem espacial:** N201 com a EOS de Burr (≈ 4× o custo de N101) para ter três níveis.
6. **Coluna U3 da célula da frente** e **auditoria quádrupla com MUSCL**: exigem leitura de restart no binário
   quádruplo.
7. **Líquido incompressível de Burr**, **P3.4** e **P3.5**: não iniciados.
8. **Disco:** o VHDX do WSL e o arquivo de paginação compartilham o C:; campanhas com mais de 4 corridas
   paralelas ou leitura de dezenas de GB derrubam o WSL. Compactar o VHDX (roteiro em
   `artifacts/disk-cleanup-v2-20261124/procedure/`, exige elevação) antes da próxima campanha longa.

## 9. Reprodução

```bash
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; D=$W/validation/diagnostics/ss1_mesh_20261123
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r22
cd $W && git checkout 6bc0cc8 && make -j3 FC=gfortran LIBS='-llapack -lblas'    # bin/prims_f == prims_f_r22f
FC=gfortran LIBS='-llapack -lblas' python3 scripts/run_unit_tests.py              # 36/36

# linha de base isotérmica (ponto E do DOE) e os demais pontos
export BIN=$W/bin/prims_f RUNS=$Q/runs DECKS=$Q/decks BASE=$D/baselines/fixtures/BEN_N51_dt0.125.nml
$D/baselines/run_baseline.sh BURR_ISOTHERMAL_SS1_BASELINE D8_E_N51 86000 time_dim=800.0 dt_max_s=0.0625 \
  global_balance=.true. "restart_write='LAST'" checkpoint_interval_s=20.0 \
  "initial_u_file='$D/baselines/fixtures/U_ISO_N51_dp250.txt'"
#   F: + "time_scheme='BDF2'" "bdf2_admissibility='HISTORY'"      G: + "spatial_reconstruction='MUSCL'" "muscl_limiter='VANLEER'"
#   A–D: baseline R21_SS1_BASELINE, sem initial_u_file (o deck aponta para o estado barotrópico)
#   conjunto robusto: R22_SS1_ROBUST / BURR_ISOTHERMAL_SS1_ROBUST

# análises, tabelas e figuras
python3 $D/r22_doe23.py $Q/analysis/doe23.json A:$Q/runs/D8_A_N51 ... H:$Q/runs/D8_H_N51
python3 $D/r22_physics.py $Q/runs/D8_E_N51 $Q/analysis/phys_E.json 84162.75      # K = R T (117649.0 para A–D)
python3 $D/r22_eos_audit.py $Q/runs/SS_ISO_N51 $Q/analysis/eos_audit_SS_ISO_N51.json
PRIMS_SGR_DUMP=dump.txt ./test_structured_gas_row && python3 $D/r22_eigen_reference.py dump.txt eigen_reference.json
python3 $D/r22_figures.py $Q/fig $Q/analysis $Q/figruns $RES/r13/runs/SS_BEN_N51 $Q/runs/SS_ISO_N51
```

Fixtures das falhas (restart nativo, segundos de execução): `r21/runs/DOE_B_N101/restart.dat` (3133),
`r21/runs/TR_B_N51_dt0.125/restart.dat` (9623), `r22/runs/XD_N101_FIX/restart_step916.dat` (6204),
decks `r21/decks/TR_{A,B}_N51_dt0.015625*.nml` (6200, desde t = 0).

## 10. Referências consultadas nesta rodada

- Baliño, J. L.; Burr, K. P.; Nemoto, R. H. (2010). *Modeling and simulation of severe slugging in air–water
  pipeline–riser systems*. Int. J. Multiphase Flow 36, 643–660: §2 (Eqs. 1–42: modelo, EOS isotérmica Eq. 19,
  Bendiksen Eqs. 32–36, junção Eqs. 39–41), Tabela 1, Tabela 3 (caso 2), §7 (parâmetros, estacionário, etapas),
  Figs. 9, 10, 17, 19, 20.
- Dissertação (Leonardo): Tabelas 6.1 e 6.2 (p. 106–107).
- Burr, K. P., *Modelagem unidimensional de sistema oleoduto–riser* (auditoria da rodada 21, §2, mantida).
- Flåtten & Munkejord (2006), Evje & Flåtten (2007), Chexal et al. (1992), Malekzadeh et al. (2012),
  Nemoto (2008): não relidos nesta rodada (valem as leituras das rodadas 15–21). Montgomery (2002) e
  Ozaki & Hibiki (2015) não estão na máquina.
