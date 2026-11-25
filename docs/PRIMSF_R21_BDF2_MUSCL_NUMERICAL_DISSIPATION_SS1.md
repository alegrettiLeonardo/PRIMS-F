# PRIMS-F — Rodada 21: BDF2 e MUSCL no solver, dissipação numérica e ciclo SS1

Data: 25/11/2026. Worktree `PRIMS-F-ss1-mesh-20261123`, branch
`implementation/ss1-mesh-muscl-countercurrent-20261123`. Commits locais incrementais; nada foi enviado
(`push`), mesclado ou alterado em `main` (`f3717dd`) e no PR #5.

Premissa de Burr preservada: domínio conservativo único oleoduto–riser, massas das fases, momento da
mistura com inércia, drift-flux, volumes finitos, SUBCELL/ALE só nas frentes rastreadas. Nenhuma EOS,
geometria, condição de contorno, tolerância (`tol_res = 1e-10`) ou padrão foi alterado: o executável com
as opções padrão é idêntico bit a bit ao da R20 (§7). BDF2 com as frentes e MUSCL são opt-in. Nenhum
parâmetro foi ajustado a dados experimentais; o limitador de MUSCL foi escolhido antes das corridas
(van Leer, simétrico e diferenciável fora dos extremos), não pelo período. Nenhum recorte, piso,
remoção de massa ou relaxação de guarda de admissibilidade.

## 0. Resultado em uma página

1. **BDF2 com as frentes SUBCELL/ALE implementado e qualificado (P1.1–P1.3).** Malha fixa: a lei de
   conservação geométrica é trivial e a história é conservativa. A positividade vem da condição suficiente
   (1+g)U^n − gU^{n−1} ≥ 0, com recuo registrado para Euler. Ordem 2 medida nos fixtures suaves e com frente
   no oleoduto (razões de Cauchy 4,0 contra 2,0 do Euler). Restart formato 3 com histórico: 6 reinícios bit a
   bit (Roe e MUSCL) e recusas corretas. No SS1, o BDF2 recua para Euler em 2,8 % (Roe) e 0,6 % (MUSCL) dos
   passos, sempre no gás junto à junção.
2. **MUSCL implementado no resíduo implícito (P1.4–P1.5).** Variáveis conservativas, incrementos em forma de
   razão (massas reconstruídas não negativas em ponto flutuante), Jacobiano exato pentadiagonal, 84 128
   verificações independentes (ordem 1,97–1,98). Faces da junção e das frentes em primeira ordem por
   construção. Custo: +18–21 % de iterações de Newton.
3. **DOE 2² em N51 (P2.1): oito ciclos estabelecidos em cada ponto.** Períodos 71,69 / 72,97 / 72,50 /
   73,61 s (A/B/C/D); E_t = +1,20 s, E_h = +0,73 s, E_th = −0,08 s. A redução de dissipação alonga o ciclo,
   aumenta amplitude, penetração e α máx., e os dois efeitos são aditivos.
4. **Refino (P2.2–P2.4).** Euler + Roe: ordem temporal 1,16 no período (Richardson 72,32 s); o BDF2 converge
   por cima (em Δt 0,0625 s seu erro no período tem a mesma ordem do Euler, com sinal oposto). Com MUSCL,
   N51 → N101 muda o período em +0,03 s, contra +0,39 s com primeira ordem: o MUSCL elimina quase todo
   o erro espacial em N51. Estimativa **T∞ ≈ 73,2 ± 0,2 s**, dentro do envelope da R20 e mais estreita que
   ele. **O erro de discretização da linha de base é ≈ −1,5 s; a distância ao experimento (85,6 s) não é
   numérica.**
5. **EOS de Burr (EXPLORATORY).** A linha de base usa o gás barotrópico da dissertação (C_g = 343 m/s, ρ_g
   28,5 % menor que o gás isotérmico de Burr). Com o gás isotérmico, o período sobe de 71,69 para **77,19 s**
   (+7,7 %), a amplitude cai para 0,203 bar e x máx. para 2,68 m: os três valores se aproximam do modelo
   publicado (80,4 s, 0,22 bar, 2,92 m). É o maior efeito medido na rodada. A linha de base não foi alterada.
6. **Jacobiano em alta precisão (P0.5): PASS.** Junção e frente do riser: a diferença cresce como 1/h (ruído
   da referência, não do Jacobiano). MUSCL: correto quando h < ΔU entre células. U2 evanescente: a referência
   em **precisão quádrupla** concorda com o Jacobiano analítico em ≤ 5,3·10⁻¹³ (37/37 colunas), onde a dupla
   precisão errava até 140 %.
7. **Regressões: PASS.** Suíte completa de `8d6f115`; linha de base R18 bit a bit com r21a, r21e e r21h; 35/35
   testes; restart Euler e BDF2; executável padrão idêntico ao da R20.
8. **Limites encontrados com baixa dissipação.** BDF2 em N101 para por refluxo no contorno de saída após o
   blowdown (3133) e, com MUSCL, por frente do riser sem decomposição (6204). Com Δt 0,015625 s, Euler e BDF2
   param na formação do selo (6200). Com Δt 0,125 s, o BDF2 para numa ponte líquida quase degenerada na
   junção (9623). Todos têm causa localizada e estado registrado; nenhum foi contornado com piso ou recorte.
9. **Correspondência com Burr (§2).** Equações (1)–(29) mapeadas; líquido compressível e junção T1
   conservativa são extensões explícitas; defeitos de impressão das Eqs. (9), (50), (81), (100)–(103) e (108)
   registrados.

### Matriz de estado

| Gate | Estado | Evidência principal |
|---|---|---|
| P0.1 Regressão completa de `8d6f115` | **PASS** | `regression/r20_final_summary.txt`; r20b inválido para restart |
| P0.2 `R20_SS1_BASELINE` | **PASS** | `baselines/R20_SS1_BASELINE.{overrides,json}`, `run_r20_baseline.sh` |
| P0.3 TRACE / NO_LIQUID / FIXED_POINT / balanços por ciclo | **PASS** | §3.3; dissolução única com α_B = 0,0027 (não é gás de arredondamento) |
| P0.4 ≥ 5 ciclos estabelecidos | **PASS** (N51, 4 esquemas; N101 Euler + Roe) | 8 ciclos em A–D; 6 em A N101 |
| P0.5 Colunas críticas do Jacobiano | **PASS**; pentadiagonal em quádrupla **NOT_VERIFIED** | §3.5; `jacobian_quadruple.json` |
| P1.1 BDF2 + SUBCELL/ALE | **PASS** (implementação e ordem); robustez **FAIL parcial** | G1/G2 ordem 2; G3 sem ordem; paradas 9623 (Δt 0,125) e 3133 (N101) |
| P1.2 Restart BDF2 | **PASS** | 6 reinícios bit a bit, 2 recusas, Euler → BDF2 aceito |
| P1.3 Positividade BDF2 | **PASS** | condição suficiente; 335/45 recuos registrados, classificados |
| P1.4 MUSCL no resíduo implícito | **PASS**; bem balanceado **FAIL** (transiente) | 84 128 verificações; ordem 1,97–1,98 |
| P1.5 MUSCL + SUBCELL | **PASS** em N51; N101 com BDF2 **BLOCKED** | 800 s com Euler e BDF2; 6204 em N101 |
| P1.6 Fluxo de gás estável | **NOT_IMPLEMENTED** | formulação em §4.6 |
| P2.1 DOE 2² | **PASS** (N51) | `doe_N51.json`, `doe_effects.png` |
| P2.2 Refino temporal/espacial | **PASS** com Euler e MUSCL; BDF2 com 2 níveis | `refinement.json`, `refinement_period.png` |
| P2.3 Convergência conjunta | **EXPLORATORY** (T∞ ≈ 73,2 ± 0,2 s) | §6.2 |
| P2.4 ≥ 5 ciclos nos refinos | **PASS** em 7 corridas | §6.2 |
| P2.5 Blowdown | **EXPLORATORY**: não é numérico | §6.2.1 |
| Sensibilidade à EOS de Burr | **EXPLORATORY** | §6.4 |
| P3 contorno de saída em refluxo | **BLOCKED** (não implementado; agora no caminho crítico de N101) | §6.3 |
| P3 recessão, Chexal, comparação experimental | **NOT_IMPLEMENTED** | — |
| Limitadores minmod/MC no ciclo estabelecido | **NOT_VERIFIED** (130 s apenas) | §4.4 |

