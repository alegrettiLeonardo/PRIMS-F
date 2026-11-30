# PRIMS-F — Rodada 17: frente líquida nítida no oleoduto (reconstrução subcelular conservativa e ALE localizado)

Data: 24/11/2026. Branch `implementation/ss1-mesh-muscl-countercurrent-20261123`, mesmo worktree.
Sem push, MR ou merge; `main` (`f3717dd`) e PR #5 intocados. Binário final `027df64cf055e5d9…` (`prims_f_r17_final`).

## 1. Resultado

Foi implementada, como opção experimental desligada por padrão (`junction_front='SUBCELL'`), uma frente líquida nítida
rastreada dentro do oleoduto. O sistema oleoduto–riser continua resolvido em um único domínio de volumes finitos, com
drift-flux, conservação de massa das duas fases e momento da mistura com inércia. Nada foi trocado por modelo NPW,
dois fluidos ou concentrado.

O que ficou demonstrado:

| Etapa da frente | Onde | Resultado |
|---|---|---|
| formação | SS1 N51 | no primeiro passo selado (51,557 s), com φ = 0 |
| propagação | SS1 N51 | 0,16 a 0,24 m/s para montante, α_S entre 0,5591 e 0,5598 |
| cruzamento para montante | SS1 N51 e fixtures | 57,43 s no SS1; remapeamento conservativo, posição contínua |
| cruzamento para jusante | fixture com gás ×5 | a frente cruza a face para montante (1,98 s) e volta (2,69 s) |
| recuo e desaparecimento | fixture com Ps = 1,90 bar | a frente recua de 0,98 m até a junção, some em 1,07 s, a junção passa a H4 e a corrida completa 8 s |

Verificações nas quatro corridas finais:

- balanço de massa da corrida: no máximo 6e-13 kg (líquido) e 1e-15 kg (gás);
- fluxo de gás pela face da junção enquanto a frente existe: exatamente zero em todas as amostras;
- Rankine–Hugoniot das massas das fases no par reconstruído: no máximo 3,5e-13 kg/m²s (líquido) e 0 (gás);
- posição da frente contra a integral da velocidade de Rankine–Hugoniot: diferença máxima de 6,6 mm em 2,06 m;
- posição contra o balanço de líquido de Baliño, Burr e Nemoto (2010): diferença máxima de 21 mm em 2,06 m;
- margem de Lax do lado estratificado positiva em todos os passos (mínimo 0,105 m/s no recuo rápido).

**O SS1 ainda não fecha um ciclo.** A corrida SS1 N51 passa das duas paradas anteriores (56,8 s da frente na face;
60,25 s do estágio 1 desta rodada) e para em 61,29 s, com a frente a 2,06 m da junção e ainda avançando a 0,22 m/s.
A causa agora é outra e está no riser: o gás da célula da base zera (2e-26 contra 1,5e-16 na vizinha) e o fluxo de Roe
entre células deixa de preservar positividade. A Seção 7 descreve o mecanismo. Período, amplitude e comprimento máximo
alagado não foram medidos; o valor publicado de 2,92 m não pode ser comparado com uma corrida interrompida.

## 2. Formulação

### 2.1 Célula que contém a frente

As equações resolvidas em cada célula fixa são as de Burr, sem alteração:

    d(U Δs)/dt + F(face direita) − F(face esquerda) = S Δs,     U = (ρ_l(1−α), ρ_g α, momento da mistura).

A célula que contém a frente guarda só a média U. Ela é reconstruída como um trecho estratificado de fração de vazio
α_S (fração de comprimento 1−φ) seguido de um trecho só de líquido (fração φ), os dois à pressão p da célula:

    φ = 1 − w/α_S,   U_S = ((1−α_S)ρ_l(p), α_S ρ_g(p), m_S),   U_L = (ρ_l(p), 0, ρ_l u_L),

com w a fração de vazio média da célula pela EOS. Por construção (1−φ)U_S + φU_L = U nas duas massas. A frente entre os
dois trechos move-se com velocidade ṡ, e os fluxos relativos F − ṡU são contínuos através dela:

    gás:      α_S ρ_g (u_g,S − ṡ) = 0                         ⇒  ṡ = u_g,S
    líquido:  (1−α_S) ρ_l (u_l,S − ṡ) = ρ_l (u_L − ṡ)          ⇒  u_L = ṡ α_S + (1−α_S) u_l,S

