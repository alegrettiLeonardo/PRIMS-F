# PRIMS-F — Rodada 9: limite assintótico do Chexal, junção H4/H7, MUSCL isolado e SS1

Rodada de 24/11/2026, máquina `BRJGSD461043` (WSL `weg-linux`). Branch
`implementation/ss1-mesh-muscl-countercurrent-20261123`, worktree `~/Documentos/PRIMS-F-ss1-mesh-20261123`
(HEAD inicial `addb107`). Sem push, MR ou merge; `main` (`f3717dd`) e PR #5 intocados. Evidência bruta:
`~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r9/` (`RES/r9`); cópias leves em
[validation/diagnostics/ss1_mesh_20261123/evidence/r9/](../validation/diagnostics/ss1_mesh_20261123/evidence/r9/).

**Não mudou:** EOS, propriedades, geometria, fechamentos estratificado/CHEXAL_1992 (equações), contornos,
critérios de recusa, `tol_res = 1e-10`, tolerância da face; T2/Bhagwat/T1/LIQUID_BRIDGE por default.

**Mudou:**
1. Opção nova `junction_seal_alpha0 = 'DIRECT' | 'ASYMPTOTIC'` (default DIRECT, byte-idêntico) e
   `junction_seal_alpha0_threshold` (1e-10, intervalo [1e-14, 1e-8]). Só a curva cinemática do selo é
   afetada. Validada no `main` e escrita no contrato só quando ativa.
2. Diagnósticos só escritos: `junction_seal_inner_last`, `junction_seal_gscan_z`,
   `junction_seal_gscan_qstart`. No `main`, os drivers `PRIMS_POINT_STATE_*`, `PRIMS_GSCAN_Z0/Z1/QSTART` e
   o estado interno na raiz no g(z).
3. Ferramentas: `chexal_alpha_scan.f90`, `chexal_asymptotic_check.py`, `alpha0_fixture_tests.sh`,
   `muscl_prototype.py` e mapas espaço–tempo em `plot_temporal_pyvista.py`.

## Resumo executivo

| Item | Status | Resultado |
|---|---|---|
| P0.1 limites Chexal α → 0 | **PASS (matemático)**; validade experimental NOT_VERIFIED | Na implementação: C₀ = O(α^0,45) (ramo vertical, Eq. 3-7) combinado com O(α^0,6) (horizontal, Eq. 3-19/3-18) pelo peso fr = (90 − θ_v)/90; V_gj → V_gj0; u_g → V_gj0; **G_g = U₂V_gj0 + O(U₂ α^q) = U₂V_gj0 + o(U₂)**; F_g é C¹ e não C²; λ₂ → u_g real (hiperbólico). Implementação = referência mpmath de 60 dígitos (C₀ ≤ 1e-12, V_gj ≤ 1e-16). O status 53 é o **teste de consistência da derivada por diferenças**: a tolerância ∝ \|∂f/∂α\| ~ α^q cai, o ruído ~ εV_gj/h' não; taxa de falha de até 2,8 % para α ∈ [1e-17, 1e-12], zero para α ≥ 1e-11 |
| P0.2 avaliação assintótica na junção | **PASS (fixtures)**; campanha PARCIAL (N201 passa os 32,12 s e para em 32,72 s por 9323, o mesmo teste de derivada na matriz de Roe) | Com `ASYMPTOTIC`, nenhuma falha interna em z = 0 (antes 2/4 e 1/6). Faces 1625/1627 → 0. Newton de N201 sem 3625. Continuidade com DIRECT ≤ 4,2e-13 onde ambos funcionam. G_g* = 0 em H7 preservado |
| P0.3 salto de 5,5 Pa em H4 | **mecanismo PASS; correção NOT_VERIFIED** | A raiz H4 é **única** (multipartida: \|Δg\| ≤ 2e-14). O 2×2 interno é bem condicionado (σ_min ≈ 1,1, cond ≈ 1,3, convergido < 1e-14). O salto separa exatamente **Re_g = 2300** na célula do duto: fim da interpolação laminar → turbulenta de Fanning (só C⁰). A curva acústica **linearizada** ao longo de r₁(U_L) herda o salto de A(U_L): ΔF₃* = 1,9e-5 relativo |
| P0.4 reformulação δρ/δp | **BLOCKED (não integrada)** | Integração exige mudar a API de estado de todas as avaliações; não feita nesta rodada |
| P1.1 MUSCL | **PASS em protótipo isolado**; SS1 BLOCKED pelo gate | Ordem 2,03–2,07 (van Leer/MC) × 1,00 (FO); conservação ≤ 1e-13; estado uniforme exato; repouso hidrostático na catenária só com reconstrução hidrostática (4e-14; MP pontual O(h²) no interior e **O(1) nas paredes**); choque: ρ > 0, aumento de VT ≤ 0,25 %; Newton 16–37 iterações × 4–6 |
| P1.2 SS1 (Roe + ASYMPTOTIC) | **limitações identificadas**; eventos após o 1º SEAL NOT_VERIFIED | N101: SEAL 28,34 → PEN 36,17 → BLOW 58,10 → SEAL 64,65 s (= DIRECT a 2 ms); T = 36,31 s e Δp_base = 40,42 kPa num só intervalo de partida. Términos: N51 no salto H4 (P0.3), N101 em CHEXAL_DOMAIN (P1.3), N201 em 9323 |
| P1.3 contracorrente inclinada | **BLOCKED** | Sem dado primário novo (rodadas 7–8) |
| P2 | **NOT_VERIFIED** | |
| Visualização | **PASS** | Mapas espaço–tempo p(s,t) e α_g(s,t) (PyVista e Matplotlib), séries, 3-D (rodada 8) |
| Regressões | **PASS** | Fortran 31/31, Python 123, CLI 8/8; default byte-idêntico ao `cf746ef` |