## 1. Proveniência

| Binário | sha256 (16) | Fonte | Uso |
|---|---|---|---|
| `prims_f_r20g` = `prims_f_r20_final` | `658e9a2b3507adb1` | `8d6f115` (R20) | regressão P0.1 (recompilado: mesmo hash) |
| `prims_f_r21a` | `55b01103107403d4` | `e741697` | BDF2 + SUBCELL, restart formato 3; regressão de opções |
| `prims_f_r21b` | `9df74268ad4ffe5f` | — | MUSCL, 1ª versão: faces fora do intervalo do estêncil por arredondamento; **substituído**, sem campanha |
| `prims_f_r21c` | `b253d6cbf75c4e91` | — | MUSCL com incrementos em forma de razão; fixtures de ordem G1–G3, auditorias `MJAC_*`, `A130_N51`, `M130_N51_VL` |
| `prims_f_r21d` | `ba4c340242a8ec7f` | — | inclinações unilaterais junto à junção e às frentes: **estagnação do Newton** em 23,73 s (`MD130_N51_VL`); revertido |
| `prims_f_r21e` | `4aa499368152d8b9` | `72f95ce` | MUSCL final; DOE N51/N101, refino temporal, `ME130_*` |
| `prims_f_r21f` | `fbd4641d33c21aa9` | — | auditoria em instantes dados (diagnóstico); idêntico a r21e bit a bit em 20 s de MUSCL |
| `prims_f_r21g` | `3e5daad79d89b693` | `12686e8` sem o item de relatório | passo de FD da coluna de gás configurável (diagnóstico); auditorias `EV*`, restart BDF2, EOS |
| `prims_f_r21h` | `d624b6be4c5a0107` | `12686e8` | **final**: status 6201/6202/6204 relatados como `FRONT_BOOKKEEPING`/`RISER_HEAD`; regressão final, corridas `*_T40` |
| `prims_f_r21g_quad` | `319417fe6ed7b331` | mesmas fontes, `wp = real128` | referência em precisão quádrupla (P0.5); nunca usado em campanha |

O binário `prims_f_r20b` (`5f70402792d3af77`, E/S recursiva no checksum do restart) é **inválido para
restart** e não foi usado em nenhuma evidência desta rodada. Todas as corridas passam por
`run_preflight.sh` (manifesto, SHA do código, hash do binário, diretório exclusivo); cada comparação usa
um único binário, salvo as regressões, que comparam binários por construção. PDF de Burr consultado:
`sistema_oleoduto_riser.pdf`, 15 páginas, sha256 `9f115779783f87a58719e730f1c3a35c331d221361bff1c78ffed9306f7feb1d`
(210 856 bytes). A transcrição `figs/sistema_oleoduto_riser.txt` (sha `c7a0388377c09150`) é **outra
versão** e não foi usada.

## 2. Correspondência com Burr

### 2.1 Equações

| Burr (PDF) | Conteúdo | PRIMS-F | Classe |
|---|---|---|---|
| (1), (16) | massa de líquido, −∂α/∂t + ∂j_l/∂s = 0 (líquido incompressível) | U1 = (1−α)ρ_l, F1 = ρ_l j_l, ρ_l = ρ_l0 + (p − p_l0)/C_l², C_l = 1498 m/s | **extensão** (líquido compressível, dissertação [D]); recupera (1) quando C_l → ∞ |
| (2), (17) | massa de gás, ∂(Pα)/∂t + ∂(P j_g)/∂s = 0 (gás ideal isotérmico, ρ_g = P/RT) | U2 = αρ_g, F2 = ρ_g j_g, ρ_g = p/C_g² | forma de Burr; **o valor de C_g difere** (2.2) |
| (3), (18) | momento da mistura com inércia: ρ_l{∂_t j_l + ∂_s(j_l u_l)} + (1/RT){∂_t(P j_g) + ∂_s(P j_g u_g)} = −∂_s P ± ρ_m(g sen β − (2/D) f_m j\|j\|) | U3 = ρ_l j_l + ρ_g j_g, F3 = (1−α)ρ_l u_l² + αρ_g u_g² + p, S3 = −ρ_m g sen θ − 2 f_F ρ_m j\|j\|/D | forma conservativa de Burr; com ρ_l(p) a densidade entra na derivada (consistente com a extensão) |
| sinais de (3) e (18) | oleoduto: β é a declividade (descendente), +g sen β; riser: −g sen θ | θ medido no sentido do escoamento, θ = −β no oleoduto; um único S3 | equivalente |
| (4), (19) | Re_m = ρ_m D\|j\|/μ_m, μ_m = αμ_g + (1−α)μ_l | idem | Burr |
| f_m | não especificado | Fanning: 16/Re (Re < 2000), interpolação linear 2000–2300, aproximação explícita turbulenta | complemento do código ([IMPLEMENTATION_PHYSICS.md] §3) |
| (5)–(6), (20)–(21) | j_l = (1−α)u_l, j_g = αu_g | idem | Burr |
| (7)–(13) | fechamento estratificado no oleoduto (equilíbrio de tensões, D_l, D_g, Re_l, Re_g, f_i constante) | `closure_pipe = 1` (STRATIFIED) | Burr |
| (9) | u_i: o 1º ramo está impresso como "Re_l ≥ 2000" (deveria ser ≤ 2000; os ramos 1 e 3 se sobrepõem); idem (50) | código: 1,8 u_l para Re_l ≤ 2000, interpolação até 2200, u_l acima | **defeito de impressão**; o código segue a leitura coerente |
| (14), (22)–(23) | drift-flux j_g = α(C_d j + U_d) | Bendiksen na variante de Baliño, Burr e Nemoto (2010), `closure_riser = 2` | forma de Burr; correlação de [BNB] |
| (15) × (53)–(54) | critério de transição estratificado ↔ não estratificado | não usado na linha de base (fechamento fixo por trecho) | auditoria anterior preservada em `BURR15_SOURCES.md`: (15) usa ρ_l e S_l; (53)–(54) usam ρ_g e A |
| (24)–(26) | j_l = Q_l0/A e ρ_g j_g = ṁ_g0/A em s = 0; P = P_t no topo | entrada: F1 = G_l = ρ_l0 j_l0, F2 = G_g (base STANDARD: P_std/(R_g T_std) j_g0); saída: p = P_s na face | Burr (com a leitura de vazão mássica exigida pelo líquido compressível) |
| (27)–(29) | compatibilidade na junção: j_l, j_g e P contínuos | junção T1 conservativa: G_l, G_g **e F3** comuns na face; p salta pela diferença de fluxo de momento | **transmissão conservativa** (2.3) |
| (75), (100)–(108) | estacionário | inicialização própria do código (catenária, H(p,s) conservativo) | (100)–(101) imprimem Φ/∂P em vez de ∂Φ/∂P; (108), ramo do riser, imprime P j_g/α_p em vez de α_r; (81), (101), (103) imprimem "s1+" |

### 2.2 Equação de estado do gás: desvio de Burr na linha de base

Burr (§1–3) e Baliño, Burr e Nemoto (2010, §2 e §7) usam gás ideal **isotérmico**, ρ_g = P/(R_g T). Os
decks SS1 de todas as rodadas usam `gas_eos='BAROTROPIC'` com `Cg_fixed = 343 m/s` (tabela 6.1 da
dissertação), isto é, ρ_g = p/343². Com R_g = 287 J/(kg K) e T = 293,25 K, R_g T = 84 163 m²/s² contra
343² = 117 649 m²/s²: **a densidade do gás da linha de base é 28,5 % menor que a de Burr** à mesma
pressão (343² ≈ γ R_g T, a velocidade isentrópica). A vazão de gás na entrada (base STANDARD) usa o gás
ideal, igual nas duas EOS. O fato já estava registrado em `BENCHMARK_REFERENCE.md` §3, mas seu efeito no
ciclo SS1 nunca tinha sido medido. Nesta rodada foi medido como sensibilidade **EXPLORATORY** (§6.4),
sem alterar o padrão nem a linha de base.

