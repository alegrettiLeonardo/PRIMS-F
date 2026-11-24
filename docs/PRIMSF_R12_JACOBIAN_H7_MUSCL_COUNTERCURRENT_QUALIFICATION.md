# PRIMS-F — Rodada 12: Jacobiano global, resíduo lagged × completo, Δt = 0,5 s, H7, PIECEWISE, MUSCL e contracorrente

> **Errata (rodada 13):** (1) `u1_storage='DELTA'` é armazenamento compensado de U₁, não um 'incremento δρ'; o *two-sum* é exato só na soma com a palavra alta; o checkpoint não gravava a palavra baixa. (2) A extrapolação indicativa do §8.4 (27,4 s; 38,3 s; 43,5 kPa) ficou alta; ver [rodada 13](PRIMSF_R13_FULL_NEWTON_BDF2_MECHANISTIC_COUNTERCURRENT.md), §2.1 e §9.1.

Rodada de 23–24/11/2026 — máquina `BRJGSD461043` (WSL `weg-linux`).

- **Branch:** `implementation/ss1-mesh-muscl-countercurrent-20261123`; HEAD inicial `41f6776` (rodada 11: `92802b8`, `c6637b5`, `41f6776`).
- **Sem push, MR ou merge;** `main` (`f3717dd`) e PR #5 intocados.
- **Evidência bruta:** `RES/r12` (`RES = ~/Documentos/PRIMS-F-ss1-mesh-results-20261123`); cópias leves em [evidence/r12/](../validation/diagnostics/ss1_mesh_20261123/evidence/r12/).

**Não mudou:** EOS, propriedades, geometria, contornos, equações dos fechamentos, recusas constitutivas (inclusive `CHEXAL_DOMAIN` 1071), `tol_res = 1e-10` e o comportamento padrão (§10).

**Opções novas (todas opt-in, default inalterado):**

| Opção | Valores | O que faz | Seção |
|---|---|---|---|
| `u1_storage` | `DOUBLE` (default) \| `DELTA` | massa líquida U₁ = hi + lo, com palavra de baixa ordem sem erro (incremento δρ_l preservado) | §4 |
| `dissipation_mode` | `LAGGED` (default) \| `FULLY_IMPLICIT` \| **`PICARD`** | ponto fixo na dissipação: aceita só com o resíduo **completo** ≤ `tol_res`, sem Jacobiano por diferenças | §2 |
| `junction_seal_ijac_u2` | `RELATIVE` (default) \| `PRESSURE` | passo de U₂ do Jacobiano implícito do selo escalado pela pressão | §1 |
| `junction_t1_acoustic_substeps` | M > 1 (rodada 11) \| **M < 0** | RK4 com \|M\| passos, verificação cruzada da curva acústica | §5 |

**Diagnósticos novos (somente escrita):** `PRIMS_JACOBIAN_FWD_OUT`, `PRIMS_FULL_RESIDUAL_OUT`.

## Resumo

| Item | Status | Resultado em uma linha |
|---|---|---|
| P0.1 Jacobiano, 3 colunas restantes | **PASS** | 19 células com U₂ < 1e-9 verificadas por diferença avançada admissível. Um defeito real achado e corrigido por opção (`junction_seal_ijac_u2='PRESSURE'`): erro da coluna 3,0e-3 → 2,9e-6. |
| P0.2 Resíduo lagged × completo | **PASS** (esquema semi-implícito qualificado) | O default converge R(U; D_k), não R(U; D(U)). Diferença medida contra o totalmente implícito: ≤ 0,1 % em pressão, ≤ 0,04 s em eventos. `PICARD` converge o resíduo completo até 53,05 s e **falha** depois. |
| P0.3 Atraso do 1º SEAL com Δt = 0,5 s | **PASS** | Evento de limiar: o amortecimento do Euler implícito reduz a amplitude do modo instável abaixo do limiar (≈ 251 Pa de semente), e a 1ª depressão de G_g\* só roça o zero. 3 de 4 previsões confirmadas; a que falhou refinou o mecanismo (os modos 2–3 também contam). |
| P0.4 Variáveis perturbadas no H7 | **PASS** (δρ); δp NOT_VERIFIED | `u1_storage='DELTA'`: erro de pressão 3628× menor; N401 passa de 3833/822 passos e 8428 s para 592/33 e 962 s. |
| P1.1 Curva PIECEWISE | **PASS**; referência em precisão estendida NOT_VERIFIED | Duas quadraturas independentes concordam a 5,7e-3 Pa; 1ª ordem em M; contínua; custo linear em M. |
| P1.2 MUSCL implícito | **NOT_VERIFIED** | Protótipo isolado com vazão não nula: ordem 2,00 de truncamento; o erro do equilíbrio discreto estagna (≈ 5e-7) sem causa isolada. Não integrado. |
| P1.3 Contracorrente inclinada | **BLOCKED** | Não há relação de escorregamento medida perto de D = 52,5 mm a ≈ 17° da vertical; só CCFL em 50–51 mm. |
| P2 Convergência SS1 | **PASS** (1º intervalo) | 1ª ordem em malha e em tempo; o erro temporal domina (6× o de malha em N401, Δt = 0,125 s). |
| P2 Ciclo-limite e Baliño | **NOT_VERIFIED** | As 8 corridas param na recusa 1071 0,3–0,6 s depois do 2º SEAL. Não há ciclo-limite para comparar. |
| Regressões | **PASS** | Default byte-idêntico; 31/31 Fortran, 123 Python, 8/8 CLI, 6/6 decks. |

## 1. P0.1 — As três colunas restantes do Jacobiano (estado N201 de 35,412 s)

### 1.1 Por que a diferença central falhava, e o teste admissível

- As três colunas são ∂R/∂U₂ das células físicas 202, 203 e 204 (as três primeiras do riser sob a ponte H7), com U₂ = 2,7e-22, 9,8e-21 e 1,8e-19.
- A diferença central exige h ≤ U₂ para manter U₂ − h ≥ 0. Com esse h, ΔR = J·h fica abaixo do arredondamento de R.
- **A diferença progressiva com h ≫ U₂ é admissível**: o estado perturbado tem *mais* gás. Ela é resolúvel.
  - O truncamento é limitado pela continuidade de ∂F/∂U₂ em α → 0⁺ (F_g é C¹; rodada 9).
  - O erro deve decrescer com h até o nível de arredondamento ε\|U\|/h.
- `PRIMS_JACOBIAN_FWD_OUT` aplica isso às 19 células com U₂ < 1e-9 (h = 1e-8…1e-18) e calcula ações J·v em direções admissíveis (v₂ ≥ 0), com Richardson em ε.
- Em todas as amostras a configuração da junção permaneceu H7: o ramo é o mesmo, e a derivada é clássica (U₂ > 0), não generalizada.

### 1.2 Resultado

| Coluna | Passo `RELATIVE` (legado) | Passo `PRESSURE` (opt-in) |
|---|---|---|
| Célula 203 (U₂ = 9,8e-21) | erro 3e-2·(h/1e-8), mínimo **3,5e-8** em h = 1e-14 | idem |
| Célula 204 (U₂ = 1,8e-19) | mínimo **3,1e-8** | idem |
| 16 células seguintes (U₂ até 9,8e-10) | mínimo 2,5e-8…4,8e-8 | idem |
| **Célula 202** (U₂ = 2,7e-22, 1ª do riser, vizinha da junção) | **patamar 3,0e-3**, constante em h = 1e-11…1e-15 | **2,9e-6** (h = 1e-12) |
| Ação J·v (3 direções; ε = 1e-7) | 6,6e-7; pior linha: célula 202 | **6,7e-9** |
| Entradas fora da banda | 0 | 0 |

**A discrepância da célula 202 é real, não ruído.**
- **Causa:** o Jacobiano implícito da face T1 (`t1s_ijac`) derivava os mapas elementares em relação a U₂ com passo *relativo* h = ε·U₂ ≈ 1e-28.
  - Com ∂p/∂U₂ ≈ 6e6, Δp fica abaixo de ulp(p): a diferença dá zero.
  - O termo ∂F\*/∂U_R2 = (∂F\*/∂p)(∂p/∂U₂) se perde. Ele vale 0,3 % da coluna.
- **Correção opt-in `junction_seal_ijac_u2='PRESSURE'`:** passo mínimo que muda a pressão da célula em ε·p.
  - Como U₂ − h fica inadmissível, `t1s_col` usa o estêncil unilateral de 2ª ordem que já existia (mais gás).
  - Nas células bifásicas normais esse passo coincide com o relativo (h ≈ ε·U₂).