---

## 1. P0.1 — Chexal (como implementado) no limite α_g → 0⁺

### 1.1 Expressões efetivamente implementadas

Fonte: `module_chexal_1992.f90`, sub-rotinas `component`, `evaluate`, `source_coordinates`.

- **Ângulo.** θ_v = 90 − \|θ\|·180/π, desvio da **vertical**. O θ do PRIMS-F é medido da horizontal.
  Na base do riser, θ = 0,59°, logo θ_v = 89,4° e fr = (90 − θ_v)/90 ≈ 0,0066.
- **Escoamento ascendente cocorrente** (f_l, f_g ≥ 0), por componente:
  - L = 1,15 α^0,45 no vertical (Eq. 3-7); 1,125 α^0,6 no horizontal (Eq. 3-19); L ≤ 1;
  - K₀ = b₁ + (1 − b₁)(ρ_g/ρ_l)^0,25 e r = (1 + 1,57 ρ_g/ρ_l)/(1 − b₁), com b₁ = logística(Re/60 000) ≤ 0,8;
  - C₀ = L/(K₀ + (1 − K₀)α^r) (Eq. 3-4a); no horizontal, × (1 + α^0,05(1 − α)²) (Eq. 3-18);
  - V_gj = v₀ (1 − α)^{b₁}, com v₀ = 1,41[(ρ_l − ρ_g)σg/ρ_l²]^{1/4} C₂C₃C₄ (Eq. 3-23/24/25).
- **Mistura:** C₀ = fr·C₀,v + (1 − fr)·C₀,h e V_gj = fr·V_v + (1 − fr)·V_h (Eq. 3-2/3-21).
- **Resíduo** f = α(C₀ j + V_gj) − j_g; u_g = C₀ j + V_gj.

### 1.2 Limites e expansões

Hipóteses:
- par cocorrente ascendente (f_g ≥ 0), θ > 0 fixo;
- ρ_l, ρ_g, j limitados e independentes de α;
- r > 1 (b₁ ≤ 0,8 ⇒ r ≥ 5(1 + 1,57ρ_g/ρ_l) > 1);
- domínio ar–água qualificado do código (ρ_g/ρ_l ≤ 8,1e-3; D ∈ [0,010; 0,305] m).