O momento médio da célula fecha a divisão: U3 = (1−φ) m_S + φ ρ_l u_L, isto é,

    m_S = U3 − φ α_S (ρ_l − ρ_g) u_g(U_S),

uma equação escalar em m_S com u_g dado pelo fechamento estratificado (secante; resíduo ~1e-16).

Nenhum fluxo absoluto de gás é imposto na frente. O que se anula é o fluxo relativo α_S ρ_g (u_g − ṡ).

### 2.2 Posição e velocidade

A posição sai da média conservada: com a frente na k-ésima célula a partir da junção, x = (k − 1 + φ) Δs. A velocidade
sai das condições de salto: ṡ = u_g(U_S). As duas não são impostas iguais; a diferença entre x(t) e x₀ − ∫ṡ dt é uma
verificação (Seção 5).

### 2.3 Faces fixas

| Face | Estado à esquerda | Estado à direita | Fluxo |
|---|---|---|---|
| a montante da célula de frente | célula vizinha | U_S | Roe estratificado de sempre |
| a jusante da célula de frente, vizinha líquida | U_L | célula líquida | Roe exato do sistema líquido 2×2 |
| entre células líquidas | célula líquida | célula líquida | Roe exato do sistema líquido 2×2 |
| junção, lado do oleoduto líquido | U_L ou célula líquida | célula do riser | configuração selada sem frente no leque (2.4) |

Nas faces da região líquida o fluxo de gás é zero porque os dois estados são de líquido puro: a linha e a coluna do gás
na matriz de Roe são nulas. Não há imposição.

### 2.4 Junção com lado do oleoduto líquido

Com a frente rastreada, a junção vê líquido à esquerda. A configuração é a ponte líquida H7 sem a frente no leque:
onda acústica do líquido à esquerda (linearizada ao longo de r₁, parametrizada pela pressão p_L*), e o mesmo lado do
riser de H7 (onda 3 até U_M, curva cinemática até α = 0). As incógnitas são (p_L*, p_M) e as condições são a
continuidade de F1 e F3. Exige-se λ₂, λ₃ > 0 em U_M, como em H7. O Jacobiano vem do teorema da função implícita, com o
mapa da esquerda analítico e o do riser pelos estênceis já existentes.

O passo em que o selo se forma continua sendo o H7 original, com a frente na face.

### 2.5 Células de líquido puro

As células do oleoduto a jusante da frente têm U2 = 0 exatamente e usam um fechamento monofásico (id 8):
F = (U3, 0, U3²/U1 + π_P p(U1)), dp/dU1 = c_l², atrito e gravidade pela mesma lei de parede. Um estado com U2 ≠ 0
é recusado nesse fechamento (status 18); nenhum gás é removido.

### 2.6 Eventos

- **Formação.** No primeiro passo aceito com a junção selada, a frente é criada na última célula com φ = 0.
- **Cruzamento para montante (φ ≥ 1).** A frente passou a face em (φ − 1) larguras de célula. A célula vira o estado
  líquido U_L da sua reconstrução e a diferença U − U_L vai para a vizinha a montante, que passa a conter a frente.
  É uma reetiquetagem: o conteúdo das duas células não muda (erro de arredondamento) e a posição é contínua.
- **Cruzamento para jusante (φ ≤ 0).** A célula vira U_S e a diferença vai para a vizinha líquida.
- **Desaparecimento.** Com φ ≤ 0 na última célula a frente chegou à junção. Nenhum estado é alterado e a junção volta
  à lógica original (H4 se o gás passa).

Dentro de um passo a reconstrução é usada também para φ > 1 e φ < 0, sem recorte. Para φ > 1 a massa de gás da célula
é negativa e a EOS tem duas raízes positivas, p e −a C_g² C_l² U2/p, que trocam de ordem em w ≈ −1e-4. O código segue
a raiz mais próxima da pressão do estado aceito. Um passo que cruzaria mais de uma face é rejeitado (status 6200).

### 2.7 Fração de vazio do trecho estratificado

α_S é a fração de vazio da vizinha a montante no último estado aceito, mais um deslocamento fixado quando a frente
entra na célula (diferença entre a fração de vazio própria da célula e a da vizinha naquele instante). É uma
extrapolação linear do perfil estratificado, defasada de um passo para manter a matriz bloco-tridiagonal.

### 2.8 Aproximações declaradas

- **Pressão única na célula de frente.** A condição de salto do momento pede um salto de pressão dinâmica
  ρ_l α(1−α)(u_l − ṡ)². Ele não é carregado. O resíduo medido é de 250 a 550 Pa, cerca de 0,2 % da pressão.