- **Efeito no Newton:** nenhum mensurável. A componente dx₂ dessa célula é ~1e-22; a fixture converge com as duas opções.

**Contagem final:**
- 1203 colunas por diferença central (rodada 11);
- 2 por diferença progressiva admissível (3e-8);
- 1 (célula 202) com defeito de 0,3 % identificado no passo legado e verificada a 2,9e-6 com `PRESSURE`.

**Gate P0.1: PASS.** 1206/1206 colunas verificadas. Nenhuma coluna foi omitida; a única discrepância tem causa demonstrada e correção opt-in.

## 2. P0.2 — Resíduo completo × dissipação congelada

### 2.1 As duas equações

Face regular (Roe): F̂ = ½(F(U_L) + F(U_R)) − ½ D (U_R − U_L), com D = \|A\| da matriz de Roe por caminho.

| | Resíduo | Jacobiano |
|---|---|---|
| **LAGGED** (default) | R_lag(U; Dⁿ) = U − Uⁿ − Δt S(U) + (Δt/Δs)[F̂(U; Dⁿ)]; Dⁿ = D(Uⁿ), calculada uma vez por passo (`prepare_dissipation`) | J_lag = I − Δt S′ + (Δt/Δs)·½[(A_L + Dⁿ), (A_R − Dⁿ)]: **exato** (rodada 11, 1206 colunas) |
| **Completo** | R_full(U) = R_lag(U; D(U)) | J_full = J_lag + (Δt/Δs)·(−½)(∂D/∂U)(U_R − U_L): o termo extra só existe por diferenças (`jac_dissipation_fd`), que falham com U₂ ~ 1e-22 |

- **O que o solver converge por padrão é R_lag**, com todas as outras dependências (fluxos físicos, fontes, face T1/H4/H7, contornos) no estado aceito.
- A dissipação fica no estado anterior: é um esquema **semi-implícito**.
  - **Conservativo:** o mesmo F̂ nas duas células da face.
  - **Consistente:** D multiplica ΔU = O(h); o atraso de D é O(Δt).
- **Não é o esquema totalmente implícito.** A rodada 11 escreveu "derivada exata do resíduo LAGGED", o que é correto. Faltava a medida do quanto esse resíduo difere do completo.

### 2.2 Medida: o resíduo completo nos estados aceitos

`PRIMS_FULL_RESIDUAL_OUT`: a cada passo aceito, D é recalculada no estado aceito e o resíduo é remontado (mesma norma escalada de `tol_res`). Caso N51, 0–45 s (inclui SEAL, H7 e PEN), opções de campanha; `RES/r12/p02/full_residual_lag.csv`.

| Trecho | Passos | ‖R_lag‖ aceito | ‖R_full‖ mediana | ‖R_full‖ máx. |
|---|---|---|---|---|
| 0–5 s | 61 | ≤ 1,0e-10 | 4,3e-5 | 2,0e-4 |
| 5–28 s (H4) | 184 | ≤ 1,0e-10 | 3,3e-4 | 4,5e-3 |
| 28–36 s (H7) | 87 | ≤ 1,0e-10 | 1,5e-3 | **2,4e-2** (35,68 s, perto da PEN) |
| 36–45 s | 72 | ≤ 1,0e-10 | 3,5e-3 | 8,8e-3 |

- Na rampa inicial de Δt (1e-3 → 0,125 s), ‖R_full‖ ∝ Δt^1,64: é um erro de discretização temporal da viscosidade numérica, não de convergência.
- **Conclusão:** o estado aceito satisfaz o esquema LAGGED a 1e-10. **Não** satisfaz o esquema totalmente implícito a `tol_res`: fica 6–8 ordens acima.

### 2.3 Três estratégias comparadas (N51, mesmas opções)

| Estratégia | Resíduo aceito | Matriz de Newton | Observação |
|---|---|---|---|
| `LAGGED` + `ASSEMBLED` | R_lag ≤ tol | exata para R_lag | baseline das campanhas |
| `FULLY_IMPLICIT` (legado) | R_full ≤ tol | inexata, depois diferenças completas | depende do Jacobiano FD (2070 quando U₂ → 0) |
| **`PICARD`** (novo, opt-in) + `ASSEMBLED` | **R_full ≤ tol** | exata para a iteração com D congelada | ponto fixo: converge R(U; D_k), recalcula D_{k+1} = D(U) e repete até R(U; D(U)) ≤ `tol_res`; sem diferenças |

Resultados (N51, Δt_max = 0,125 s, CS + PIECEWISE; `RES/r12/p02`):

| Medida | `LAGGED` | `FULLY_IMPLICIT` | `PICARD` |
|---|---|---|---|
| Alcance | 45 s (pedido) | 45 s (pedido) | **53,05 s**: `MAX_NEWTON` repetido; Δt colapsa de 0,125 s para 5e-8 s. Corrida **interrompida manualmente** em 53,0511 s (1907 passos, 415 rejeições, 45 091 s de CPU) |
| ‖R_full‖ dos estados aceitos | 4e-5…2e-2 | ≤ 1e-10 (por definição) | **≤ 9,98e-11 nos 508 passos registrados** |
| 1º SEAL (passo) | 28,807 s | 28,807 s | 28,807 s |
| PEN | 35,505 s | 35,547 s | 35,527 s |
| max \|Δp\| contra LAGGED, 0–28 s (entrada/base) | — | 9,6 Pa | 9,6 Pa |
| max \|Δp\| contra LAGGED, 28–45 s | — | 42 Pa | 28 Pa |
| max \|Δp\| `PICARD` × `FULLY_IMPLICIT` (253 instantes comuns) | — | — | **1,5e-6 Pa** (0–28 s); **2,4e-5 Pa** (28–45 s) |
| Passos aceitos / rejeitados até 45 s | 405 / 12 | 565 / 2 | 433 / 23 |
| Iterações de Newton até 45 s | 1136 | 3108 | 4455 |
| CPU até 45 s | 507 s | 794 s | 1794 s (3,5× o LAGGED) |

**Leitura:**
- **O esquema LAGGED difere do totalmente implícito em ≈ 0,1 % das excursões de pressão** (10–40 Pa em ≈ 40 kPa) e em 0,02–0,04 s na PEN. O 1º SEAL cai no mesmo passo.
- `PICARD` e `FULLY_IMPLICIT` concordam entre si a 2,4e-5 Pa: são o mesmo sistema não linear, resolvido por caminhos diferentes.
- `PICARD` entrega R_full ≤ `tol_res` **sem** Jacobiano por diferenças. Portanto, sem o 2070 em U₂ → 0.
- **Limite do `PICARD`:** o ponto fixo é só linearmente convergente, e **falha em 53,05 s**, na aceleração do gás que antecede o BLOW (57,06 s no LAGGED).
  - Até 52 s o custo é normal (489 passos, 2003 s). O primeiro Δt < 1e-3 aparece em 53,0485 s; o primeiro < 1e-6, em 53,05104 s.
  - Na última rejeição o resíduo com D congelada vale 1,1e-16: o problema interno converge, a atualização externa de D é que não contrai até `tol_res`.
  - Reduzir Δt não recupera a contração (1100 passos para avançar 1e-4 s). Registro: `evidence/r12/p02/picard_MANUAL_STOP.txt`. Um Newton totalmente acoplado exigiria ∂D/∂U analítico (derivada de R\|Λ\|R⁻¹). Isso **não foi feito**: NOT_VERIFIED.
- O controlador de passo conta, no `PICARD`, só as iterações da última resolução com D congelada. Sem isso, Δt nunca crescia (primeira tentativa, descartada: `out_picard_SUPERSEDED_controller`).

**Gate P0.2: PASS, com a qualificação explícita.**
- O resíduo aceito por padrão é o do esquema conservativo **semi-implícito (dissipação congelada)**, convergido a `tol_res = 1e-10`. Ele não é o resíduo totalmente implícito.
- A diferença entre os dois esquemas está medida: ≤ 0,1 % em pressão, ≤ 0,04 s em eventos, N51.
- Há uma opção que converge o resíduo completo (`PICARD`), válida até 53,05 s (N51). Depois disso ela é **FAIL**; não serve para campanhas de ciclo.
- Nenhuma equação foi trocada no default.

## 3. P0.3 — O atraso do 1º SEAL com Δt = 0,5 s