### 2.3 Junção: continuidade de Burr × transmissão conservativa

Burr impõe P, j_l e j_g contínuos (27)–(29). A linha de base usa a junção T1 (`junction_model='MATCHED'`,
`junction_transmission='T1'`, `junction_seal='LIQUID_BRIDGE'`): fluxos de massa das fases **e fluxo de
momento** comuns na face, que é a forma conservativa de um domínio único. A pressão, então, salta pela
diferença de Δ(ρu²) entre os dois lados, e j_g salta na razão das densidades. Medido nas quatro corridas
do DOE N51 (800 s, `junction_transmission.csv`): |p_R − p_L| ≤ 355,6 Pa (média de 88 a 89 Pa), isto é,
≤ 0,12 % de p ≈ 3 bar; salto relativo de j_g ≤ 1,27·10⁻³; salto de j_l ≤ 1,6·10⁻⁷ (ρ_l c_l² ≫ Δp).
A transmissão conservativa difere da continuidade literal de Burr nessa ordem; a continuidade literal
exigiria uma força pontual na junção, que é o modo `MATCHED` sem T1, preservado como opção.

## 3. P0 — Robustez

### 3.1 P0.1 — Regressão completa de `8d6f115`

Na worktree separada `PRIMS-F-r20-regr`, em `8d6f115` destacado, foram executados: compilação release e
`check_all` (rc = 0); recompilação idêntica ao `prims_f_r20g` (sha256 `658e9a2b…`); `make test`
**34/34**; 123 testes Python; testes de decks e de preflight (16); 8 testes de CLI; execução padrão
idêntica em 11 saídas (`monitor`, `conservation`, `fields`, `boundary_conditions`,
`junction_transmission`, `momentum_ledger`, `checkpoint`, `rejected_proposals`, `run_status`,
passos 1–12, contrato de fechamento); 11 opções idênticas bit a bit às corridas das rodadas 13–18 (ASM,
CS, PW, DELTA, IJU2, MEMO, NEWTONG, SPLIT, BDF2, PICARD, COUPLED+SPLIT), BENDIKSEN da R14, DYNAMIC_BURR
da R16, SUBCELL da R17, LIMITED da R18; linha de base R18 de 130 s com 9 saídas idênticas bit a bit;
restart Euler com 2 reinícios bit a bit e 2 recusas. Resumo em `evidence/r21/regression/r20_final_summary.txt`.
**PASS.**

### 3.2 P0.2 — `R20_SS1_BASELINE`

Congelada em `baselines/R20_SS1_BASELINE.overrides` (opções da R19 + `riser_head_outlet='TRACE'`,
`riser_head_dissolve='NO_LIQUID'`, `riser_head_start='FIXED_POINT'`) e `run_r20_baseline.sh` (commit
`e741697`); JSON com binários, compilador, decks, ICs, tolerâncias e corridas de referência em
`baselines/R20_SS1_BASELINE.json`. A corrida de referência é `DOE_A_N51` (800 s). **PASS.**

### 3.3 P0.3 — TRACE, NO_LIQUID, FIXED_POINT e balanços por ciclo

Nas quatro corridas do DOE N51 (11 ciclos cada), por ciclo:

| Item | A | B | C | D |
|---|---|---|---|---|
| frentes do riser criadas / cruzamentos / saídas pelo topo (TRACE) | 11 / 545 / 10 | 11 / 550 / 11 | 11 / 550 / 11 | 11 / 550 / 11 |
| padrão por ciclo estabelecido | 1 criação, 50 cruzamentos, 1 saída | idem | idem | idem |
| dissoluções NO_LIQUID | 1 (ciclo 1, 36,45 s) | 0 | 0 | 0 |
| raízes FIXED_POINT selecionadas / sem raiz | 11 / 0 | 11 / 0 | 11 / 0 | 11 / 0 |
| máx. \|resíduo global\| por passo: líquido / gás (kg) | 1,4·10⁻¹³ / 3,2·10⁻¹⁶ | 1,6·10⁻¹³ / 8,2·10⁻¹⁶ | 1,6·10⁻¹³ / 3,0·10⁻¹⁶ | 1,8·10⁻¹³ / 2,9·10⁻¹⁶ |
| máx. resíduo de momento relativo | 3,2·10⁻¹⁴ | 1,8·10⁻¹⁴ | 1,6·10⁻¹⁴ | 4,1·10⁻¹⁴ |

A única dissolução ocorre na frente fraca do transiente inicial (α_B = 0,0027 no passo anterior,
célula 47 do riser). A dissolução exige fração líquida ≤ 0 na célula de entrada **com a mesma referência
α_B**, isto é, gás na célula ≥ α_B ρ_g ≈ 10⁻² kg/m³, dez ordens acima do gás de arredondamento
(≤ 10⁻²⁰ kg/m³). **NO_LIQUID não é acionado por gás de arredondamento.** **PASS.**

### 3.4 P0.4 — Ciclos estabelecidos

Critérios fixados na R19, antes desta campanha: |ΔT| ≤ 0,5 %, |Δ(Δp)| ≤ 0,5 %, |Δx_máx| ≤ 1 % e retorno de
Poincaré ≤ 5·10⁻³ entre ciclos consecutivos; ciclo limite qualificado com ≥ 5 ciclos estabelecidos
consecutivos no fim. **As quatro corridas do DOE N51 têm 8 ciclos estabelecidos consecutivos (ciclos 4–11)**
em 800 s. Retorno de Poincaré: Euler + Roe decai geometricamente (9·10⁻⁴ → 1,2·10⁻⁶, razão ≈ 0,4 por
ciclo); Euler + MUSCL chega a 2,8·10⁻¹⁴ (órbita periódica no arredondamento); com BDF2 o retorno fica em
0,7–3,6·10⁻³ porque os recuos para Euler por positividade (§4.3) mudam de passo de ciclo para ciclo, e o
período oscila ±0,08 s (≈ Δt). O período é medido entre passos aceitos de formação do selo: resolução
de um Δt (0,0625 s). **PASS em N51** (`evidence/r21/fig/doe_convergence.png`).

### 3.5 P0.5 — Colunas críticas do Jacobiano em alta precisão

Três famílias de colunas eram inconclusivas na R20 e nas auditorias MUSCL desta rodada: (i) U3 da vizinha
da junção (célula 52); (ii) U2 e U3 da célula da frente do riser (célula 64); (iii) U2 evanescente acima da
frente (U2 ≈ 10⁻²² a 10⁻²¹, adimensional). O complex-step não se aplica: o resíduo tem `abs`, `max`, ramos
de fechamento e limitadores. Foram usados três instrumentos independentes.

**(a) Dependência do passo, em dupla precisão** (auditorias nos estados de restart 350, 533 e 831):

| Coluna | hrel = 10⁻⁵ | 10⁻⁸ | 10⁻¹⁰ | Leitura |
|---|---|---|---|---|
| célula 52, U3 (passo 533) | 7,0·10⁻⁸ | 1,9·10⁻⁵ | 1,8·10⁻³ | d·h ≈ 7,5·10⁻¹¹ constante: ∝ 1/h |
| célula 52, U3 (passo 350) | 2,9·10⁻⁷ | 1,6·10⁻⁵ | 7,4·10⁻⁴ | cresce com 1/h (d·h 10⁻¹² → 5·10⁻¹³) |
| célula 64, U2 (passo 831) | 1,1·10⁻⁷ | 3,2·10⁻⁵ | 8,3·10⁻⁴ | cresce ≈ h^−0,75 |
| célula 64, U3 (passo 831) | 7,0·10⁻⁸ | 5,8·10⁻⁶ | 7,8·10⁻⁶ | patamar de ~7·10⁻⁶ para h ≤ 10⁻⁸ |
| célula 52, U1 (passo 533) | 0,60 | 2,7·10⁻⁷ | 2,0·10⁻⁶ | ramo cruzado com h = 10⁻⁵ |