| Grandeza | Limite e termo dominante |
|---|---|
| C₀ | → 0. C₀ = (fr·1,15/K₀,v) α^0,45 + ((1 − fr)·1,125/K₀,h) α^0,6 (1 + α^0,05) + O(α^{0,45+r}). Como α → 0, α^0,45 domina; na base do riser fr é pequeno, então em [1e-14, 1e-6] o expoente efetivo medido é 0,55–0,59 |
| V_gj | → V_gj0 = fr v₀,v + (1 − fr) v₀,h, com V_gj = V_gj0 − b₁ V_gj0 α + O(α²) |
| u_g | → V_gj0 + O(α^0,45) (Hölder; du_g/dα ~ α^-0,55 → ∞) |
| G_g = U₂u_g | **= U₂ V_gj0 + O(U₂ α^0,45) = U₂V_gj0 + o(U₂)**, sob as hipóteses acima |
| F_g = αρ_g u_g | C¹ em α (dF_g/dα → ρ_g V_gj0); d²F_g/dα² ~ α^-0,55: **não C²** |
| A(U) e λ₂ | λ₂ → u_g0 (real, separado das acústicas): **hiperbólico até 1e-18**; r₂, ∇α e ∇p têm limite finito |
| Campo da curva cinemática ϕ = (∇p·r₂, r₂,₃)/(∇α·r₂) (dw/dz = 2zϕ) | → ϕ₀ com ϕ − ϕ₀ = O(α^q), q ≈ 0,55–0,59 medido |

**Não universal.** Os limites valem para o ramo ascendente cocorrente. Não valem para f_g < 0 (L = 1,05
α^0,25, Eq. 3-8, e C₀ alternativo Eq. 3-4b), para o ramo horizontal puro nem para o contracorrente vertical
(C₃ de Eq. 3-41). **Validade experimental:** o limite é propriedade da fórmula, não de dados medidos em
α → 0. NOT_VERIFIED.

### 1.3 Verificação independente

`chexal_alpha_scan.f90` percorre α ∈ [1e-18, 1e-1] (4 pontos por década) em (p, U₃) fixos, nos estados
reais do riser na junção (H7 de N201 e N101, H4 de N51); `chexal_asymptotic_check.py` compara com a
transcrição mpmath (60 dígitos) já existente (`scripts/generate_chexal_reference.py`), com a mistura de
Eq. 3-2/3-21.

| Verificação (estado N201 H7) | Resultado |
|---|---|
| C₀ solver × mpmath | ≤ 7,8e-13 relativo (máximo 4,6e-7 num ponto isolado) |
| V_gj solver × mpmath | ≤ 3,5e-16 |
| G_g/U₂ → u_g0 | 0,644841 (adim.) = 0,34177 m/s = V_gj0 (mpmath) |
| Expoentes em [1e-14, 1e-6] | C₀: 0,586; u_g − u_g0: 0,587; ϕ − ϕ₀: 0,587 (N51: 0,547) |
| ∂f/∂α do solver × mpmath (exato) | 6e-13 em α = 0,1; 1e-9 em 1e-6; 1,7e-5 em 1e-12; 4,2e-4 em 1e-15; 5,7e-3 em 1e-18 |
| Hiperbolicidade | λ reais em todo o intervalo; λ₂ → u_g |

### 1.4 O status 53

- `chexal_derivatives_si` (`module_closure_law.f90`) faz diferenças de 4ª ordem.
  - Para a componente α: h = ε^{1/5}·α (passo relativo 7,4e-4).
  - Aceita se \|D_h − D_{h/2}\| ≤ 2e-6·max(\|∂f/∂α\|, \|f₀\|/α, 1e-9), reduzindo h até 16 vezes.