Ferramenta: [dt_delay_analysis.py](../validation/diagnostics/ss1_mesh_20261123/dt_delay_analysis.py) (`RES/r12/p03`).
- Série N101, mesmo equilíbrio discreto e semente de 250 Pa, Δt_max = 0,5 / 0,25 / 0,125 / 0,0625 s (campanhas da rodada 11, `ASSEMBLED` + CS + PIECEWISE).
- Projeção modal a_k(t) = w_kᴴ(U(t) − U_ss)/(w_kᴴv_k), com autovetores à esquerda da linearização analítica em torno do estacionário discreto.
- Previsão do Euler implícito com o histórico de passos aceitos: G(Δt) = 1/(1 − λΔt).

### 3.1 O evento é de limiar

- O 1º SEAL ocorre quando o fluxo de gás na junção, G_g\*(t), toca zero no primeiro vale da oscilação instável.
- Com Δt = 0,5 s o vale **apenas tangencia** o zero: mínimo de **7,7e-4 kg/m²s em 31,45 s**, contra ≈ 0,15 no patamar inicial. A junção permanece em H4.
- O selo só acontece no vale seguinte, em 63,45 s. Esse instante coincide com o 2º SEAL das outras corridas (64,2–64,9 s).
- Fora o primeiro episódio de ponte líquida (28–36 s), a trajetória com Δt = 0,5 s é semelhante às demais ([figura](../validation/diagnostics/ss1_mesh_20261123/evidence/r12/p03/dt_delay.png)).
- Não é erro de detecção: o histórico de configuração da junção (H4/H7) por passo aceito confirma.

### 3.2 Amortecimento numérico por modo (medido × previsto)

Três famílias instáveis/neutras da linearização (N101): λ₁ = 0,0692 + 0,1264i (T = 49,7 s), λ₂ = 0,0166 + 0,5633i (T = 11,2 s), λ₃ = −0,0281 + 0,9479i s⁻¹.

| Δt_max (s) | \|a₁\|(28 s) / mais fino: medido | previsto (BE) | \|a₂\|(20 s)/\|a₂\|(0): medido | previsto (BE) | exato e^{σ₂t} | \|a₃\|(20 s)/\|a₃\|(0): medido | previsto |
|---|---|---|---|---|---|---|---|
| 0,5 | **0,9215** | 0,9312 | **0,276** | 0,296 | 1,392 | 0,022 | 0,011 |
| 0,25 | 0,9652 | 0,9704 | 0,566 | 0,631 | 1,392 | 0,061 | 0,066 |
| 0,125 | 0,9881 | 0,9901 | 0,855 | 0,936 | 1,392 | 0,168 | 0,189 |
| 0,0625 | 1 | 1 | 1,058 | 1,142 | 1,392 | 0,291 | 0,326 |

- **Modo dominante:** com Δt = 0,5 s chega a 28 s com amplitude 7,9 % menor (previsto 6,9 %).
  - As taxas ajustadas (4–20 s) diferem das teóricas por um deslocamento comum (+0,0019 s⁻¹).
  - A *diferença* entre Δt concorda: Δσ(0,5 − 0,0625) = −0,00277 medido, contra −0,00270 previsto.
- **Modos 2 e 3:** fisicamente crescente (×1,39 em 20 s) e levemente amortecido. Com Δt = 0,5 s são **suprimidos** (×0,28 e ×0,02). São eles que produzem a ondulação de G_g\* visível em 13 e 20 s nas corridas finas, e que aprofundam o primeiro vale.
- A fase também muda: ω₁ efetivo 0,1308 (Δt = 0,5 s) contra 0,1270 rad/s (Δt = 0,0625 s). O vale se desloca de ≈ 28 s para 31,5 s.

### 3.3 Testes de previsão (reprodutíveis: `tools_p03_seeds*.sh`, corridas `SEED_N101_*`)

| Teste | Previsão | Resultado |
|---|---|---|
| Δt = 0,5 s, semente 255 Pa (+2 %) | sela no 1º vale | **SEAL 30,70 s** ✔ |
| Δt = 0,5 s, semente 270 Pa (+8 %) | sela no 1º vale, mais cedo | **SEAL 29,45 s** ✔ |
| Δt = 0,125 s, semente 240 Pa (−4 %) | sela | SEAL 28,93 s ✔ |
| Δt = 0,125 s, semente 228 Pa (−8,8 %; amplitude efetiva do modo 1 abaixo da de Δt = 0,5 s) | **não** sela (limiar só do modo 1) | **SEAL 30,18 s ✘** |
| Δt = 0,125 s, semente 200 Pa | bracketing | **não sela** até 40 s; vale em 31,18 s com G_g\* = 1,2e-2 |
| Δt = 0,125 s, semente 170 Pa | bracketing | não sela; vale em 31,56 s com G_g\* = 2,8e-2 |
| Δt = 0,5 s, semente 252 Pa (+0,8 %) | bracketing | SEAL 31,45 s |

**Limiar de semente para selar no 1º vale:**
- Δt = 0,125 s: entre 200 e 228 Pa (≈ **224 Pa**, pela extrapolação linear do mínimo de G_g\*).
- Δt = 0,5 s: entre 250 e 252 Pa (≈ **251 Pa**).
- O passo de 0,5 s exige ≈ 12 % mais semente. O modo dominante sozinho explica 7 % (0,9215/0,9881); o restante vem dos modos 2–3 e da fase.
- **A semente de 250 Pa das campanhas fica só 12 % acima do limiar em Δt = 0,125 s**, e praticamente em cima dele em Δt = 0,5 s.

- A previsão falha (4ª linha) mostra que **o limiar não é função só da amplitude do modo dominante**.
- Com Δt = 0,125 s, os modos 2–3 ainda estão presentes (×0,86 e ×0,17) e aprofundam o vale. Com Δt = 0,5 s eles desaparecem.
- Mecanismo completo: o Euler implícito reduz 8 % o modo 1 e, sobretudo, suprime os modos 2–3 e desloca a fase. O vale, que nas corridas finas cruza o zero por pouco, passa a tangenciá-lo.

### 3.4 Consequências

1. Δt = 0,5 s **não foi descartado por conveniência**: é um passo em que λ₂Δt = 0,28 e λ₃Δt = 0,47 em módulo. O esquema de 1ª ordem no tempo não representa as famílias 2–3.
2. **O "1º SEAL" é uma métrica mal condicionada** (evento de tangência: dt_SEAL/dA → ∞ no limiar).
   - Nem Δt = 0,0625 s o resolve: o modo 2 cresce ×1,06 em vez de ×1,39.
   - Isso explica a ordem não constante e a faixa de ±0,3 s da rodada 11.
3. Métricas robustas para convergência: o SEAL ≈ 64 s (comum a todos os Δt), BLOW, e a amplitude e o período do intervalo.

**Gate P0.3: PASS.**
- Causa demonstrada quantitativamente: amortecimento e fase numéricos por modo, com perda do primeiro cruzamento do limiar.
- Três de quatro previsões confirmadas; a quarta refinou o mecanismo.
- Testes reprodutíveis.

## 4. P0.4 — Variáveis perturbadas no H7 (`u1_storage='DELTA'`)

### 4.1 Formulação implementada

**Onde a informação se perde** (`pressure_fun_uj`): p = C_l²·y, com y raiz de y² + b·y − a·q = 0, b = a − U₁ − q, a = ρ_l0 − P_l0/C_l², q = U₂(C_g/C_l)².
- Numa célula quase líquida, a − U₁ é exata (Sterbenz) e vale ≈ −1,35e-4.
- A única perda é o **quantum de armazenamento de U₁**: ulp(U₁) = 2,2e-16, que vira nC_l²·ulp = 4,9e-12 em p.
- Isso vira π_P·4,9e-12 = 1,8e-9 em F₃ (π_P = 361,8) e Δt/Δs vezes isso no resíduo (rodada 11, §7.1).

**Incógnita perturbada.**
- U₁ = hi + lo, com \|lo\| ≤ ulp(hi)/2. Equivale a armazenar δU₁ = U₁ − ρ_ref (isto é, δρ_l nas células líquidas) em precisão relativa.
- V = (hi, lo, U₂, U₃) e U(V) = (hi + lo, U₂, U₃).
- O resíduo continua sendo R_U(U(V)). A matriz é J_V = R_U′·U′(V) = R_U′ (U′ = identidade em U₁): **mesmas equações, mesmo Jacobiano**.

**Onde `lo` entra** (em mais nenhum lugar):