Nas colunas U3 da célula 52 e U2 da célula 64, a diferença cresce quando h diminui (no passo 533, exatamente
∝ 1/h, com d·h ≈ 7,5·10⁻¹¹): é o ruído da própria referência, no nível das tolerâncias dos solves internos
da junção e da frente, não erro do Jacobiano. Com hrel = 10⁻⁵ (truncamento removido por Richardson), as
colunas (i) e (ii) são consistentes em ≤ 3·10⁻⁷. Na coluna U3 da célula 64, a diferença não cresce com 1/h:
para h ≤ 10⁻⁸ ela fica num patamar de 6–8·10⁻⁶ relativo. A leitura provável é a derivada da iteração
interna da decomposição da frente, truncada na tolerância, que entra na diferença finita mas não no
Jacobiano montado (derivada da solução convergida). O efeito é ≤ 10⁻⁵ relativo, irrelevante para o Newton,
mas a causa é **NOT_VERIFIED**. Na coluna U1 da célula 52, a perturbação de 10⁻⁵ cruza a troca de
configuração do selo; com 10⁻⁸ ela é consistente.

**(b) MUSCL num estado exato** (arquivo U de 17 dígitos, estado após o passo 831 + 0,3 s; células 66–102
cheias de líquido com gás evanescente). Com hrel = 10⁻⁵, 72 colunas U1/U3 discordam em 20–64 %: o passo
(10⁻⁵ U1) é maior que as diferenças entre células (ΔU1 ≈ 8,5·10⁻⁷), e a diferença finita atravessa regimes
do limitador. Com hrel = 10⁻⁷: **0** colunas inconsistentes; com 10⁻⁹: 2 (10⁻⁴, arredondamento). Com
minmod e hrel = 10⁻⁵, 206, pelo mesmo motivo (o minmod troca de ramo em |a| = |b|). **O Jacobiano MUSCL
está correto**; a escala de linearidade do limitador é a diferença entre células.

**(c) Precisão quádrupla** (`r21_quad_build.sh`: as mesmas fontes com `wp = real128`, DGEEV/DGESV/DGBSV em
binary128). Mesmo estado exato (U1 = palavra alta + palavra baixa somadas exatamente), primeira ordem,
hrel = 10⁻¹² e passo das colunas de gás h = 10⁻⁶ U2:

| Colunas | dupla (hrel 10⁻⁵, h = 0,25 U2) | quádrupla | Jacobiano montado: dupla × quádrupla |
|---|---|---|---|
| U2 evanescente (37 colunas) | até 1,42 de diferença relativa (referência inválida) | **≤ 5,3·10⁻¹³** | iguais nos 9 dígitos gravados |
| riser cheio (células 66–102, U1/U3, 74 colunas) | ≤ 4·10⁻¹¹ | ≤ 2,8·10⁻²² | iguais |
| oleoduto e base do riser (células 1–65, 195 colunas) | ≤ 1,9·10⁻⁶ | mediana 2·10⁻⁶, máx. 2·10⁻² | iguais |

Nas colunas evanescentes, a referência quádrupla concorda com o Jacobiano analítico em ≤ 5,3·10⁻¹³ (37 de 37 colunas): a
discrepância de dupla precisão era integralmente o piso de arredondamento do fluxo de gás de Roe
(~3·10⁻²⁰ contra um sinal U2·u_g ~ 10⁻²¹). Nas colunas do oleoduto, a quádrupla com h = 10⁻¹² fica limitada
pelas tolerâncias fixas dos solves internos (`tol = 1e-12`, `tola = 1e-13`); ali a dupla precisão com
hrel = 10⁻⁵ já resolvia. A precisão estendida não substitui convergência interna; não foi usada para
alterar nenhuma tolerância. **PASS** nas três famílias. A auditoria quádrupla com MUSCL foi interrompida
para liberar CPU (`STOP_NOTE.txt`); a pentadiagonal em quádrupla é **NOT_VERIFIED**. Arquivos:
`evidence/r21/jacobian/ev_*.csv.gz`, `jacd_muscl_h*_step*.csv.gz`.

## 4. P1 — Implementação

### 4.1 P1.1 — BDF2 com SUBCELL/ALE

**Formulação.** BDF2 de passo variável, r = Δt_n/Δt_{n−1} ≤ 2:
[(1+2r)/(1+r) U − (1+r) U^n + r²/(1+r) U^{n−1}]/Δt + L(U) = 0, reescrito como
U + Δt_ef L(U) = (1+g) U^n − g U^{n−1}, com g = r²/(1+2r) e Δt_ef = Δt (1+r)/(1+2r). A dissipação congelada
é avaliada no estado extrapolado U^n + r(U^n − U^{n−1}) (`bdf2_dissipation='EXTRAPOLATED'`), ou em U^n
quando esse estado não é admissível (contado em `bdf2_dissipation_fallbacks`).

**Frentes.** As frentes SUBCELL vivem dentro de células fixas: V_i constante e velocidade de malha nula,
de modo que a lei de conservação geométrica é satisfeita trivialmente (os coeficientes somam zero, e um
estado constante é preservado). U^n e U^{n−1} são médias de célula verdadeiras, porque os remapeamentos
conservam o conteúdo das duas células envolvidas. Assim, o termo de história é conservativo sem
remapeamento adicional, e a soma dos resíduos telescopa os fluxos exatamente como no Euler implícito.
As condições de Rankine–Hugoniot da frente (`front_split_rh`) usam apenas o estado novo e permanecem as
mesmas. Eventos de topologia (formação, cruzamento, desaparecimento, chegada à junção) reiniciam a
história com um passo de Euler (`EVENT`).

**Opções.** `time_scheme='BDF2'` com `junction_front='SUBCELL'` exige
`bdf2_admissibility='HISTORY'` (nova; o padrão `EXTRAPOLATION` não muda).

**Fixtures (Δt fixo, referência = BDF2 com o menor Δt).** Erro máximo relativo de U nas células físicas
no tempo final:

| Fixture | Conteúdo | Euler: ordem observada | BDF2: ordem observada | Razões de Cauchy BDF2 |
|---|---|---|---|---|
| G1 (0–15 s, do IC) | estado suave, sem frente | 0,81 → 0,97 | 2,08 → 2,34 | 4,22 / 4,13 / 4,08 |
| G2 (64,7–69 s) | frente no oleoduto, sem cruzamento | 0,47 → 0,99 | 1,99 → 2,32 | 3,90 / 3,98 / 3,99 |
| G3 (99,7–101,1 s) | cruzamentos da frente do riser | não identificável | não identificável | irregulares |

Em G1 e G2, **BDF2 tem ordem 2** e Euler ordem 1, sem nenhum recuo por positividade. Em G3, os
cruzamentos são eventos discretos resolvidos no passo; as duas sequências convergem de modo irregular, e
a diferença BDF2 − Euler no mesmo Δt cai de 4,5·10⁻² (Δt = 0,125 s) para 1,2·10⁻³ (Δt = 0,00195 s).
Ordem acima de 1 não é demonstrável ali (`evidence/r21/fig/bdf2_temporal_order.png`). Os fixtures de
estado constante, frente de velocidade conhecida, saída pelo topo e mudança de topologia estão cobertos
pelo SS1 completo (§3.3–3.4, §6), não por casos analíticos isolados. Fixtures F1–F3 (binário r21a)
falharam na leitura do namelist (aspas removidas por `eval` no script) e **não são evidência**.

**Robustez.** BDF2 + SUBCELL completa 800 s em N51 com Δt máx. 0,0625 s, com e sem MUSCL. Com Δt máx.
0,125 s, a trajetória BDF2 do deck de referência para em 28,398 s com status **9623**: a dissipação em
U^n falha no solve da ponte líquida da junção (código 1623, "no admissible damped step"), com a frente do
oleoduto na última célula e φ = 8,9·10⁻⁵, a 0,1 mm de chegar à junção. A falha é no estado aceito, não no
termo de história; o BDF2 só conduziu a trajetória até essa configuração quase degenerada (ponte líquida
de largura → 0). Em N101 com Δt 0,0625 s, B para em 113,84 s com status **3133**: refluxo da mistura na
face de saída (U3 = −0,57 na célula de saída) logo após a frente do riser deixar o topo; o contrato do
contorno de saída recusa refluxo sem dado de entrada (§6.3). Com Δt máx. 0,015625 s, **o Euler também
para** na formação do selo (6200 em 24,47 s; BDF2 + Roe em 24,38 s): o selo se forma e a frente chega à
junção 15 ms depois, e a decomposição da célula da frente sai do intervalo admissível. BDF2 + MUSCL passa
de 40 s nesse Δt. **FAIL parcial**: limites de robustez caracterizados, nenhum causado pelo termo de
história do BDF2.