- **Escalas:**
  - perto da raiz, \|∂f/∂α\| ∝ α^q → 0;
  - o ruído de arredondamento de D_h ~ ε·V_gj/h' é constante em α, porque f é diferença de termos de
    ordem αV_gj.
  - A tolerância cai mais rápido que o ruído.
- **Taxa de falha medida** (80 estados perturbados em 1e-12 × 4 α/década, `RES/r9/p01`):

  | década | 1e-17 | 1e-16 | 1e-15 | 1e-14 | 1e-13 | 1e-12 | ≥ 1e-11 |
  |---|---|---|---|---|---|---|---|
  | falhas/320 | 1 | 2 | 9 | 7 | 7 | 1 | 0 |

- **É uma limitação do diagnóstico numérico, não uma recusa constitutiva.** A derivada exata existe e é
  finita (§1.3).

**Gate P0.1: PASS (matemático).** Limites derivados da implementação, domínio explicitado e verificação
independente. Validade experimental: NOT_VERIFIED.

## 2. P0.2 — Avaliação assintótica na junção (opt-in)

### 2.1 Formulação

- Na curva cinemática do selo (modo de passos fixos, `t1s_fieldz`), para α = z² < α* (padrão 1e-10) o
  campo ϕ é avaliado em (w, α*) em vez de (w, α). O fator 2z fica exato.
- **Erro integrado** sobre [0, α*] ≤ α*·\|ϕ(α*) − ϕ₀\|. Nos estados medidos, \|ϕ(1e-10) − ϕ₀\| ≈ 2e-5
  relativo, logo ~1e-18 em p: abaixo do ulp.
- Acima de α* cada avaliação do campo é idêntica; com 'DIRECT' o binário é bit a bit igual ao `cf746ef`.
  - O estágio G0 (z = 0) integra a curva até α = 0 sempre que g(z_c) < 0, inclusive em H4.
  - Por isso, com 'ASYMPTOTIC' a trajetória **não** é bit a bit idêntica em H4: SS1 N51 em 0–20 s difere
    em |Δp_in| ≤ 2,9e-10 Pa (1e-15 relativo).
  - A primeira diferença aparece em 0,807 s, no 13º algarismo de G_g*. É nível de arredondamento.
- **Preservado por construção:**
  - G_g* = 0 em H7 (extremo z = 0 puramente líquido, sem fechamento);
  - a frente móvel e Rankine–Hugoniot (mesmas equações);
  - o Jacobiano implícito (diferencia o mesmo mapa RK4 discreto).
- α* = 1e-10 está uma década acima da última falha observada (1e-12). A opção não remove recusas
  constitutivas (domínio, CCFL, contracorrente): só substitui avaliações de campo em α < α*.

### 2.2 Testes em estados congelados (`alpha0_fixture_tests.sh`, `RES/r9/p02`)

| Fixture | DIRECT | ASYMPTOTIC |
|---|---|---|
| N201, 32,12 s (H7) | z = 0 falha em 2/4 pares; faces 1625 em 2/4; Newton: 3625 no 1º passo; busca linear 1625/1627 | z = 0: 0/4; faces 0/4 com status ≠ 0; Newton fica em H7 (norma 1,8e-10, piso H7); busca linear só status 0 |
| N101 Δt 0,25, 35,30 s (H7) | 1627 em 1/6; busca linear 1625/1627 | tudo status 0; norma 1,1–1,9e-10 (piso H7) |
| N51, 53,98 s (H4) | igual (α nunca < α*) | igual |
| Continuidade DIRECT × ASYMPTOTIC (todas as faces e o segmento de 2001 pontos onde ambos funcionam) | — | máx. \|ΔF\|/\|F\| = 4,2e-13 (N201); 0 (N101, N51) |

**Gate P0.2: PASS nas fixtures.** Falhas comprovadamente numéricas eliminadas, sem remover recusas e com
continuidade de 4e-13. O efeito em campanhas está em §5.

## 3. P0.3 — O salto de 5,5 Pa em H4