- α_S defasado de um passo e extrapolado com inclinação congelada.
- O tampão de líquido dentro da célula de frente não tem pressão própria; inércia, atrito e gravidade do tampão entram
  pela equação de momento da célula e das células líquidas, com resolução de uma célula.
- Derivadas da reconstrução por diferenças centrais (passo de U1 limitado a 1e-6 em pressão relativa).
- No máximo um cruzamento de face por passo.

## 3. Implementação

Arquivos: `scr/module_simulate_pipe_riser.f90`, `scr/module_config.f90`, `scr/main.f90`, `tests/test_front_subcell.f90`.

| Item | Descrição |
|---|---|
| `junction_front` | `'AT_FACE'` (padrão) ou `'SUBCELL'` |
| `front_init_cell`, `front_init_offset` | reinício com frente: k-ésima célula a partir da junção; 0 detecta células com U2 = 0 |
| requisitos de `SUBCELL` | `junction_seal='LIQUID_BRIDGE'`, Jacobiano de selo `IMPLICIT`, `closure_pipe=1`, `closure_selection='FIXED'`, `time_scheme='BE'`, `LINE_SEARCH`, sem `COUPLED`/`RUSANOV` |
| `front_eos`, `front_split`, `front_cell_eval`, `front_cell_jac` | EOS estendida, reconstrução, fonte mista e derivadas |
| `front_face_states` | estados e fechamentos vistos por cada face; usado no resíduo, na dissipação congelada e nos diagnósticos |
| `t1s_liquid_left`, `liq_wave1`, `liquid_absa` | junção com lado líquido, onda acústica do líquido, |A| de Roe do líquido |
| `front_update`, `front_refresh`, `front_initial` | eventos no estado aceito, α_S e diagnósticos |
| `front.csv` | passo, tempo, configuração, evento, célula, φ, posição, ṡ, α_S, deslocamento, resíduos, margem de Lax, remapeamento |
| `run_status.txt` | `front_formed`, `front_crossings_upstream/downstream`, `front_vanished`, `front_lax_violations`, `front_max_position_m` |
| status novos | 18 (gás em célula líquida); 1000+600+código em `CELL` e 2631 em `FACE` (reconstrução da célula de frente); 6200 (mais de uma face por passo); 6201/6202 (atualização da frente; frente na entrada do oleoduto) |

O teste de positividade da busca linear não se aplica ao gás da célula de frente (que passa por zero no passo de
cruzamento) nem ao das células líquidas (incremento nulo). Funciona com `u1_storage='DELTA'` e dissipação `LAGGED` ou
`PICARD`. DYNAMIC_BURR, Roe, DELTA, COUPLED e SPLIT não foram alterados e seguem como referências.

## 4. Teste unitário

`tests/test_front_subcell.f90`, 94 verificações: EOS contra `point_state` e através de U2 = 0; células fabricadas com
φ = 0; 0,3; 0,9; 0,999999; 1; 1,2 e −0,3 (φ, U_S, U_L e ṡ recuperados a 1e-9; médias conservadas a 1e-13; fluxos
relativos); remapeamento nos dois sentidos (conteúdo das duas células inalterado, posição contínua); fechamento
líquido (fluxo, Jacobiano, recusa de U2 ≠ 0); face líquido–líquido (consistência, gás exatamente zero, fluxo e
propriedade de Roe contra decomposição independente); derivadas da reconstrução.

O teste encontrou um defeito antes da campanha final: para φ − 1 acima de ~2e-4 o código seguia a raiz errada da EOS, e
o cruzamento só passava depois de reduções de Δt. Corrigido (2.6).

## 5. Qualificação

Deck base: `BEN_N51_dt0.125` (SS1, N51, riser Bendiksen, oleoduto estratificado), Δs = 1,1255 m. Fixtures partem do
estado aceito em 56,8 s da corrida com a frente na face (87 % da última célula alagada), com `front_init_cell=1`.

