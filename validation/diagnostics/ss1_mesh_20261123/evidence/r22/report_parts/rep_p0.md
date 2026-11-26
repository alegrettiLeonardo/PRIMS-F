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

@EOS_AUDIT_TABLE@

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

@STEADY_TABLE@

O estado estacionário isotérmico reproduz o estado estacionário publicado no BBN dentro das diferenças de
entrada (ṁ_g −1,0 %, Q_l +0,8 %): é a evidência mais direta de que `BURR_ISOTHERMAL` é a referência correta
para comparar com o BBN. Igualdade exata não é esperada (líquido compressível, inércia, junção conservativa).