### 4.2 P1.2 — Restart com o histórico BDF2

Formato 3 do restart: U^{n−1}, palavras baixas de U1 (DELTA) de U^{n−1}, motivo do último passo e
contadores BDF2. Arquivos de formato 1–2 continuam aceitos por corridas Euler; um arquivo com histórico
BDF2 em formato < 3 é recusado; um arquivo BDF2 lido por uma corrida Euler é recusado (a história seria
descartada em silêncio); um arquivo Euler lido por uma corrida BDF2 é aceito, e o primeiro passo é Euler
(motivo registrado `EVENT`).

Regressão `baselines/check_restart_bdf2.sh` (corrida contínua de 110 s com restart a cada 5 s; reinícios a
partir de t ≥ 60 s, frente líquida avançando no oleoduto, e t ≥ 97 s, frente do riser rastreada; 11 saídas,
inclusive `bdf2_steps.csv` e `bdf2_history.csv`, mais o checkpoint final, comparadas bit a bit):

| Variante | Reinício | Resultado |
|---|---|---|
| BDF2 + Roe, Δt 0,0625 s | após o passo 985 (t = 60,12 s; 790 passos BDF2 até 110 s) | **PASS** |
| BDF2 + Roe, Δt 0,0625 s | após o passo 1626 (t = 100,18 s; 157 passos BDF2) | **PASS** |
| BDF2 + MUSCL, Δt 0,0625 s | após o passo 996 (t = 60,20 s; 794 passos BDF2) | **PASS** |
| BDF2 + MUSCL, Δt 0,0625 s | após o passo 1638 (t = 100,32 s; 154 passos BDF2) | **PASS** |
| BDF2 + MUSCL, Δt 0,125 s | após os passos 602 (60,58 s) e 930 (100,75 s) | **PASS** |

Recusas: arquivo truncado recusado ("truncated state"); arquivo BDF2 lido por uma corrida Euler recusado ("option set differs from this run": a assinatura do esquema temporal difere). Arquivo Euler lido por uma corrida
BDF2: aceito com mensagem; o primeiro passo é Euler e seguem 91 (Roe) e 109 (MUSCL) passos BDF2 até 62 s. O motivo
registrado é `EVENT`, não `START`, porque o contador de passos não é zero após o restart; o script esperava
`START` e marcou FAIL, e o critério foi corrigido para "primeiro passo Euler" (a primeira execução do script
ainda tinha um ID de 33 caracteres, recusado pelo preflight; corrigido).
Com Δt 0,125 s, a variante Roe para em 28,398 s (9623, §4.1) antes de qualquer reinício; por isso a
regressão usa Δt 0,0625 s, o Δt do DOE. **PASS.**

### 4.3 P1.3 — Positividade do BDF2

**Condição suficiente.** Com o fluxo de gás limitado pelo doador (`gas_flux_positivity='LIMITED'`), o
passo de Euler mantém U2 ≥ 0 pelo argumento de matriz M. No BDF2, o lado direito é o termo de história
h = (1+g) U^n − g U^{n−1}; com h ≥ 0 por componente de massa, o mesmo argumento vale com h no lugar de
U^n. Zeros exatos (células líquidas de frentes rastreadas) são permitidos. Quando h tem um componente
negativo, o passo é dado com Euler e registrado em `bdf2_history.csv` (passo, tempo, Δt, r, célula,
componente, U^n, U^{n−1}, h). Nenhum estado é modificado.

**Acionamentos no DOE N51 (800 s).**

| | B (BDF2 + Roe) | D (BDF2 + MUSCL) |
|---|---|---|
| passos BDF2 / Euler | 12 523 / 357 (2,8 %) | 12 763 / 80 (0,6 %) |
| Euler por positividade / evento / rejeição / início (passos aceitos) | 321 / 23 / 12 / 1 | 45 / 23 / 11 / 1 |
| linhas de `bdf2_history.csv` (inclui tentativas depois rejeitadas) | 335 | 45 |
| células | 49–53 (vizinhança da junção) | 49–52 |
| componente | gás (U2) em todos | gás (U2) em todos |
| U^n = 0 (fase desaparecida) | 32 | 32 |
| U^n < 10⁻²⁰ kg/m³ (evanescente) | 247 | 3 |
| U^n ≥ 10⁻²⁰ kg/m³ (esgotamento real) | 56 | 10 |

h < 0 equivale a U^n/U^{n−1} < g/(1+g) (1/4 com r = 1): o gás da célula caiu mais de quatro vezes em um
passo. Isso ocorre na formação do selo, quando o gás da vizinhança da junção é expulso, e no decaimento
do gás evanescente da primeira célula do riser. Com MUSCL, os acionamentos evanescentes quase
desaparecem (247 → 3).

### 4.4 P1.4 — MUSCL no resíduo implícito

**Formulação.** Reconstrução das variáveis conservativas com uma inclinação limitada por célula. Os
incrementos das faces têm forma de razão, θ(U_viz − U_i), com θ ≤ 1 em malha uniforme por trecho; assim,
U_i + fl(θ fl(U_viz − U_i)) ≥ 0 em ponto flutuante sempre que U_i, U_viz ≥ 0. As massas reconstruídas são
não negativas sem correção, e os dois valores de face somam 2U_i, de modo que o argumento de positividade
do fluxo de gás limitado pelo doador continua valendo. Limitadores: `MINMOD` (padrão da opção), `VANLEER`,
`MC`.

**Estêncil.** Reconstrução apenas em faces regulares: não na face da junção, não em faces de células
rastreadas, mesmo fechamento dos dois lados, nenhuma célula só líquida. Célula com estêncil de três
células não regular fica com inclinação zero. Inclinação unilateral apenas nas células de contorno
(entrada e saída). A variante com inclinações unilaterais também junto à junção e às frentes (r21d)
estagnou o Newton em 23,73 s, logo após o selo (status 6000), e foi revertida (r21e).

**Jacobiano.** Derivada exata do resíduo reconstruído, com a derivada do limitador no ramo selecionado.
Blocos pentadiagonais (dR_l/dU_{l±2}), resolvidos por `dgbsv` com KL = KU = 8. Opção:
`spatial_reconstruction='MUSCL'`, que exige `LINE_SEARCH`, `LAGGED`, `newton_jacobian='ASSEMBLED'`, Roe,
sem `REDUCED`, sem `use_muscl` (antiga) e sem `jac_dissipation_fd`.

**Testes independentes** (`tests/test_muscl.f90`, **84 128 verificações**, registrado em
`run_unit_tests.py`): ordem do operador espacial 1,97–1,98 em perfis suaves; faces no intervalo do
estêncil (arredondamento do maior valor); massas reconstruídas não negativas em ponto flutuante; soma das
faces igual a 2U_i; ramos e derivadas dos três limitadores; Jacobiano contra diferenças finitas;
inclinação zero junto à junção, a células rastreadas e a células sem gás.

**Não é bem balanceado.** O estado inicial (estacionário de primeira ordem) tem, sob o operador MUSCL,
resíduo O(1) nas células de saída (L1 = 1,97 na célula 102, L3 = 29 na 101, contra 8,8·10⁻³ e 8,7 em
primeira ordem, na célula 52), pela mistura de ordens no contorno e na junção. O efeito é só transiente: o
ciclo limite C converge a 10⁻¹⁴ no retorno de Poincaré (§3.4).

**Custo (130 s, N51):** primeira ordem 420 s / 5 439 iterações de Newton; van Leer 617 s / 8 611;
minmod 545 s / 7 915. No DOE de 800 s (máquina compartilhada), MUSCL usa 18–21 % mais iterações de Newton.