Fixture `P250_N51` (53,98 s), duas famílias:
- 41 estados interpolados entre os iterados A e B de Newton;
- 40 perturbações aleatórias de A (1e-13 a 1e-10).

Em cada uma: a face completa, o estado interno na raiz (`junction_seal_inner_last`), g(z) fino e os
primitivos das células da junção (`RES/r9/p03`).

| Evidência | Resultado |
|---|---|
| Duas raízes observadas | A: z = 0,4837894860, p_L* = 2,9172638, F₃* = 1057,69799; B: z = 0,4838862697, p_L* = 2,9173181, F₃* = 1057,71763 (adim.) |
| Subproblema interno na raiz | convergido (< 1e-14, caminho 1); σ_min = 1,107 / 1,095; σ_max = 1,440 / 1,437; cond ≈ 1,3 |
| g(z) fino (\[0,4830; 0,4845\], 201 pontos) | uma única raiz simples por estado; as curvas de A e B estão **deslocadas** ~1e-5 |
| Mesmo estado, mesmo z, partidas q_A e q_B | \|g_A − g_B\| ≤ 2,2e-14: **solução interna única** |
| Separação | raiz A ⇔ u_g(duto, célula 53) ≤ 0,92020060622227 (adim.); raiz B ⇔ ≥ 0,92020060622354 |
| Reynolds do gás no duto (D_g hidráulico estratificado) | **Re_g = 2300,0000000** (2299,9999999 → A; 2300,0000003 → B) |

**Mecanismo.**
- O fator de Fanning do fechamento estratificado interpola laminar → turbulento em 2000–2300 e é só C⁰
  em Re = 2300.
- A derivada de A(U_L) salta ali, e o autovetor r₁(U_L) também.
- A curva acústica da face T1 é **linearizada ao longo de r₁(U_L)** (`t1s_curvep`). U_L* e o fluxo
  saltam: ΔF₃* = 0,0196 adim. = 1,9e-5 relativo ≈ 5,5 Pa.
- Não é multiplicidade de raízes nem mau condicionamento: é a quina C⁰ do fechamento propagada pela
  linearização.
- **Correção não feita:**
  - Tornar o atrito C¹ muda a física (vedado).
  - Uma curva acústica integral que detecte a troca (contínua nos dados quando a troca é transversal)
    é a correção natural. O código já registra que a curva integral de estágios fixos é descontínua nessa
    troca. Fica como recomendação.
- **Gate P0.3: mecanismo PASS; correção NOT_VERIFIED.**

## 4. P1.1 — MUSCL implícito em protótipo isolado

Protótipo independente [muscl_prototype.py](../validation/diagnostics/ss1_mesh_20261123/muscl_prototype.py)
(`RES/r9/p11`).
- Euler barotrópico com gravidade e atrito em s com z(s).
- Euler implícito; Newton com o Jacobiano do resíduo completo (estêncil de 5 pontos).
- Fluxo Rusanov.
- Esquemas:
  - **FO** (1ª ordem, fonte pontual);
  - **MP** (MUSCL nos primitivos (ρ, u), limitador minmod / van Leer / MC);
  - **MHR** (MUSCL com reconstrução hidrostática: limitada em h = c² ln ρ + g z; fonte
    S = c²(ρ̂_{i+1/2} − ρ̂_{i−1/2})/Δs, do tipo Audusse et al. 2004).

| Teste | FO | MP (van Leer) | MP (MC) | MHR |
|---|---|---|---|---|
| T1 estado uniforme (max\|R\|) | 0 | 0 | — | 0 |
| T2 conservação (20 passos implícitos, periódico) | 2e-16 | 1,4e-13 | — | — |
| T3 ordem (estacionário manufaturado, N 25→400) | **1,00** | **2,03–2,07** | **2,03** | — |
| T4 repouso hidrostático na catenária: interior | O(h): 1,9e-2 → 3,4e-3 | O(h²): 7,6e-3 → 2,1e-4 | — | **≤ 4,4e-14** |
| T4 células de parede | O(1) (≈ 0,16) | O(1) (≈ 0,24) | — | ≤ 4,4e-14 |
| T5 tubo de choque (ρ 2\|1, CFL ≈ 2): ρ_min / VT máx / Newton por passo | 1,0 / 1,000 / 4–6 | 1,0 / 1,0025 / 8–17 (minmod 5–37) | — | — |