| Corrida | Alteração | Fim | Eventos | x máx. (m) | x − (x₀−∫ṡdt) máx. | x − balanço Baliño máx. | Lax mín. (m/s) | Salto de momento (Pa) |
|---|---|---|---|---|---|---|---|---|
| `S17H_BEN_SUB_N51` | — | 61,293 s, base do riser | formação 51,557 s; cruza ↑ 57,432 s | 2,057 | 6,6 mm | 20,7 mm | 1,573 | 514 |
| `FX17H_CROSS` | — | 4,578 s, base do riser | cruza ↑ 0,932 s | 2,116 | 5,2 mm | 12,7 mm | 1,442 | 552 |
| `FX17H_UPDOWN` | vazão de gás ×5 | 3,232 s, base do riser | cruza ↑ 1,984 s; cruza ↓ 2,694 s | 1,130 | 5,7 mm | 5,1 mm | 1,396 | 414 |
| `FX17H_RECEDE` | Ps = 1,90 bar, Δt ≤ 0,02 s | 8 s, completa | some 1,066 s; H4 em seguida | 0,992 | 0,3 mm | 15,6 mm | 0,105 | 437 |
| `FX17H_FIXED` | frente na face | não sai de t = 0 (propostas recusadas com 3621) | — | — | — | — | — | — |
| `FX17H_RECEDE_FIXED` | frente na face, Ps = 1,90 bar | não sai de t = 0 (propostas recusadas com 3621) | — | — | — | — | — | — |

Em todas as corridas com frente: fluxo de gás na junção igual a zero enquanto a frente existe; nenhuma violação de Lax;
balanço de massa ≤ 6,4e-13 kg (líquido) e ≤ 1,3e-15 kg (gás); gás remapeado por cruzamento entre 8e-7 e 1,2e-5
(adimensional, de 1,4e-3 de uma célula estratificada cheia).

No SS1, a pressão na base do riser difere da corrida com a frente na face em no máximo 1,6 kPa (0,5 %) entre a formação
do selo e 56,8 s. A corrida de 61,3 s leva 81 s de parede, com 521 passos aceitos e 27 rejeitados.

No fixture de recuo, depois que a frente some a junção passa a H4 e o gás entra no riser: em 8 s a fração de vazio na
base do riser é 0,276 e a vazão de gás pela junção é 2,0e-3 kg/s, sete vezes a injetada. Não há selo permanente.

![posição da frente](../validation/diagnostics/ss1_mesh_20261123/evidence/r17/fig/subcell_front_analysis.png)

Posição da frente nas quatro corridas: média da célula (azul), integral da velocidade de Rankine–Hugoniot (laranja) e
balanço de líquido de Baliño (verde). Linhas horizontais: faces das células.

O balanço de Baliño é usado só como referência: α_S ρ_l A dx/dt = ṁ_l,entrada − ṁ_l,junção, com os fluxos da própria
corrida. A diferença de 1 % é o líquido que o trecho estratificado armazena, que o balanço simplificado ignora.

## 6. Defeitos encontrados e corrigidos na rodada

1. **Estágio 1 (frente só na última célula).** A face interna ainda usava a média da célula e contaminava a vizinha:
   α_S caía de 0,56 para 0,20 e a velocidade da frente ia a −2,9 m/s. Corrigido quando a face passou a usar U_S.
2. **Raiz da EOS com massa de gás negativa.** Ver Seção 4.
3. **Frente contada duas vezes na junção.** Com a frente na última célula a junção usava H7 a partir de U_S, que põe
   outra frente no leque. A velocidade reconstruída (−0,15 m/s) não batia com o avanço real (0,21 m/s); a integral
   ficava 0,49 m aquém em 2,07 m. Com a junção vendo a parte líquida da célula a diferença caiu para 6,6 mm.
4. Corridas descartadas por erro meu de linha de comando (`FX17D_*`, `FX17E_*`): o arquivo de estado inicial não foi
   aplicado. Não são citadas como evidência.

## 7. Bloqueio atual: gás zerando na base do riser

Depois do selo não entra gás no riser e o gás existente sobe. Com upwind de primeira ordem a cauda decai
geometricamente para baixo, sem chegar a zero. No estado rejeitado em 61,29 s:

| Célula | Posição | U2 (adimensional) |
|---|---|---|
| 53 | última do oleoduto (líquida) | 0 |
| 54 | base do riser | 2,1e-26 → proposta 2,1e-34 |
| 55 | | 1,5e-16 |
| 56 | | 2,5e-15 |
| 57 | | 2,2e-14 |

O fluxo de gás de Roe na face 54|55 tem termos de acoplamento proporcionais ao gás médio das duas células, e a célula
55 tem dez ordens de grandeza a mais. A saída de gás da célula 54 deixa de ser proporcional ao seu próprio conteúdo e o
passo implícito pede massa negativa. A busca linear com positividade reduz λ até 1e-14 e o passo colapsa.

Evidência de que não é a frente nem a dissipação congelada:

- com `dissipation_mode='PICARD'` (resíduo totalmente implícito) o fixture para do mesmo modo, em 3,99 s contra
  4,31 s com `LAGGED`; com `FULLY_IMPLICIT` para antes, em 3,21 s, por falha de derivada numérica (2070), cuja célula
  não foi examinada (corridas `FX17F_*`, binário intermediário `r17e`);
- em oleoduto grosso (10 células) a parada ocorre na célula 13, que é a base do riser, com a frente ainda a 16 % da
  última célula; a corrida equivalente com a frente na face para no mesmo instante (44,31 s contra 44,28 s; corridas
  `C17_*`, binário do estágio 1);
- o tempo entre o selo e a parada é de 9 a 10 s em todos os casos.

É o item P1.4 pendente desde a rodada 15 (globalização com fase evanescente). O que se resolveu nesta rodada foi o
mesmo problema no oleoduto, onde a frente é um choque compressivo e pode ser rastreada.

## 8. Regressão

| Verificação | Resultado |
|---|---|
| build release e `check_all` | release rc=0; check_all rc=0 |
| hash release / `check_all` | `027df64cf055e5d9…` / `6a71feda5c36401b…` |
| testes Fortran (`make test`) | PASS: 33/33 tests, incluindo o novo `test_front_subcell` (94 verificações) |
| testes Python | Ran 123 tests in 0.340s: OK |
| testes de deck; de preflight | deck tests rc=0; preflight tests rc=0 Ran 16 tests in 0.665s  OK |
| regressões de CLI | CLI total=8 failed=0 |
| **comportamento padrão** contra a corrida de referência `R0_N51_dt0.125_T20` | 11 arquivos idênticos byte a byte (monitor.csv, conservation.csv, fields.csv, boundary_conditions.csv, junction_transmission.csv, momentum_ledger.csv, checkpoint.dat, rejected_proposals.csv, run_status.txt (except timings), steps 1-12, closure_contract (except input_file)) |
| opções das rodadas 10–13 contra as corridas da rodada 13 | iguais bit a bit: ASM, CS, PW, DELTA, IJU2, MEMO, NEWTONG, SPLIT, BDF2, PICARD, COUPLED+SPLIT, BENDIKSEN fixed, DYNAMIC_BURR fixture |
| riser Bendiksen com a frente na face, 30 s | BENDIKSEN fixed: r17 final == round-14 run R0q_BEN_T30_MEMO (bitwise) |
| `closure_selection='DYNAMIC_BURR'` contra a rodada 16 | DYNAMIC_BURR fixture: r17 final == round-16 run FX16_BEN_DYN3 (monitor, checkpoint, junction, regime bitwise) |

A recusa 1071, as tolerâncias, a EOS e os contornos não foram alterados.

## 9. Não feito e limites

- Nenhum ciclo de severe slugging; período, amplitude e x máximo não medidos.
- Cauda e frente de penetração de gás no riser não tratadas. A autorização desta rodada cobre a frente no oleoduto.
- Salto de pressão dinâmica na frente não carregado (2.8).
- Malhas N101/N201 e riser Chexal não rodados com `SUBCELL`. Com Chexal a recusa 1071 ocorre antes (64,5 s) por
  outra causa (rodada 15) e não foi revisitada.
- BDF2 não suportado com `SUBCELL` (o histórico teria de ser remapeado nos cruzamentos).
- Hugoniot/Liu completo, MP4 e P1.4 seguem pendentes.
- Contracorrente inclinada: frente de trabalho independente, sem alteração nesta rodada.

## 10. Próximo passo proposto

Tratar o riser com a mesma ideia, se autorizado: células de líquido puro acima da junção, cauda de gás rastreada
(líquido embaixo, mistura em cima, ṡ = u_g) e, na reabertura, frente de penetração do gás (mistura embaixo, líquido em
cima). Com isso a junção selada vira uma face líquido–líquido. Pontos a decidir antes:

1. a cauda é uma descontinuidade de contato no fechamento de Bendiksen (fluxo linear em α), não um choque; o
   rastreamento a torna nítida, o que é uma escolha de modelo;
2. a fração de vazio de referência da frente de penetração não tem vizinha a montante no riser e teria de vir do
   estado do riser na solução H4 da junção;
3. a célula do topo do riser precisa do fluxo de contorno com líquido puro.

A alternativa é um fluxo que preserve positividade para fase evanescente no riser, que altera o esquema de Roe de
referência e também precisa de autorização.