| Ponto | Tratamento |
|---|---|
| Atualização de Newton | (hi, lo) ← two-sum sem erro (Knuth) de hi + (lo + λ·dx₁): o incremento abaixo de ulp(U₁) não é arredondado |
| Resíduo de massa | R₁ = (hi − hi_old) + (lo − lo_old) + … (a diferença dos hi é exata) |
| Pressão dos estados de célula | b = ((a − hi) − lo) − q em `pressure_fun_uj` (argumento opcional; ausente = código original) |
| Dissipação da face regular | ΔU₁ = (hi_R − hi_L) + (lo_R − lo_L): \|A\|₃₁ ≈ π_P·C_l² ≈ 8e6 multiplica esse incremento |
| Face T1/H4/H7 | estados-base U_L, U_R com seu `lo`; **estado intermediário U_M da curva acústica** com `lo` exato (two-sum), usado no início da curva cinemática |

- **Nenhuma reconstrução prematura:** U₁ em dupla precisão (hi) só é usado em produtos e quocientes (fluxos de massa, u = U₃/U₁), onde não há cancelamento.
- **Sem mudança física:** EOS, fechamentos, `tol_res`, critério de aceitação e Jacobiano são os mesmos. Com `DOUBLE` (default) nenhum argumento novo é passado: código byte-idêntico (§10).
- **Variante δp** (pressão como incógnita armazenada): **não implementada**: NOT_VERIFIED. A variante δρ foi a escolhida porque mantém o vetor conservativo como incógnita, e a conservação discreta de massa fica idêntica.

### 4.2 Erro na pressão (teste estático)

[pressure_delta_test.py](../validation/diagnostics/ss1_mesh_20261123/pressure_delta_test.py): 1000 estados, referência de 60 dígitos (com a constante a da EOS tal como o solver a guarda).

| Estado | max \|δp\| `DOUBLE` | max \|δp\| `DELTA` | ulp(p) | Ganho |
|---|---|---|---|---|
| quase líquido, U₂ = 0 | 2,45e-12 (2,5e-7 Pa) | 6,8e-16 (6,9e-11 Pa) | 6,6e-16 | **3628×** |
| U₂ = 2,7e-22 | 2,44e-12 | 8,7e-16 | 6,8e-16 | 2795× |
| U₂ = 1e-12 | 2,45e-12 | 9,9e-16 | 6,4e-16 | 2469× |
| U₂ = 1e-6 (α ≈ 3e-4) | 1,58e-12 | 1,3e-15 | 1,5e-15 | 1179× |
| bifásico (U₁ = 0,44; U₂ = 1,5e-3) | 1,7e-15 | 1,7e-15 | 6,9e-16 | 1× (sem perda antes, sem ganho) |

Com `DELTA` a pressão fica limitada pela sua própria representação (ulp(p)). O protótipo da rodada 7 previa ≈ 3500×.

### 4.3 Piso do resíduo e Newton (fixture: N201 reiniciado em 35,412 s, sob a ponte H7)

Binário `prims_f_r12e`; `ASSEMBLED` + CS + PIECEWISE; `RES/r12/p04`.

**Onde está o resíduo no patamar** (último passo rejeitado, `tol_res` de sondagem 1e-12):

| Versão | Células com resíduo de momento no patamar |
|---|---|
| `DOUBLE` | espalhado por todas as células quase líquidas do riser (204–226): 6e-13…1e-12 |
| `DELTA` sem o `lo` de U_M (1ª versão) | interior cai para **2,6e-15…4e-15**; resta **1,9e-12 na célula 204** (1ª do riser) e 4e-13 na 203, isto é, na face da junção |
| `DELTA` final (com o `lo` de U_M) | sem passo rejeitado na sondagem |

A 1ª versão mostrou que a face T1 recalculava p(U_M) a partir de um estado intermediário em dupla precisão. Por isso o `lo` de U_M foi acrescentado.

**Desempenho:**

| Medida | `DOUBLE` | `DELTA` (final) |
|---|---|---|
| ‖R‖/Δt mediano nos passos aceitos, sondagem `tol_res` = 1e-12 | 6,1e-9 s⁻¹ | **3,3e-11 s⁻¹ (184× menor)** |
| Δt mediano com `tol_res` = 1e-12 (só sondagem do piso) | 1,2e-4 s; 430 passos e 115 rejeições para 0,053 s (interrompido aos 1500 s) | **7,4e-3 s**; 0,2 s em 27 passos, 0 rejeições, 57 s de CPU |
| **`tol_res` = 1e-10 (o valor real), 2 s de simulação** | 184 passos, **31 rejeições**, CPU 349 s; Δt máx. 0,020 s | **74 passos, 6 rejeições, CPU 167 s; Δt chega a 0,125 s (Δt_max)** |
| ‖R‖/Δt mediano com `tol_res` = 1e-10 | 6,1e-9 s⁻¹ | 1,5e-10 s⁻¹ |

- **O piso deixa de limitar o passo**: com a tolerância inalterada de 1e-10, o Δt volta ao máximo.
- `tol_res` = 1e-12 foi usado **apenas** como sonda do piso nessa fixture. Nenhuma campanha muda de tolerância.
- **Admissibilidade/positividade:** a atualização limita λ pelos mesmos testes de U₁, U₂ > 0. Nenhuma recusa nova apareceu na fixture.

### 4.4 Campanhas: `DELTA` × `DOUBLE` (mesmas opções, Δt_max = 0,125 s)

Binário `prims_f_r12_campaign` (= `prims_f_r12f`); as corridas `DOUBLE` são as da rodada 11 (`ASM_*`).

| Malha | Opção | Passos aceitos / rejeitados | Iterações de Newton | CPU (s) | Término |
|---|---|---|---|---|---|
| N51 | `DOUBLE` | 568 / 37 | 1842 | 751 | 64,494 s: 1071, célula 93 |
| N51 | `DELTA` | 547 / 25 | 1728 | 596 | 64,488 s: 1071, célula 93 |
| N201 | `DOUBLE` | 1572 / 311 | 6383 | 2953 | 65,317 s: 1071, célula 365 |
| N101 | `DOUBLE` | 769 / 101 | 2840 | 1444 | 65,012 s: 1071 |
| N101 | `DELTA` | 551 / 25 | 1776 | 623 (2,3× menos) | 64,982 s: 1071, célula 184 |
| **N201** | **`DELTA`** | **581 / 34** | **2021** | **795 (3,7× menos)** | 65,251 s: 1071, célula 366 |
| N401 | `DOUBLE` (`ASM_N401`, concluída nesta rodada) | 3833 / 822 | 16 406 | 8428 | 65,497 s: 1071, célula 728 |
| **N401** | **`DELTA`** | **592 / 33** | **2428** | **962 (8,8× menos)** | 65,394 s: 1071, célula 729 |

Com `DELTA` o número de passos quase não depende da malha (547 → 592); com `DOUBLE` ele crescia 6,7× de N51 a N401.

**Mesma solução enquanto os históricos de passo coincidem:**
- \|Δp\| ≤ 2,5e-7 Pa (N51) e ≤ 1,7e-8 Pa (N201) na entrada e na base, nos 255/229 instantes de monitor comuns (até ≈ 36 s).
- 1º SEAL refinado igual a 4e-11 s.

**Eventos posteriores (N201):**

| Evento | `DELTA` | `DOUBLE` |
|---|---|---|
| PEN (s) | 36,28 | 36,23 |
| BLOW (s) | 58,45 | 58,65 |
| SEAL2 (s) | 64,897 | 64,981 |
| T do intervalo, SEAL refinado (s) | 36,74 | 36,82 |
| Δp na base (kPa) | 40,92 | 41,20 |

- **Leitura:** a diferença é do passo de tempo, não da formulação.
  - No `DOUBLE`, o patamar forçava Δt ≈ 0,01 s durante a fase selada. Aquela corrida era, sem intenção, mais fina no tempo.
  - Com `DELTA`, o passo segue o Δt_max pedido (0,125 s).
  - A sensibilidade a Δt está quantificada no §8.
- **Balanços conservativos:** fechamento de massa ≤ 8,8e-15 (líquido) e ≤ 2,7e-15 (gás) do inventário, nas 8 corridas `DELTA`; razão do *ledger* de quantidade de movimento ≤ 1,1e-10 (§8.5).