Leitura:
- A 2ª ordem só é obtida em regiões suaves, com conservação e estado uniforme exatos.
- Na catenária, **só a reconstrução hidrostática preserva o equilíbrio**. A fonte pontual com contorno
  de parede espelhado tem resíduo O(1) nas paredes: é requisito para qualquer MUSCL no PRIMS-F.
- Os limitadores multiplicam o custo do Newton por 3 a 8 (não diferenciabilidade).
- **NOT_VERIFIED (por desenho do gate):** sistema bifásico, T1/H4/H7, α ≈ 0 e SS1. O caminho
  implícito do PRIMS-F continua recusando `use_muscl`.

**Gate P1.1: protótipo PASS; integração e SS1 BLOCKED** (P0.3 e P0.4 abertos).

## 5. P1.2 — SS1 com `ASYMPTOTIC` (Roe)

Campanhas `ASY_P250_N51/N101/N201`:
- mesmo estado inicial das rodadas 7–8 (equilíbrio discreto + 250 Pa);
- Δt_max 0,125 s;
- binário `prims_f_r9_campaign` = final (`73685157…`).
Eventos por passo aceito e SEAL refinado pela extrapolação de G_g* (`RES/r9/viz/series_asym/events.csv`).

| Malha | SEAL (refinado) | PEN | BLOW | 2º SEAL (refinado) | Término | Rodada 8 (DIRECT) |
|---|---|---|---|---|---|---|
| 51 | 28,705 | 35,497 | — | — | 53,977 s: Newton; o salto H4 em Re_g = 2300 (§3) | 53,977 s, mesmo modo; PEN 35,557 |
| 101 | 28,337 | 36,173 | 58,103 | 64,649 | 65,013 s: 1071 CHEXAL_DOMAIN, célula 184 (contracorrente inclinada, §6) | 64,647 / 65,012 s; mesmo modo |
| 201 | 28,162 | — | — | — | **32,72 s**: PREPARE_DISSIPATION 9323 | 32,12 s: 3625 na face (H7, z = 0); **superado** |

- **O único intervalo SEAL→SEAL (N101)** é T = 36,31 s (refinado), Δp_base = 40,42 kPa, Δp_in = 40,18 kPa;
  em DIRECT, 36,31 s e 40,42 kPa.
  - Os eventos concordam a ≤ 0,05 s no passo e a 2 ms no refinado.
  - É o primeiro intervalo da partida, não um ciclo-limite.
- **Novo modo em N201 (9323 = 8000 + 1323):**
  - `face_pair` → `istat = 1200 + ic` (fluxo Roe) → matriz de Roe por quadratura de caminho →
    `status = 100 + code` (Jacobiano `DFduj` num nó de Gauss) → code 23 = 10 + CLOSURE_DERIVATIVE.
  - É o **mesmo mecanismo do §1.4** (teste por diferenças em α → 0), agora numa face Roe do riser (H7,
    α ≈ 1e-12 a 1e-15), fora da curva cinemática coberta pela opção.
  - ~~Não se reproduz no estado congelado (o checkpoint de 32,72 s passa nas 401 faces): a recuperação do
    caminho de Roe usa os palpites de velocidade do solver (`ul_prev/ug_prev`), e o ruído muda.~~
    **Retirado na rodada 10:**
    - a varredura usou o estado t = 0, por um defeito de `make_deck.py` em decks re-derivados;
    - no checkpoint real, a face 204 falha com 1323;
    - ver [PRIMSF_CHEXAL_ROE_FANNING_H7_QUALIFICATION.md](PRIMSF_CHEXAL_ROE_FANNING_H7_QUALIFICATION.md)
      §3.1 e §11.
  - Próximo passo: tratamento de α < α* também na matriz de dissipação. Isso altera a dissipação numérica
    em O(α*^q) e exige qualificação própria.