**Sensibilidade ao limitador.** Minmod × van Leer em 130 s: tempos de selo 23,40/52,37/122,09 s ×
23,47/52,48/122,24 s (Δ ≤ 0,15 s). As corridas longas com minmod e MC foram interrompidas para liberar
núcleos (`STOP_NOTE.txt`): sensibilidade no ciclo estabelecido **NOT_VERIFIED**.

### 4.5 P1.5 — MUSCL com SUBCELL

As faces das células rastreadas e a face da junção ficam em primeira ordem (traços da frente, RH e solve
da junção inalterados). Isso é uma decisão de projeto, não uma lacuna oculta: nessas faces o estado já é
reconstruído pela própria frente (dois estados por célula). O ciclo SS1 com MUSCL + SUBCELL completa
800 s em N51 com Euler e com BDF2, com balanço global ≤ 1,8·10⁻¹³ kg. **PASS em N51.**

### 4.6 P1.6 — Fluxo de gás estável

Não implementado. Formulação proposta para a próxima rodada: e₂ᵀ|Ã| = |ū_g| e₂ᵀ + Wᵀ g(Ã), com
g(λ) = (|λ| − |u_g|)/(λ − u_g) e W = ∫U2 ∇u_g, que torna o arredondamento do fluxo de gás de Roe
proporcional a U2. **NOT_IMPLEMENTED.**

## 5. P2 — DOE 2² em N51

Fatores: t, esquema temporal (Euler → BDF2); h, reconstrução espacial (Roe de 1ª ordem → MUSCL van Leer).
A: Euler + Roe (linha de base R20); B: BDF2 + Roe; C: Euler + MUSCL; D: BDF2 + MUSCL. Todas com a linha de
base R20, N = 51 por trecho, Δt máx. 0,0625 s, 800 s, binário r21e. Efeitos sobre as médias dos 8 ciclos
estabelecidos: E_t = [(B−A) + (D−C)]/2, E_h = [(C−A) + (D−B)]/2, E_th = [(D−C) − (B−A)]/2.

| Resposta (média dos ciclos 4–11) | A | B | C | D | E_t | E_h | E_th | disp. máx. ciclo a ciclo |
|---|---|---|---|---|---|---|---|---|
| período selo a selo (s) | 71,69 | 72,97 | 72,50 | 73,61 | **+1,20 (+1,7 %)** | **+0,73 (+1,0 %)** | −0,08 | 0,16 |
| amplitude de p na entrada (bar) | 0,2604 | 0,2661 | 0,2646 | 0,2713 | +0,0062 (+2,4 %) | +0,0047 (+1,8 %) | +0,0005 | 0,0006 |
| p máx. na entrada (bar) | 2,990 | 2,990 | 2,990 | 2,991 | +0,001 | +0,001 | +0,001 | 5·10⁻⁵ |
| penetração máx. do líquido x (m) | 3,316 | 3,436 | 3,490 | 3,616 | +0,123 (+3,7 %) | +0,177 (+5,3 %) | +0,003 | 0,011 |
| formação do slug (s) | 16,50 | 16,27 | 14,94 | 14,52 | −0,32 | **−1,66 (−10 %)** | −0,09 | 0,09 |
| produção (s) | 36,69 | 38,11 | 38,81 | 40,23 | +1,42 (+3,9 %) | +2,12 (+5,8 %) | 0,00 | 0,13 |
| penetração do gás (s) | 10,25 | 10,87 | 10,25 | 10,85 | +0,61 (+5,9 %) | −0,01 | −0,01 | 0,13 |
| blowdown (s) | 8,25 | 7,72 | 8,50 | 8,01 | −0,51 (−6,2 %) | +0,27 (+3,3 %) | +0,02 | 0,13 |
| pico de gás na saída (g/s) | 1,220 | 1,246 | 1,231 | 1,251 | +0,023 (+1,9 %) | +0,008 (+0,6 %) | −0,003 | 0,055 |
| pico de líquido na saída (kg/s) | 2,074 | 2,199 | 2,040 | 2,155 | +0,120 (+5,8 %) | −0,039 (−1,9 %) | −0,005 | 0,030 |
| α máx. no riser (instantâneos) | 0,326 | 0,336 | 0,332 | 0,342 | +0,010 (+3,1 %) | +0,006 (+1,9 %) | 0,000 | 0,002 |
| Fr máx. da mistura no riser | 1,408 | 1,448 | 1,409 | 1,430 | +0,031 (+2,2 %) | −0,008 | −0,009 | 0,029 |
| iterações de Newton (800 s) | 43 708 | 42 111 | 51 468 | 50 931 | −4 % | +19 % | — | — |
| passos rejeitados | 5 | 26 | 3 | 11 | | | | |

Os tempos de estágio e o período são medidos no passo aceito: resolução de 0,0625 s. Diferenças abaixo de
~0,13 s estão no limite de resolução. O inventário máximo de líquido no riser (riser cheio, 27,12 kg) é
igual nos quatro pontos.

**Leitura.**

1. **Os dois fatores alongam o ciclo, e os efeitos são aditivos.** Reduzir a dissipação temporal (BDF2)
   aumenta o período em 1,20 s; reduzir a espacial (MUSCL), em 0,73 s; a interação (−0,08 s) está na
   resolução. D − A = +1,92 s (+2,7 %).
2. **Direção coerente com amortecimento numérico.** Com menos dissipação: amplitude de pressão maior,
   penetração de líquido mais profunda no oleoduto, produção mais longa, α e pico de gás maiores. MUSCL
   encurta a formação em 10 % e alonga a produção (frente líquida mais nítida no oleoduto); BDF2 alonga
   produção e penetração e **encurta o blowdown em 6 %** (blowdown mais abrupto).
3. **Ordem de grandeza.** A distância de A ao experimento é 13,9 s (85,6 s) e ao modelo de Baliño, Burr e
   Nemoto (2010) é 8,7 s (80,4 s). D − A = 1,9 s, mas o refino (§6) mostra que o BDF2 em Δt 0,0625 s
   ultrapassa o período convergido: o erro de discretização da linha de base A é −1,5 s em relação a
   T∞ ≈ 73,2 s, **cerca de 11 % da distância ao experimento**. A maior parte da distância não é numérica;
   a EOS do gás responde por +5,5 s (§6.4).
4. **Positividade.** O BDF2 recua para Euler em 2,8 % (Roe) e 0,6 % (MUSCL) dos passos, sempre no gás
   das células 49–53 (§4.3). Os recuos tornam o ciclo BDF2 não exatamente periódico (retorno de Poincaré
   ~10⁻³), mas dentro do critério.

Figuras (`evidence/r21/fig/`): `doe_inlet_pressure.png` (p de entrada no último ciclo, alinhada ao selo),
`doe_effects.png`, `doe_convergence.png`, `refinement_period.png`, `bdf2_temporal_order.png`.

## 6. P2.2–P2.5 — Refino, convergência conjunta e blowdown

### 6.1 P2.2 — Refino temporal (N51) e espacial (Δt máx. 0,0625 s)

Mesma linha de base R20, binário r21e, médias dos ciclos estabelecidos no fim (critérios da R19; basis
indicada). Ordem observada só com três níveis de razão constante, diferenças monótonas e ordem em
[0,5; 2,5] (regra da R19).