**Gate P0.4: PASS para a variante δρ (`u1_storage='DELTA'`).**
- Piso reduzido 40–180× em ‖R‖/Δt e ≈ 3000× no erro de pressão.
- `tol_res` e equações inalterados; default byte-idêntico.
- A variante δp é NOT_VERIFIED.

## 5. P1.1 — Curva acústica PIECEWISE: convergência e erro

### 5.1 Referência por duas quadraturas independentes

Estado mais exigente conhecido: face da junção no estado inicial default de N51 (salto acústico ≈ 1,3 kPa que cruza Re_g = 2300 e 2000; rodada 11). F₃\* em unidades adimensionais; 1 unidade = 280 Pa. `RES/r12/p11`.

- **(a) Euler com localização de evento** (`junction_t1_acoustic_substeps = M`, rodada 11): 1ª ordem; contínuo por construção.
- **(b) RK4 clássico sem localização de evento** (`M < 0`, novo, só diagnóstico): outra regra de quadratura do mesmo campo du/dp = r/(∇p·r). 4ª ordem em trechos suaves, 2ª através da troca C⁰.
- **Limites:** Richardson de (a) com M = 8192/16384 dá 1066,0643931; (b) com 4096 passos dá 1066,0644136. **Diferença: 2,0e-5 = 5,7e-3 Pa.**
- A referência independente em precisão estendida (campo acústico do fechamento estratificado em mpmath) **não foi feita**: NOT_VERIFIED. A concordância de duas quadraturas de ordens diferentes limita o erro de quadratura, não um eventual erro comum do campo.

| Quadratura | Erro em F₃\* contra a referência (Pa) |
|---|---|
| LINEAR (default; rodada 11) | +66 |
| PIECEWISE, M = 1 | −25,5 |
| M = 4 | +14,4 |
| M = 16 | +5,2 |
| M = 64 | +1,5 |
| M = 256 | +0,37 |
| M = 1024 | +0,088 |
| M = 4096 | +0,018 |
| RK4 sem evento, 4 passos | −0,76 |
| RK4, 16 passos | −0,13 |
| RK4, 1024 passos | −0,027 |

- A convergência de (a) é de 1ª ordem (razões 3,5–4 por fator 4 em M).
- O erro é proporcional ao salto acústico através da face. Depois do 1º passo aceito esse salto é pequeno, e LINEAR × PIECEWISE diferem ≤ 1e-2 Pa (rodada 11).
- **Os 66/26 Pa são erro da onda de partida, não do regime permanente.**

### 5.2 Continuidade

Família H4 de 81 estados da rodada 9/10 (segmento A → B que cruza Re_g = 2300, mais perturbações 1e-13…1e-10):

| Curva | Maior salto de F₃\* entre vizinhos (40 passos) | Dispersão sob perturbações |
|---|---|---|
| LINEAR (rodada 10) | 1,965e-2 (5,5 Pa) | 1,965e-2 |
| PIECEWISE, M = 1 | 3,4e-9 | 1,4e-7 |
| PIECEWISE, M = 16 | **3,0e-10** (8,5e-8 Pa) | 1,4e-7 |
| PIECEWISE, M = 64 | 3,2e-10 | 1,4e-7 |
| RK4 sem evento, 4 passos (diagnóstico) | **7,4e-4 (0,21 Pa)** | 7,4e-4 |

- O Euler com evento (PIECEWISE, qualquer M) é contínuo. O Jacobiano implícito deriva esse mesmo mapa, contínuo por trechos.
- O RK4 **sem** localização de evento reintroduz um salto. Ele é 27× menor que o do LINEAR, mas existe: os estágios cruzam a troca.
  - Serve como quadratura de referência.
  - **Não** serve como curva do solver.

### 5.3 Custo

N51, 0–3 s, mesmas opções, variando só a curva (`RES/r12/p11/out_cost_*`; campos de `run_status.txt`):

| Curva | CPU total (s) | CPU na face da junção (s) | Resoluções da face | Passos aceitos / rejeitados | Newton | max \|Δp\| contra M = 1 (Pa) |
|---|---|---|---|---|---|---|
| PIECEWISE, M = 1 | 53,1 | 51,1 | 399 | 46 / 0 | 118 | — |
| M = 16 | 138,1 | 136,1 | 397 | 46 / 0 | 117 | 2,1e-2 (25 instantes) |
| M = 64 | 444,7 | 442,8 | 397 | 46 / 0 | 117 | 2,2e-2 (25 instantes) |
| RK4 sem evento, 4 passos | 103,8 | 101,2 | 530 | 49 / 1 | 136 | 0,11 (só 3 instantes comuns) |

- **Custo linear em M:** 0,128 → 0,343 → 1,115 s por resolução da face (≈ 0,113 + 0,0157·M s).
- **Efeito na solução:** ≤ 2,2e-2 Pa em 0–3 s. É a ordem do erro por passo depois da onda de partida (§5.1).
- **Decisão:** M = 1 nas campanhas. M > 1 fica como instrumento de verificação; não compra precisão que apareça no resultado.
- **Observação de desempenho:** a face da junção responde por 96 % da CPU dessas corridas N51. O Jacobiano implícito do selo por diferenças é o gargalo, não a curva em si. Otimizar isso **não foi tentado**.

**Gate P1.1: PASS** para convergência, continuidade e custo.
- A referência é a concordância de duas quadraturas em dupla precisão (5,7e-3 Pa). A referência independente em precisão estendida segue **NOT_VERIFIED**.
- **Cruzamentos de regime:** o cruzamento de Re_g = 2300/2000 foi exercitado na face da junção de N51 em t = 0 e na família H4 de 81 estados. Um cruzamento localizado **dentro de uma corrida N101** não foi isolado nesta rodada: NOT_VERIFIED.

## 6. P1.2 — MUSCL implícito: protótipo isolado com vazão não nula; integração NOT_VERIFIED

**Integração no resíduo implícito do PRIMS-F: não feita.** O caminho implícito continua recusando `use_muscl`; Roe de 1ª ordem é o padrão; SS1 sem MUSCL.

**O que foi feito** ([muscl_flow_equilibrium.py](../validation/diagnostics/ss1_mesh_20261123/muscl_flow_equilibrium.py), `RES/r12/p12`): equilíbrio com **vazão não nula** no protótipo isolado da rodada 9.
- Modelo barotrópico; esquemas FO / MP / MHR.
- Catenária do SS1; gravidade + atrito; m₀ = 0,3, c = 3.
- Referência por EDO integrada a 1e-13; estados exatos nas células fantasma.

| Esquema / limitador | Ordem do truncamento (N 25→400) | L1 do equilíbrio discreto (N = 25…400) | Newton (iterações) |
|---|---|---|---|
| FO | 0,66 → 0,99 | 5,6e-3 → 3,0e-4 (ordem 1,02) | 4 |
| MP / van Leer | 1,83 → 1,45 | 8,1e-4 → 3,1e-6 (N = 200); 4,4e-6 (N = 400) | 5–8 |
| MP / MC | 1,88 → **2,00** | 7,7e-4 → 4,3e-6; 4,6e-6 (N = 400) | 3–11 |
| MHR / van Leer | 1,24 → 1,47 | 1,5e-4 → 1,1e-7; 5,3e-7 (N = 400) | 4–8 |
| MHR / MC | 2,23 → **2,00** | 9,1e-5 → 2,4e-7; 5,8e-7 (N = 400) | 3 (60 em N = 25) |

- **Limite m₀ → 0 (MHR, N = 100):** resíduo do estado exato 9,6e-5 / 9,9e-6 / 9,7e-7 / 2,5e-10 para m₀ = 0,3 / 0,03 / 0,003 / 0.
  - A reconstrução hidrostática é exata no repouso.
  - Com vazão, o erro é O(m₀·h²): **bem-balanceado só no repouso; com vazão, 2ª ordem**.
- **Truncamento de 2ª ordem demonstrado com o limitador MC** (MP e MHR). O van Leer degrada para ≈ 1,5 neste perfil monótono.
- **Não demonstrado:** a ordem assintótica do *equilíbrio discreto*.
  - O erro L1 cai mais rápido que h² até N = 200 e depois estagna em ≈ 5e-7 (MHR) e 4e-6 (MP), não monotônico em N = 400.
  - A causa não foi isolada. Candidatas: células fantasma com estado exato completo num escoamento subsônico; Jacobiano por diferenças do protótipo.
  - **NOT_VERIFIED.**
- A conservação e a ordem em solução manufaturada periódica continuam as da rodada 9 (2,03–2,07).