- **Convergência dos eventos:** só o 1º SEAL (rodada 8) está convergido em h e Δt. PEN existe em N51 e
  N101 (35,50 e 36,17 s); BLOW e o 2º SEAL só em N101. **NOT_VERIFIED.**
- Os modos superiores (rodada 8, §2) seguem ativos nas malhas finas.

**Gate P1.2: limitações identificadas.**
- N51: o salto H4 (P0.3).
- N201: o teste de derivada na matriz de Roe em α → 0.
- N101: a recusa de contracorrente inclinada (P1.3).
- Nenhuma foi mascarada.

## 6. P0.4, P1.3, P2

- **P0.4 BLOCKED.**
  - O piso continua visível nas fixtures H7 com `ASYMPTOTIC` (norma 1,1–1,9e-10 ≈ `tol_res`), agora sem
    falhas de face: é o fator restante.
  - A integração exige que `point_state`/`compute_primitive_variables` aceitem p (ou δρ) sem reconstruir
    U₁ (rodada 8, §5).
  - Não foi implementada; o protótipo da rodada 7 continua sendo a evidência.
- **P1.3 BLOCKED:** sem fonte primária nova acessível (rodadas 7–8: Ghiaasiaan et al. 1995, D = 19 mm;
  Bhagwat & Ghajar 2014 inacessível). Restrição Chexal mantida.
- **P2 NOT_VERIFIED:** sem ciclos repetidos. Definição registrada: Δp na base do riser.

## 7. Visualização

`plot_temporal_pyvista.py --spacetime LABEL=RUN` (`RES/r9/viz/spacetime`):
- mapas p(s,t) e α_g(s,t) dos snapshots calculados (`fields.csv`), constantes por célula;
- em PyVista (`StructuredGrid` no plano (s, t)) e em Matplotlib;
- junção, eventos SEAL/PEN/BLOW e último snapshot válido marcados;
- N51 (0–45 s) e N101 (0–65,01 s).

Campanhas ASYMPTOTIC (`RES/r9/viz/series_asym`):
- séries comparativas ASY N51/N101/N201 × DIRECT N101: pressões (entrada e base), G_g*, G_l*, α_out,
  M_g, M_l, configuração H4/H7, eventos;
- mapas espaço–tempo de ASY N101 (0–65,01 s) e N201 (0–32,72 s).
3-D, GIF e MP4: rodada 8 (`evidence/r8/viz`).

Todas as figuras declaram:
- unidades;
- exageros (raio e escala vertical no 3-D);
- último instante válido;
- proveniência (`fields.csv`, `monitor.csv`, `junction_transmission.csv`);
- que o modelo é 1-D (nenhum campo 3-D inventado).

## 8. Regressões

| Verificação | Resultado |
|---|---|
| Builds release / `check_all` | OK (`73685157…` / `28825c72…`); o binário final é idêntico ao das campanhas |
| `make test` | **31/31** (T1, LIQUID_BRIDGE, RH da frente, Jacobianos H4/H7, Chexal, estacionário) |
| Python | **123 OK** |
| CLI | **8/8** (T2/Bhagwat/Chexal default, contrato, telemetria, inventário) |
| Default × `cf746ef` (SS1 N51, Δt 0,125, 0–20 s) | **byte-idêntico**: `monitor`, `conservation`, `fields`, `boundary_conditions`, `junction_transmission`, `momentum_ledger`, `checkpoint`, `rejected_proposals`, `steps` 1–12, contrato (exceto `input_file`) |
| `ASYMPTOTIC` × `DIRECT` (mesmo caso) | difere em nível de arredondamento (\|Δp_in\| ≤ 2,9e-10 Pa); contrato registra `junction_seal_alpha0=ASYMPTOTIC`, limiar 1e-10 |
| Conservação | balanços dos monitores nas campanhas (`evidence/r9/runs/*/monitor.csv.gz`); MUSCL ≤ 1,4e-13 |