| Esquema | Malha | Δt máx. (s) | Duração | Ciclos estab. | Período (s) | Δp (bar) | x máx. (m) | Blowdown (s) |
|---|---|---|---|---|---|---|---|---|
| A Euler + Roe | N51 | 0,125 | 650 s | 1 | 70,92 | 0,2570 | 3,237 | 8,35 |
| A | N51 | 0,0625 | 800 s | 8 | 71,69 | 0,2604 | 3,316 | 8,25 |
| A | N51 | 0,03125 | 650 s | 6 | 72,03 | 0,2619 | 3,354 | 8,28 |
| A | N101 | 0,0625 | 650 s | 6 | 72,08 | 0,2617 | 3,399 | 8,39 |
| B BDF2 + Roe | N51 | 0,125 | parou em 28,40 s (9623) | — | — | — | — | — |
| B | N51 | 0,0625 | 800 s | 8 | 72,97 | 0,2661 | 3,436 | 7,72 |
| B | N51 | 0,03125 | 650 s | 6 | 72,62 | 0,2645 | 3,411 | 8,05 |
| B | N51 | 0,015625 | parou em 24,38 s (6200) | — | — | — | — | — |
| B | N101 | 0,0625 | parou em 113,84 s (3133) | — | — | — | — | — |
| C Euler + MUSCL | N51 | 0,0625 | 800 s | 8 | 72,50 | 0,2646 | 3,490 | 8,50 |
| C | N101 | 0,0625 | 650 s | 6 | 72,53 | 0,2655 | 3,505 | 8,54 |
| D BDF2 + MUSCL | N51 | 0,0625 | 800 s | 8 | 73,61 | 0,2713 | 3,616 | 8,01 |
| D | N51 | 0,03125 | 650 s | 6 | 73,39 | 0,2703 | 3,599 | 8,32 |
| D | N101 | 0,0625 | parou em 115,23 s (6204) | — | — | — | — | — |

**Tempo.** Euler + Roe tem ordem observada 1,16 no período (Richardson 72,32 s, GCI 0,49 %), 1,20 na
amplitude (0,2631 bar) e 1,02 em x máx. (3,39 m). O BDF2 converge **por cima**: 72,97 → 72,62 s (Roe) e
73,61 → 73,38 s (MUSCL). Com dois níveis, a ordem do BDF2 não é identificável. Supondo ordem 1, o limite do
BDF2 + Roe seria 72,27 s; supondo ordem 2, 72,50 s. O limite do Euler (72,32 ± 0,35 s) é compatível com os
dois, e melhor com ordem 1, o que é coerente com as reinicializações por eventos e os recuos de
positividade, que são passos de Euler. **Consequência para o DOE:** em Δt 0,0625 s, o erro temporal do
período é −0,63 s no Euler e cerca de +0,4 a +0,7 s no BDF2. O efeito E_t = +1,20 s é a soma de dois erros de
sinais opostos; no período, o BDF2 não é mais preciso que o Euler nesse Δt (na amplitude e em x máx., o
mesmo padrão). O nível seguinte (Δt 0,015625 s) para na formação do selo também com Euler (§4.1, §8):
a refinação temporal abaixo de 0,03125 s está **bloqueada** pela maquinaria da frente, não pelo BDF2.

**Espaço.** Com primeira ordem, N51 → N101 muda o período em +0,39 s, a amplitude em +0,5 % e x máx. em
+2,5 %. Com MUSCL, a mesma mudança altera o período em +0,03 s e x máx. em +0,4 %. **O MUSCL elimina
quase todo o erro espacial já em N51**: o período MUSCL em N51 (72,50 s) coincide com a estimativa do limite
espacial da primeira ordem (72,08 + 0,39 = 72,47 s, ordem 1 suposta).

### 6.2 P2.3–P2.4 — Convergência conjunta e ciclos

Estimativa do período convergido: o MUSCL é espacialmente convergido em N51 (±0,02 s), e o erro temporal do
Euler em Δt 0,0625 s é −0,63 s, de modo que C + 0,63 ≈ 73,13 s. O limite de ordem 1 do BDF2 + MUSCL em N51
(73,61 → 73,38 s) é 73,15 s; com ordem 2, 73,30 s. **T∞ ≈ 73,2 ± 0,2 s** (amplitude ≈ 0,269 bar,
x máx. ≈ 3,58 m), dentro do envelope da R20 ([72,9; 74,1] s) e mais estreito que ele. É uma estimativa, não
uma convergência demonstrada: o esquema de segunda ordem não tem três níveis em nenhuma direção, porque
N101 com BDF2 e Δt 0,015625 s param (§6.3, §8). Ciclos estabelecidos ≥ 5: A, B, C e D em N51 com Δt 0,0625
(8 cada), A em N51 com Δt 0,03125 (6), B em N51 com Δt 0,03125 (6), A em N101 (6), C em N101 (6) e D em N51 com Δt 0,03125 (6). **EXPLORATORY**
(estimativa delimitada).

### 6.2.1 P2.5 — Blowdown

A duração do blowdown varia pouco com a discretização: 7,7–8,5 s em todos os esquemas, malhas e passos, sem
tendência monótona com o refino. A queda de pressão no fim do ciclo (`doe_inlet_pressure.png`) é suave nos
quatro esquemas, e o α máximo no riser fica em 0,33–0,34. O blowdown brando não é dissipação numérica dos
esquemas de primeira ordem: com BDF2 ele encurta 6 % e com MUSCL alonga 3 %. A distância ao experimento
(85,6 s, 0,51 bar) e ao modelo publicado (80,4 s, 0,22 bar, 2,92 m) é física, de modelo ou de dados, e não
numérica; ver §6.4 para a EOS.

### 6.3 Contorno de saída em refluxo (P3)

Em N101, as duas corridas com BDF2 param no segundo ciclo, depois que a frente do riser deixa o topo:

| Corrida | Parada | Estado |
|---|---|---|
| B (BDF2 + Roe), N101 | 113,84 s, status **3133** (contorno de saída) | célula de saída com α ≈ 0,85 e U3 = −0,57 (adimensional): a mistura desce pelo topo logo após o blowdown (queda do líquido) |
| D (BDF2 + MUSCL), N101 | 115,23 s, status **6204** | a decomposição da célula da frente do riser não tem solução na célula 93 de 101, um passo depois de a frente entrar nela |
| A (Euler + Roe), N101 | — | 650 s; nenhuma linha do contorno com U3 < 0 |

O contorno de saída impõe P_s e extrapola α e o momento do interior. Com momento negativo, o estado que
entraria pela face não está definido, e o contrato do contorno recusa (o mesmo `BC_DATA_REQUIRED` da
recessão provocada na R20). **A dissipação de primeira ordem amortece o refluxo no topo e a estrutura de gás
que o blowdown deixa no riser; com menos dissipação, dois limites conhecidos do modelo passam a ser
atingidos: o contorno de saída em refluxo e a frente do riser que encontra gás à frente.** A causa exata do
6204 (código interno do `tracked_split`) é **NOT_VERIFIED**. Proposta, não implementada: separador como
reservatório de gás a P_s; em refluxo, o estado de entrada é gás puro (α = 1) a P_s, com o número de
características de entrada dado pela análise espectral que o contorno já faz. Isso exige fixture de Riemann
na saída, conservação e Jacobiano. **BLOCKED** (P3, agora no caminho crítico de N101 com baixa dissipação).

### 6.4 EOS de Burr (sensibilidade EXPLORATORY)

Duas corridas novas com a linha de base R20, Euler + Roe, N51, Δt máx. 0,0625 s e 800 s, ambas a partir do
estacionário calculado pelo próprio código com a perturbação do deck (`initial_u_file=''`), para que o
estado inicial seja coerente com cada EOS. Única diferença: `gas_eos`. Nada foi ajustado.

| | Barotrópica, C_g = 343 m/s (linha de base) | Isotérmica, ρ_g = p/(R_g T) (Burr) | Burr − linha de base | BBN 2010, modelo | Experimento |
|---|---|---|---|---|---|
| ciclos estabelecidos | 8 | 7 | | | |
| período (s) | 71,69 | **77,19** | **+5,50 (+7,7 %)** | 80,4 | 85,6 |
| amplitude de p na entrada (bar) | 0,260 | 0,203 | −0,058 (−22 %) | 0,22 | 0,51 |
| penetração máx. x (m) | 3,32 | 2,68 | −0,63 (−19 %) | 2,92 | — |
| formação / produção (s) | 16,50 / 36,69 | 16,06 / 41,56 | −0,44 / +4,88 | | |
| penetração do gás / blowdown (s) | 10,25 / 8,25 | 10,75 / 8,81 | +0,50 / +0,56 | | |

1. **O ciclo limite independe do estado inicial:** a corrida barotrópica a partir do estacionário reproduz
   `DOE_A_N51`, que parte do arquivo U perturbado da R13, com diferença de 0,003 s no período, 10⁻⁵ bar na
   amplitude e 0,3 mm em x máx.