**Gate P1.2: NOT_VERIFIED** (protótipo ampliado; integração, T1/H4/H7 e bifásico não feitos).

## 7. P1.3 — Fechamento de contracorrente inclinada: **BLOCKED**

**Onde o Chexal recusa:** `CHEXAL_DOMAIN` (1071) nas células 93 (N51), 184–189 (N101) e 365 (N201), entre 64,4 e 65,3 s.
- Trecho da catenária a ≈ 72,7° da horizontal, isto é, **≈ 17,3° da vertical**.
- A velocidade do líquido passa por zero (u_l → 0⁻ com u_g > 0).
- O Chexal implementado só mistura vertical/horizontal para pares cocorrentes; a contracorrente inclinada fica fora do seu domínio declarado.

**Convenções angulares e alcance das fontes:**

| Fonte | Ângulo | D | Medida | Uso possível |
|---|---|---|---|---|
| Chexal et al. (1992), como implementado | θ_v **da vertical** (fr = (90 − θ_v)/90) | 10–305 mm (ar–água) | C₀, V_gj cocorrentes; contracorrente só vertical | baseline; recusa mantida |
| Ghiaasiaan et al. (1995) | 0–60° **da vertical** (cobre 17,3°) | **19 mm**, L = 2,08 m | fração de vazio média e mapas de regime em contracorrente ar–água | só dentro de 19 mm: D/D_SS1 = 0,36; escala com D não estabelecida |
| Hasan, Kabir & Srinivasan (1994) | **vertical** | não confirmado no texto primário | drift-flux em contracorrente: C₀ ≈ 2,0 (bolhas), contra 1,2 cocorrente | indica que C₀ muda fortemente em contracorrente; não cobre inclinação |
| Zapke & Kröger (1996/1997); Deendarlianto et al.; tese UGM (D = 50 mm); OSTI 5116550 (D = 51 mm) | inclinado (convenção por artigo; não confirmada no texto primário) | 16–51 mm; dutos retangulares | **só *flooding*/CCFL** | limite de operação, não relação local α–deslizamento |