## 9. Matriz de status

| Item | Status |
|---|---|
| P0.1 limites C₀, V_gj, u_g, G_g, regularidade, autovalores (implementação) | **PASS** (matemático) |
| P0.1 G_g = U₂V_gj0 + o(U₂) | **PASS** (ramo cocorrente ascendente) |
| P0.1 validade experimental do limite | **NOT_VERIFIED** |
| P0.1 mecanismo do status 53 | **PASS** (teste por diferenças, taxa medida) |
| P0.2 `ASYMPTOTIC` nas fixtures (1625/1627 eliminados, continuidade 4e-13) | **PASS** |
| P0.2 campanha N201 | **PARCIAL**: falha 3625 superada; novo 9323 (mesmo mecanismo na matriz de Roe) |
| P0.3 mecanismo do salto H4 (Re_g = 2300 × curva acústica linearizada) | **PASS** |
| P0.3 correção | **NOT_VERIFIED** |
| P0.4 reformulação δρ/δp integrada | **BLOCKED** |
| P1.1 MUSCL protótipo isolado (ordem 2, conservação, equilíbrio com HR, choque) | **PASS** |
| P1.1 MUSCL no PRIMS-F / SS1 | **BLOCKED** (gates) |
| P1.2 1º SEAL convergido (rodada 8) | **PASS** |
| P1.2 PEN, BLOW, T, Δp | **NOT_VERIFIED** (um intervalo, N101) |
| P1.3 | **BLOCKED** |
| P2 | **NOT_VERIFIED** |
| Visualização | **PASS** |
| Regressões | **PASS** |

## 10. Commits, binários e comandos

- Binários em `RES/bin/`: `prims_f_r9_campaign` = `prims_f_r9_final` (SHA-256 `73685157…`).
- Ferramentas offline: `RES/tools/chexal_alpha_scan`.
- Commits locais (sem push):
  - `dc4829c`: opção `junction_seal_alpha0`, diagnósticos e ferramentas;
  - `b9971e4`: relatório, handoff e evidência;
  - HEAD: registro de hashes.

```bash
D=validation/diagnostics/ss1_mesh_20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123
# P0.1
bash validation/diagnostics/t1_seal_jac_20261122/build.sh $D/chexal_alpha_scan.f90 $RES/tools/chexal_alpha_scan
PRIMS_PROBE_CLOSURE_RISER=5 PRIMS_JUNCTION_TRANSMISSION=T1 PRIMS_JUNCTION_SEAL=LIQUID_BRIDGE \
  $RES/tools/chexal_alpha_scan $RES/fixtures/P250_N51_fail states.txt scan.csv
python3 $D/chexal_asymptotic_check.py scan.csv out.json N201
# P0.2 (fixtures DIRECT x ASYMPTOTIC)
bash $D/alpha0_fixture_tests.sh
# P0.3 (g(z) fino, multipartida, primitivos)
PRIMS_GSCAN_Z0=0.48375 PRIMS_GSCAN_Z1=0.48395 PRIMS_GSCAN_QSTART="q1 q2" PRIMS_GSCAN_IN=pairs PRIMS_GSCAN_OUT=g.csv bin/prims_f probe.nml
PRIMS_POINT_STATE_IN=ps_in.txt PRIMS_POINT_STATE_OUT=ps_out.csv bin/prims_f probe.nml
# P1.1
python3 -I $D/muscl_prototype.py muscl.json
# P1.2
$D/run_case.sh ASY_P250_N101 21600 nodes=101 n_riser=101 initial_u_file="'U_N101_dp250.txt'" time_dim=130.0 "junction_seal_alpha0='ASYMPTOTIC'"
# visualização
PYTHONPATH=$RES/pylib python3 $D/plot_temporal_pyvista.py OUT --series A=RUN ... --spacetime A=RUN --anim A=RUN
```