2. **A EOS é o maior efeito medido nesta rodada:** +5,5 s no período, cerca de 3 vezes a soma dos efeitos de
   BDF2 e MUSCL no mesmo Δt (+1,9 s) e cerca de 4 vezes o erro de discretização estimado da linha de base
   (−1,5 s em relação a T∞ ≈ 73,2 s). Com o gás de Burr, mais denso para a mesma pressão, o oleoduto armazena
   mais massa de gás por bar: a pressão sobe mais devagar, a produção dura 4,9 s a mais, e a frente líquida
   penetra menos no oleoduto.
3. **Período, amplitude e penetração aproximam-se juntos do modelo publicado** por Baliño, Burr e Nemoto
   (2010), que usa o gás isotérmico: 77,2 s × 80,4 s, 0,203 × 0,22 bar, 2,68 × 2,92 m. Somando a correção de
   discretização medida para a linha de base (cerca de +1,5 s), a estimativa seria ~78,7 s, a 1,7 s do modelo
   publicado. Isto não foi verificado com a EOS isotérmica (**NOT_VERIFIED**).
4. A amplitude experimental (0,51 bar) continua distante com as duas EOS, assim como no modelo publicado.

**Classificação:** EXPLORATORY. A linha de base, os decks e o padrão do código continuam com a EOS
barotrópica. Adotar a EOS de Burr na linha de base é uma decisão do usuário (§8, item 4), porque muda a
correspondência com a dissertação.

## 7. Regressões

| Verificação | Binário | Resultado |
|---|---|---|
| Suíte completa de `8d6f115` (build, `check_all`, 34 testes Fortran, 123 Python, decks, preflight, CLI, padrão, 15 opções/rodadas, linha de base, restart) | `prims_f_r20_final` = r20g | **PASS** |
| Linha de base R18 (N51, 130 s, 9 saídas bit a bit) | r21a, r21e, r21h | **PASS** |
| Caminho padrão (9 saídas) e 15 opções/corridas das rodadas 13–18, bit a bit | r21h | **PASS** (padrão: 9 saídas + `run_status`; ASM, CS, PW, DELTA, IJU2, MEMO, NEWTONG, SPLIT, BDF2, PICARD, COUPLED+SPLIT, BENDIKSEN R14, DYNAMIC_BURR R16, SUBCELL R17, LIMITED R18) |
| Opção BDF2 da R13 (20 s, bit a bit) | r21a | **PASS** |
| MUSCL 20 s: r21f e r21h × r21e (6 saídas bit a bit) | r21f, r21h | **PASS** |
| Euler 20 s: r21h × `DOE_A_N51` (r21e), monitor até 20 s | r21h | **PASS** até 19,95 s (o último passo da corrida de 20 s é encurtado para terminar em 20,0 s; o critério automático comparava essa linha e acusou diferença) |
| Testes unitários das fontes finais (35, inclusive `test_muscl`) | `12686e8` | **PASS 35/35** |
| Restart Euler (2 reinícios bit a bit, 2 recusas) | r21h | **PASS** |
| Restart BDF2 + Roe / BDF2 + MUSCL (Δt 0,0625 s) | r21g | **PASS** (4 reinícios, 4 recusas; Euler → BDF2 aceito) |
| Restart BDF2 + MUSCL (Δt 0,125 s): reinícios em 60,6 s e 100,8 s | r21g | **PASS** (11 saídas + checkpoint) |

## 8. Pendências (em ordem)

1. **Contorno de saída em refluxo** (separador como reservatório de gás a P_s; estado de entrada de gás puro,
   número de características pela análise espectral do contorno): é o que bloqueia BDF2 em N101 (3133).
2. **Frente do riser sem decomposição** (6204 em N101 com BDF2 + MUSCL, célula 93 de 101): instrumentar o
   código de `tracked_split` e decidir, por critério matemático como o de `NO_LIQUID`, o que fazer quando a
   decomposição (α_B | líquido) não existe.
3. **Ponte líquida quase degenerada na junção** (φ = 8,9·10⁻⁵, código 1623, BDF2 com Δt 0,125 s) e
   **selo intermitente com Δt pequeno** (6200 com Δt 0,015625 s em Euler + Roe, 24,47 s, e em BDF2 + Roe, 24,38 s: o selo se forma e a frente chega à junção 15 ms depois; BDF2 + MUSCL passa de 40 s).
4. **EOS do gás**: a linha de base usa o perfil barotrópico da dissertação, não o gás isotérmico de Burr
   (§2.2, §6.4). Mudar a linha de base é decisão do usuário; nada foi alterado.
5. Convergência conjunta do esquema de segunda ordem (precisa de N101 com BDF2/MUSCL, isto é, dos itens 1–2).
6. Sensibilidade ao limitador no ciclo estabelecido (minmod, MC) e MUSCL bem balanceado no contorno e na
   junção (reconstrução hidrostática).
7. Fluxo de gás com arredondamento ∝ U2 (P1.6) e auditoria pentadiagonal em precisão quádrupla.
8. P3 restante: fixtures de Riemann da recessão (dependem do item 1), Chexal no riser, comparação
   experimental com incerteza.

## 9. Reprodução

```bash
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; D=$W/validation/diagnostics/ss1_mesh_20261123
# compilação (release) e testes unitários (35, inclusive test_muscl com 84 128 verificações)
make -j4 FC=gfortran LIBS='-llapack -lblas'; PYTHONPATH=scripts python3 scripts/run_unit_tests.py
# regressões: linha de base R18 (130 s), restart Euler, restart BDF2 (Roe e MUSCL)
BIN=bin/prims_f $D/baselines/check_r18_baseline.sh OUT1
BIN=bin/prims_f $D/baselines/check_restart.sh OUT2
BIN=bin/prims_f $D/baselines/check_restart_bdf2.sh OUT3 dt_max_s=0.0625
BIN=bin/prims_f $D/baselines/check_restart_bdf2.sh OUT4 dt_max_s=0.0625 "spatial_reconstruction='MUSCL'" "muscl_limiter='VANLEER'"
# DOE N51 (BIN, RUNS, DECKS e BASE = fixtures/BEN_N51_dt0.125.nml no ambiente)
C="time_dim=800.0 dt_max_s=0.0625 global_balance=.true. restart_write='LAST' checkpoint_interval_s=20.0"
$D/baselines/run_r20_baseline.sh DOE_A_N51 86000 $C
$D/baselines/run_r20_baseline.sh DOE_B_N51 86000 $C "time_scheme='BDF2'" "bdf2_admissibility='HISTORY'"
$D/baselines/run_r20_baseline.sh DOE_C_N51 86000 $C "spatial_reconstruction='MUSCL'" "muscl_limiter='VANLEER'"
$D/baselines/run_r20_baseline.sh DOE_D_N51 86000 $C "time_scheme='BDF2'" "bdf2_admissibility='HISTORY'" \
    "spatial_reconstruction='MUSCL'" "muscl_limiter='VANLEER'"
# análise e figuras
python3 $D/r21_doe_analysis.py OUT RUNS N51 DOE_A_N51 DOE_B_N51 DOE_C_N51 DOE_D_N51
python3 $D/r21_temporal_order.py OUT.json RUNS G1 G2 G3; python3 $D/r21_cauchy.py RUNS G1 G2 G3
python3 $D/r21_figures.py FIG RUNS OUT/doe_N51.json OUT.json [refinement.json]
# Jacobiano: auditoria em instantes dados, estado exato e precisão quádrupla
PRIMS_JAC_AUDIT_OUT=jac PRIMS_JAC_AUDIT_TIMES='41.2,63.4' PRIMS_JAC_AUDIT_HREL=1e-5 bin/prims_f deck.nml
$D/r21_quad_build.sh $W/scr QUAD; python3 $D/r21_u_to_quad.py state.u state_quad.u
PRIMS_JAC_AUDIT_OUT=q.csv PRIMS_JAC_AUDIT_HREL=1e-12 PRIMS_JAC_AUDIT_U2CAP=1e-6 QUAD/prims_f_quad deck_quad.nml
python3 $D/r21_jacobian_exact_state.py JACDIR ev_double_FO_h1e-5.csv ev_quad_FO_h1e-12.csv
```