**Distinções:**
- **Relação local de deslizamento:** o que falta. É C₀(α, θ), V_gj(α, θ) em contracorrente a 17° da vertical, com D ≈ 52,5 mm.
- **CCFL/*flooding*:** disponível para 50–51 mm. Só delimita o domínio de operação; não fecha u_g = C₀j + V_gj.
- **Mudança de padrão:** os mapas de Ghiaasiaan (19 mm) mostram regimes dependentes do ângulo. Não são transferíveis sem dados no diâmetro.

**Decisão:** nenhum modelo candidato foi derivado ou implementado.
- Ajustar C₀/V_gj a dados de 19 mm e aplicá-los a 52,5 mm seria extrapolação constitutiva.
- **BLOCKED.**
- **Lacuna de dados:** fração de vazio (ou holdup) local/média em contracorrente ar–água, D = 45–60 mm, 10–30° da vertical, j_l < 0 pequeno e j_g > 0.

## 8. P2 — SS1: convergência do 1º intervalo; ciclos NOT_VERIFIED

### 8.1 Decks e parâmetros efetivos

- Todos os decks vêm de `make_deck.py`, que verifica o corpo depois de escrever. Cada corrida grava `closure_contract.txt` com as opções não default (`chexal_derivative=COMPLEX_STEP`, `junction_t1_acoustic_curve=PIECEWISE`, `newton_jacobian=ASSEMBLED`, `u1_storage=DELTA`, `tol_res=1,0000E-10`).
- **Auditoria completa:** `deck_audit.py --all` (novo) lê os 57 decks da rodada com o binário final (`PRIMS_PARSE_ONLY_OUT`, nada é executado). **0 de 57 com parâmetro pedido perdido.** `evidence/r12/deck_audit/audit_all.csv`.
- **Ressalva de ordem:** essa auditoria de 57 decks rodou **depois** das campanhas. Antes de cada campanha, a verificação foi a do `make_deck.py` mais o contrato gravado no início da corrida. Os manifestos JSON (`--manifest`) não foram gerados para os decks desta rodada.
- `PRIMS_REFUSE_EXISTING_OUT=1` nas cadeias de campanha (`tools_dlt_chain.sh`, `tools_p02*.sh`, `tools_p03_seeds*.sh`, `tools_p04b.sh`): nenhuma delas reaproveitou diretório.

### 8.2 Série de malha (`DELTA`, Δt_max = 0,125 s)

`evidence/r12/viz/mesh/events.csv`. SEAL = estimativa refinada; PEN/BLOW = instante do passo aceito; Δp = excursão da pressão na base do riser entre os dois SEAL.

| Malha | 1º SEAL (s) | PEN (s) | BLOW (s) | 2º SEAL (s) | T do intervalo (s) | Δp na base (kPa) | Passos ac./rej. | CPU (s) | Término |
|---|---|---|---|---|---|---|---|---|---|
| N51 | 28,705 | 35,43 | 57,06 | 64,077 | 35,372 | 39,002 | 547 / 25 | 596 | 64,488 s: 1071, célula 93 |
| N101 | 28,337 | 36,18 | 57,93 | 64,609 | 36,272 | 40,282 | 551 / 25 | 623 | 64,982 s: 1071, célula 184 |
| N201 | 28,162 | 36,28 | 58,45 | 64,897 | 36,735 | 40,919 | 581 / 34 | 795 | 65,251 s: 1071, célula 366 |
| N401 | 28,088 | 36,28 | 58,71 | 65,049 | 36,961 | 41,242 | 592 / 33 | 962 | 65,394 s: 1071, célula 729 |

| Grandeza | Diferenças sucessivas (N51→101→201→401) | Razões | Ordem observada |
|---|---|---|---|
| Δp na base (kPa) | 1,280 / 0,637 / 0,323 | 2,01 / 1,97 | 1,01 / 0,98 |
| T do intervalo (s) | 0,900 / 0,463 / 0,226 | 1,94 / 2,05 | 0,96 / 1,04 |
| 1º SEAL (s) | 0,368 / 0,175 / 0,074 | 2,10 / 2,36 | 1,07 / 1,24 |

**1ª ordem em malha**, como esperado do Roe de 1ª ordem. Δp e T estão no regime assintótico; o 1º SEAL converge um pouco mais rápido.

### 8.3 Série de passo de tempo (`DELTA`)

`evidence/r12/viz/time/events.csv`.

| Caso | 1º SEAL (s) | PEN (s) | BLOW (s) | 2º SEAL (s) | T do intervalo (s) | Δp na base (kPa) | Passos ac./rej. | CPU (s) | Término (s) |
|---|---|---|---|---|---|---|---|---|---|
| N101, Δt 0,25 | 29,050 | 35,54 | 57,22 | 64,138 | 35,088 | 38,304 | 296 / 28 | 398 | 64,684 |
| N101, Δt 0,125 | 28,337 | 36,18 | 57,93 | 64,609 | 36,272 | 40,282 | 551 / 25 | 623 | 64,982 |
| N101, Δt 0,0625 | 28,035 | 36,20 | 58,45 | 64,867 | 36,833 | 41,279 | 1070 / 24 | 1045 | 65,163 |
| N51, Δt 0,0625 | 28,354 | 35,83 | 57,45 | 64,314 | 35,960 | 40,013 | 1061 / 24 | 988 | 64,646 |
| N201, Δt 0,0625 | 27,915 | 36,03 | 58,94 | 65,167 | 37,251 | 41,889 | 1091 / 30 | 1139 | 65,446 |

| Grandeza (N101) | Diferenças (0,25→0,125→0,0625) | Razão | Ordem observada |
|---|---|---|---|
| Δp na base (kPa) | 1,978 / 0,997 | 1,98 | 0,99 |
| T do intervalo (s) | 1,184 / 0,561 | 2,11 | 1,08 |
| 1º SEAL (s) | 0,713 / 0,302 | 2,36 | 1,24 |

**1ª ordem em tempo** (Euler implícito). O passo 0,125 → 0,0625 dá quase o mesmo incremento nas três malhas: Δp +1,011 / +0,997 / +0,970 kPa (N51 / N101 / N201). Os erros de malha e de tempo são quase aditivos.

Com Δt = 0,0625 s o passo já não é limitado pelo patamar do H7 (1061–1091 passos aceitos para 1040 pedidos). Antes do `DELTA` essa série não era um refinamento limpo.

### 8.4 Extrapolação conjunta (indicativa)

Ajuste de mínimos quadrados dos 8 pontos (N, Δt) ao modelo de 1ª ordem f = f₀ + a·h + b·Δt, com h = 50/(N − 1) (h = 1 em N51). A segunda coluna acrescenta o termo cruzado c·h·Δt.

| Grandeza | f₀ aditivo | f₀ com termo cruzado | Resíduo máximo do ajuste | Erro em N401, Δt 0,125: malha / tempo |
|---|---|---|---|---|
| 1º SEAL (s) | 27,36 | 27,45 | 0,054 / 0,033 s | +0,08 / +0,66 s |
| T do intervalo (s) | 38,32 | 38,24 | 0,039 / 0,023 s | −0,22 / −1,16 s |
| Δp na base (kPa) | 43,53 | 43,48 | 0,017 / 0,010 kPa | −0,32 / −1,98 kPa |

- **O erro temporal domina:** em N401 com Δt = 0,125 s ele é ≈ 6× o de malha para Δp e ≈ 5× para T.
  - Refinar a malha além de N201 sem reduzir Δt não melhora o resultado.
  - O próximo ganho vem de Δt menor ou de integração temporal de 2ª ordem; nenhum dos dois foi feito aqui.
- **Erro total na discretização mais fina disponível** (N201, Δt = 0,0625 s): ≈ 1,6 kPa em Δp (3,8 %) e ≈ 1,1 s em T (2,8 %), contra o f₀ aditivo extrapolado.
- **Limites dessa extrapolação:** modelo de 1ª ordem com 3–4 parâmetros para 8 pontos; só 3 níveis de Δt em uma malha e 2 nas outras. Os f₀ são **indicativos**, não valores convergidos. A diferença entre as duas colunas (0,05–0,09) dá a escala da incerteza do modelo, não um intervalo de confiança.

### 8.5 Conservação

- **Massa** (`monitor.csv`, max \|balanço\| / inventário inicial, 8 corridas `DELTA`): líquido ≤ 8,8e-15 (≤ 7,0e-13 kg em ≈ 79,4 kg); gás ≤ 2,7e-15 (≤ 4,8e-16 kg em ≈ 0,179 kg).
- **Quantidade de movimento** (`momentum_ledger.csv`, série de malha): max \|R₃\| = 1,6e-5 / 6,4e-6 / 1,5e-5 / 3,2e-5 Pa (N51 → N401) contra fluxos brutos de 3,0e5 Pa. Razão ≤ 1,1e-10, isto é, o `tol_res`.

### 8.6 Ciclos e comparação experimental: **NOT_VERIFIED**

- **As 8 corridas `DELTA` terminam em `NEWTON_GLOBALIZATION_FAILURE` cuja última proposta é a recusa constitutiva `CHEXAL_DOMAIN` 1071** (contracorrente inclinada no riser), 0,3–0,6 s depois do 2º SEAL (64,49–65,45 s). A recusa foi preservada, como exigido.
- Portanto há **um** intervalo SEAL → SEAL por corrida, e ele parte do estacionário perturbado (semente de 250 Pa). **É transiente de partida, não ciclo-limite.**
- **Não se compara** esse intervalo (T ≈ 38 s, Δp ≈ 43,5 kPa extrapolados) com as medições de Baliño, Burr & Nemoto (2010): T_exp = 85,6 s e Δp_exp = 0,51 bar na base do riser. A diferença entre esses números **não é** uma medida de erro do modelo.
- **O que destrava:** o fechamento de contracorrente inclinada (§7, BLOCKED por falta de dados). Sem ele o solver não atravessa o refluxo de líquido que segue o 2º SEAL.

## 9. Visualização

Tudo em [evidence/r12/viz/](../validation/diagnostics/ss1_mesh_20261123/evidence/r12/viz/); gerado por `plot_temporal_pyvista.py` (PyVista *off-screen* e Matplotlib). Os campos são do modelo 1D: **nenhuma figura é CFD tridimensional.**

| Arquivo | Conteúdo |
|---|---|
| `mesh/timeseries_matplotlib.png`, `mesh/timeseries_pyvista.png` | N51–N401: pressão na entrada e na base do riser, fluxos de gás e de líquido na junção (G_g\*, G_l\*), α na saída, M_g, M_l e configuração da junção (4 = H4, 7 = H7) no tempo; eventos SEAL/PEN/BLOW marcados |
| `mesh/spacetime_N401_alpha_*.png`, `mesh/spacetime_N401_p_*.png` | mapas espaço–tempo de α e de pressão, N401 |
| `delta/timeseries_*.png` | `DELTA` × `DOUBLE` (§4.4) |
| `time/timeseries_*.png` | série de passo de tempo (§8.3) |
| `anim/ss1_3d_N401_alpha.mp4`, `.gif` e 11 quadros PNG | oleoduto–riser em 3D com o campo 1D de α (N401, 0–65,39 s) |
| `../p03/dt_delay.png` | atraso do 1º SEAL com Δt = 0,5 s (§3) |

- Na animação a geometria é a linha de centro do modelo 1D, com raio exagerado (0,35 m contra D = 52,5 mm) e escala vertical ×2. A cor é o valor de célula, constante por trechos, sem interpolação. Isso está escrito em cada quadro.
- As figuras foram abertas e conferidas (séries de malha e de tempo, quadro de 58,59 s).

## 10. Regressões

`RES/tools_final_regr12.sh` → `evidence/r12/env_final/summary.txt`. Fonte final = binário das campanhas (mesmo sha256).

| Verificação | Resultado |
|---|---|
| Build *release* e `check_all` (debug, verificações de limites) | rc = 0 / rc = 0 |
| `make test` (Fortran) | **31/31** |
| Python (`unittest`) | **123** testes, OK |
| `test_make_deck.py` | **6/6** |
| CLI | **8/8** |
| Default (N51, Δt 0,125 s, 0–20 s) contra `cf746ef` | **byte-idêntico**: `monitor`, `conservation`, `fields`, `boundary_conditions`, `junction_transmission`, `momentum_ledger`, `checkpoint`, `rejected_proposals`, passos 1–12 e contrato (exceto `input_file`) |
| `ASSEMBLED`, `COMPLEX_STEP`, `PIECEWISE` (opções das rodadas 10–11) | monitor **bit a bit** igual às corridas anteriores |
| `u1_storage='DELTA'` contra o default | 161/161 instantes; max \|Δp\| = 7,6e-10 Pa |
| `junction_seal_ijac_u2='PRESSURE'` contra o default | 161/161; max \|Δp\| = 1,0e-9 Pa |
| `dissipation_mode='PICARD'` contra o default | 161/161; max \|Δp\| = 0,75 Pa (esquema diferente, §2) |

Nenhuma opção nova altera o default. `DELTA` e `PRESSURE` mudam o resultado no nível do arredondamento em 0–20 s (antes do 1º SEAL).

## 11. Matriz de status

| Item | Gate | Status | Evidência |
|---|---|---|---|
| P0.1 | 3 colunas restantes verificadas sem FD inadmissível | **PASS** | `p01/jfwd.csv`, `jfwd_pressure.csv`, `jfwd_summary.json` |
| P0.1 | defeito da coluna U₂ da 1ª célula do riser | **PASS** por opção (`junction_seal_ijac_u2='PRESSURE'`); default inalterado | idem |
| P0.2 | resíduo aceito é consistente e conservativo em `tol_res` | **PASS** para o esquema semi-implícito (D congelada), com o desvio contra o implícito medido | `p02/full_residual_lag.csv.gz`, `monitor_*.csv.gz` |
| P0.2 | resíduo completo R(U; D(U)) ≤ `tol_res` | **PASS** até 53,05 s (`PICARD`, N51); **FAIL** depois | `p02/full_residual_picard.csv.gz`, `picard_MANUAL_STOP.txt` |
| P0.2 | Newton totalmente acoplado com ∂D/∂U analítico | **NOT_VERIFIED** (não implementado) | — |
| P0.3 | mecanismo do atraso com Δt = 0,5 s demonstrado | **PASS** | `p03/dt_delay.json`, `higher_modes.json`, corridas `SEED_N101_*` |
| P0.4 | incremento δρ_l no H7, opt-in | **PASS** | `p04/pressure_delta.json`, fixtures, corridas `DLT_*` |
| P0.4 | variante δp | **NOT_VERIFIED** | — |
| P1.1 | convergência, continuidade e custo da curva PIECEWISE | **PASS** | `p11/substeps_convergence.json`, `family_*.csv.gz`, `cost_run_status_*.txt` |
| P1.1 | referência independente em precisão estendida | **NOT_VERIFIED** | — |
| P1.1 | cruzamento de regime isolado em corrida N101 | **NOT_VERIFIED** | — |
| P1.2 | MUSCL implícito integrado | **NOT_VERIFIED** (não integrado) | — |
| P1.2 | protótipo isolado, equilíbrio com vazão | ordem 2,00 de truncamento **PASS**; equilíbrio discreto **NOT_VERIFIED** (estagnação ≈ 5e-7) | `p12/flow_equilibrium.json` |
| P1.3 | fechamento de contracorrente inclinada | **BLOCKED** (lacuna de dados, §7) | §13 |
| P2 | convergência de malha e de tempo, 1º intervalo | **PASS** (1ª ordem; extrapolação indicativa) | `viz/mesh/events.csv`, `viz/time/events.csv` |
| P2 | N401 | **PASS** até 65,39 s (recusa 1071) | `runs/DLT_N401_dt0.125` |
| P2 | ciclo-limite; comparação com Baliño et al. (2010) | **NOT_VERIFIED** (bloqueado por P1.3) | §8.6 |
| Visualização | séries, mapas espaço–tempo, 3D, PNG/GIF/MP4 | **PASS** | `viz/` |
| Decks | parâmetros efetivos | **PASS** (57/57), auditoria completa feita **depois** das campanhas | `deck_audit/audit_all.csv` |
| Regressões | default e opções anteriores preservados | **PASS** | `env_final/summary.txt` |
| Governança | sem push/merge; `main` = `f3717dd`; PR #5 intocado | **PASS** | `git rev-parse main` |

## 12. Comandos, binários, evidência e commits

**Binários** (`RES/bin`, sha256):

| Binário | sha256 | Uso |
|---|---|---|
| `prims_f_r12_final` = `prims_f_r12_campaign` (= `prims_f_r12f`) | `00a1045f7be85b11b2578a490860b8e5d391c0cccb5cf64a1c6fe1667c9e6564` | fonte final; campanhas `DLT_*`, regressões, auditoria de decks |
| `prims_f_check_all` | `cf160039a36284f08316b7b889cd1ad2a508ea80a822c105056f782eb4c695d0` | build com verificações |
| `prims_f_r12a` … `r12e` | `b2e4e599…`, `476ac67f…`, `316bca08…`, `2c508d34…`, `8d34cb6d…` | estágios intermediários (P0.1–P0.3, primeiras versões do `DELTA`) |
| `prims_f_r11_campaign` | `6c54dd50…` | corridas `ASM_*` (`DOUBLE`), inclusive `ASM_N401` |

**Comandos principais** (`D = validation/diagnostics/ss1_mesh_20261123`):

```bash
# P0.1: colunas do Jacobiano por diferença avançada admissível
PRIMS_JACOBIAN_FWD_OUT=jfwd.csv PRIMS_JACOBIAN_FWD_U2MAX=1e-9 prims_f jf.nml
# P0.2: resíduo completo dos estados aceitos
PRIMS_FULL_RESIDUAL_OUT=full_residual_lag.csv prims_f lag.nml
# P0.3: projeção modal e amortecimento por Δt
python3 $D/dt_delay_analysis.py
# P0.4: erro estático da pressão e campanhas
python3 $D/pressure_delta_test.py
BIN=$RES/bin/prims_f_r12_campaign $D/run_case.sh DLT_N401_dt0.125 43200 nodes=401 n_riser=401 \
  initial_u_file="'$RES/ic/U_N401_dp250.txt'" time_dim=130.0 dt_max_s=0.125 \
  "chexal_derivative='COMPLEX_STEP'" "junction_t1_acoustic_curve='PIECEWISE'" \
  "newton_jacobian='ASSEMBLED'" "u1_storage='DELTA'"
# P1.2: protótipo MUSCL com vazão
python3 $D/muscl_flow_equilibrium.py
# decks: o que o solver lê
python3 $D/deck_audit.py --all $RES/bin/prims_f_r12_final audit_all DECKS/
# figuras e animação
python3 $D/plot_temporal_pyvista.py OUT --series N51=... N101=... N201=... N401=...
# regressões
$RES/tools_final_regr12.sh
```

Scripts de campanha preservados em `RES/tools_*.sh` (`tools_dlt_chain.sh`, `tools_p02*.sh`, `tools_p03_seeds*.sh`, `tools_p04b.sh`, `tools_p11.sh`, `tools_anim12.sh`, `tools_final_regr12.sh`).

**Evidência leve** (versionada, 9 MB): [evidence/r12/](../validation/diagnostics/ss1_mesh_20261123/evidence/r12/) — `p01`, `p02`, `p03`, `p04`, `p11`, `p12`, `deck_audit`, `viz`, `env_final`, `runs` (status, contrato, deck e `monitor.csv.gz` de cada corrida `DLT_*`, `SEED_*`, `R0k/R0l_*` e `ASM_N401`). A evidência bruta completa fica em `RES/r12` e `RES/runs`.

**Commits locais** (sem push): ver a entrada da rodada 12 em [CODEX_HANDOFF_STATE.md](CODEX_HANDOFF_STATE.md).

**Próximos passos, em ordem de retorno:**
1. Fechamento de contracorrente inclinada: obter dados de fração de vazio em D ≈ 50 mm, 10–30° da vertical. É o único bloqueio do ciclo-limite e da comparação com Baliño.
2. Erro temporal: Δt menor ou integração de 2ª ordem; hoje ele é 5–6× o erro de malha.
3. Custo da face da junção (96 % da CPU em N51): Jacobiano implícito do selo.
4. MUSCL implícito: isolar a estagnação do equilíbrio discreto antes de integrar.
5. Newton totalmente acoplado (∂D/∂U analítico), se o resíduo completo for exigido além de 53 s.

## 13. Referências

- Baliño, J. L.; Burr, K. P.; Nemoto, R. H. (2010). *Modeling and simulation of severe slugging in air–water pipeline–riser systems*. Int. J. Multiphase Flow 36, 643–660. **Medições experimentais** do SS1: T_exp = 85,6 s, Δp_exp = 0,51 bar na base do riser. Os resultados numéricos publicados no mesmo artigo não são usados como referência.
- Chexal, B. et al. (1992). *Void Fraction Technology for Design and Analysis*. EPRI.
- Ghiaasiaan, S. M.; Taylor, K. E.; Kamboj, B. K.; Abdel-Khalik, S. I. (1995). Nucl. Sci. Eng. 119, 182–194 ([OSTI 46152](https://www.osti.gov/biblio/46152-countercurrent-two-phase-flow-regimes-void-fraction-vertical-inclined-channels); [ANS](https://www.ans.org/pubs/journals/nse/article-24084/)).
- Hasan, A. R.; Kabir, C. S.; Srinivasan, S. (1994). *Countercurrent bubble and slug flows in a vertical system*. Chem. Eng. Sci. ([resumo](https://typeset.io/papers/countercurrent-bubble-and-slug-flows-in-a-vertical-system-a61ixlszlp); [OSTI 87496](https://www.osti.gov/biblio/87496)).
- Zapke, A.; Kröger, D. G. (1996). Int. J. Multiphase Flow 22, 461–472; Zapke (1997), tese, Stellenbosch ([repositório](https://scholar.sun.ac.za/items/94f04c03-77df-481a-bcbd-18c904e4f9b8/full)).
- Deendarlianto et al. ([2006](https://pse.ugm.ac.id/wp-content/uploads/sites/36/Deendarlianto_2006.pdf), [2010](https://pse.ugm.ac.id/wp-content/uploads/sites/36/Deendarlianto_2010.pdf)); tese UGM, CCFL em D = 50 mm ([UGM](https://etd.repository.ugm.ac.id/home/detail_pencarian_downloadfiles/1806025)); *flooding* em D = 51 mm ([OSTI 5116550](https://www.osti.gov/biblio/5116550)); Lillibridge et al. (1994) ([OSTI 5314859](https://www.osti.gov/biblio/5314859)).
- Audusse, E. et al. (2004). SIAM J. Sci. Comput. 25, 2050–2065 (reconstrução hidrostática).
- Dekker, T. J. (1971). *A floating-point technique for extending the available precision*. Numer. Math. 18, 224–242; Knuth, TAOCP v. 2 (two-sum sem erro).
- Hairer, E.; Wanner, G. *Solving ODEs II* (amortecimento do Euler implícito, G = 1/(1 − λΔt)).
