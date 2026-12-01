# R27.3 — Aplicabilidade da literatura ao PRIMS-F

Regra da rodada: nenhuma solução de modelo de dois fluidos é transferida ao modelo drift-flux sem demonstração de
compatibilidade; nenhuma dissipação artificial, regularização ou troca de método é adotada só porque foi usada em
outro modelo. Páginas dos PDFs anexados conferidas por extração de texto (página do PDF; para Gastaldo e Nascimento
também a página da revista). Os PDFs não são versionados (caminho e SHA-256 em `REFERENCES.md`).

| Referência | Página | Equação | Hipóteses | Aplicabilidade | Limitações | Correspondência Fortran |
|---|---|---|---|---|---|---|
| Cordier, Degond & Kumbaro (2013) | PDF p. 3, 5 | (2.10)–(2.15) | Dois fluidos, seis equações, pressão única, termo de pressão interfacial para hiperbolicidade | **Diagnóstico**, não método: quando a fração de uma fase → 0, a fase minoritária obedece dinâmica de gás sem pressão e dois autovetores colapsam | No drift-flux há uma só equação de quantidade de movimento; a velocidade da fase evanescente é algébrica. O colapso de autovetores não ocorre: o mapa da R27.3 dá espectro real e distinto em `e = 0` | `factored_jacobian` (`module_jacobian.f90`); `r273_hyp_map.f90` |
| idem | PDF p. 30 | (7.10) e texto seguinte | Supõe-se que a velocidade relativa → 0 quando o vapor desaparece | **Não compatível**: no fechamento com limite gasoso `Q = u_g − u_l` permanece finito em `e → 0` (`u_l → j − Q(j,0)`); o que vai a zero é o fluxo relativo `eQ` | Hipótese constitutiva diferente | `drift_q_si` |
| idem | PDF p. 11, 16–19 | condição (3.5); algoritmo da Seç. 4 | Esquema explícito; solvers polinomiais (sem autovetores); difusão numérica adaptativa `D` aumentada nas faces vizinhas à célula que perdeu positividade, passo refeito, depois redução de Δt | Só o princípio "refazer o passo quando a positividade falha" (já existente: rejeição + redução de Δt) | A difusão adaptativa **não foi adotada**: seria dissipação artificial sem necessidade demonstrada — o limite de célula doadora garante positividade sem parâmetro | `liqpos_jac`, `face_pair` (`module_simulate_pipe_riser.f90`) |
| Gastaldo, Herbin & Latché (2010) | p. 253 (PDF 3) | (1.7) | Drift-flux em velocidade média mássica; fechamento tipo Darcy `u_r ∝ ∇p` (termo de deriva dissipativo) | Modelo da mesma família, fechamento diferente (não Zuber–Findlay) | Resultados de entropia dependem do fechamento Darcy; não se aplicam a `C₀, U_d` | — |
| idem | p. 256 (PDF 6) | (2.7) | *Upwind* do fluxo de massa com velocidade de face, passo implícito | **Compatível e demonstrado**: positividade por fluxo de célula doadora implícito (matriz M). É o fundamento do `BOUND` | No PRIMS-F o fluxo é de Roe; o limite só substitui o fluxo quando ele excede a célula doadora | `liquid_flux_positivity='BOUND'` |
| idem | p. 259 (PDF 9); p. 279 (PDF 29) | Teorema 3.1; Lema B.1 | ρ_l constante, gás ideal, `y⁰ ∈ (0,1]` | Existência e limites físicos `ρ > 0, z > 0, p > 0, y ∈ (0,1]`, conservação de massa total e do gás; princípio do máximo discreto | Gás nunca desaparece (`z > 0` estrito); o líquido pode (`y = 1`). Correção de pressão segregada, não Newton acoplado | `BE_BDF2_POSITIVITY.md` (derivação própria para o fluxo limitado) |
| Nascimento & Rosa (2024) | p. 51 (PDF 5) | (2.8) | Zuber–Findlay `u_g = C₀ j + v_d`, válido para bolhas e golfadas | Mesmo modelo e mesmas variáveis conservadas do PRIMS-F | Validade declarada só para bolhas/golfadas — a região `α → 1` exige o limite gasoso (R27.2) | `module_closure_law.f90` |
| idem | p. 54 (PDF 8) | (3.1), (3.2a) | Forma conservativa `Q = (αρ_g, (1−α)ρ_l, mistura)` | Idêntica | — | vetor `U` |
| idem | p. 58 (PDF 12) | (3.9), (3.12a,b) | Diferenças compactas de 6ª ordem + difusividade artificial localizada (viscosidade e difusividade de massa) | **Não adotado**: difusividade artificial é exatamente o que a rodada proíbe sem necessidade | Esquema sem informação característica; não fornece condição de junção | — |
| idem | p. 61–63 (PDF 15–17) | (4.2) | Transições líquido ↔ bifásico de Evje & Fjelde com `C₀ = 1`, `v_d = 0,5√(1−α)`; estado inicial `α = 1e-5` | Casos de verificação úteis (transição monofásico-líquido ↔ bifásico). `v_d ∝ √(1−α)` anula-se em `α → 1`, coerente com o requisito de fluxo relativo → 0 | Estado "monofásico" é `α = 1e-5`, não zero exato; não executados nesta rodada (`NOT_RUN`) | — |
| idem | p. 66 (PDF 20) | Seç. 4.2.2 | Tubo de choque com transição a gás puro (Chiapolino et al.), mudança de fase, `Y_l = 0,01` | Desaparecimento do líquido por evaporação em modelo homogêneo; **não** é esvaziamento por escoamento com deslizamento | Sem deslizamento; sem gravidade | — |
| Balino, Burr & Nemoto (2010) | p. 643–644, 654, 656–657; Tab. 3–5 | critérios SS1/SS2/SS3; `s_t = 12,5463 m` | Bancada ar–água; `Ps` das tabelas é **absoluta** (bar a) | Referência experimental e de modelo; classificador congelado da R26 | Geometria e nível do separador não informados | `r26_classify.py` |
| Bendiksen (1984) | — | `C₀(Fr, θ)`, `U_d(θ)`; faixa −30° … 90° | Bolha longa em tubo inclinado, ambos os sentidos | Base do riser; usado em coordenada espelhada para gás entrando na região líquida do oleoduto | Qualificado só como fechamento de bolha, não de bolhas dispersas | `BENDIKSEN_MIRROR` |
| Shi et al. (2005) | — | perfil `C₀(α)` → 1, `K_u(α)` | Poços, diâmetros grandes | Limite gasoso (`SHI_PROFILE` adapta o perfil; `SHI2005` fiel) | Fora da faixa de diâmetro original (auditoria na R27.2) | `shi_q_eval`, `shi2005_q` |
| Evje & Flåtten (2007); Flåtten & Munkejord (2006); Romate (1998); Malekzadeh (2012) | — | — | — | **NOT_VERIFIED**: PDFs não localizados nesta sessão; citados apenas via Cordier (Romate, p. 18 do PDF) e Nascimento (Evje & Fjelde) | Nenhuma afirmação desta rodada depende deles | — |

## Decisões derivadas

1. Positividade por **limite de célula doadora com Jacobiano exato** (compatível com Gastaldo et al., demonstrado para
   o fluxo do PRIMS-F), não por difusão adaptativa (Cordier et al.) nem por difusividade artificial (Nascimento & Rosa).
2. Nenhuma relaxação da velocidade da fase evanescente: no drift-flux ela é dada pelo fechamento; o que se exige é a
   forma em que esse fechamento é diferenciável em `e = 0`.
3. Casos de Evje & Fjelde registrados como verificação futura independente (`NOT_RUN`).
