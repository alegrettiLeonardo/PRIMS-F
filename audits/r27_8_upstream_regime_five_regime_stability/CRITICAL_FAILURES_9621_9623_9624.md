# R27.8 — P2: falhas críticas 9621, 9623 e 9624

Códigos: 962x = 8000 + 162x. `prepare_dissipation` recalcula a dissipação defasada no **estado já aceito**, e a face da
junção (T1) falha. 1621: configuração violada; 1623: nenhum passo amortecido admissível; 1624: sem convergência. A
corrida não pode recuar o passo.

Classificação pedida, por falha e por configuração:

- `ROOT_CAUSE_RESOLVED`: a causa foi identificada e removida, e a janela passa por isso;
- `FAILURE_AVOIDED`: a janela passa, mas por trajetória diferente, sem prova de que a causa foi removida;
- `WINDOW_COMPLETED`: a janela termina, sem afirmação causal.

## 1. T3C11 em ~102 s (9624 no controle)

| corrida | regra | resultado |
|---|---|---|
| C5_T3C11_SS3 / J2 / J3 | FIXED / ADJACENT_CELL (STATE ou FLOW_RATES) | 9624 em 102,16497 s, **bit a bit iguais** |
| J4_T3C11 | CHARACTERISTIC + FLOW_RATES | 9623 em 101,677 s |
| J5_T3C11 | BURR_TD + FLOW_RATES | 9623 em 102,244 s |
| V5_T3C11 (R27.7) | BURR_TD + STATE | passa, só pelo traço em deriva absorvente (desde 86,29 s), e decai |
| **K8_T3C11** | J3 + `junction_t1_acoustic_curve='INTEGRAL'` | **passa por 102 s e por 258,6 s**; para com **9623 em 572,15 s** (horizonte 600 s), sem nenhuma célula em deriva |

Causa: a mesma da R27.5 (`T3C11_102165_ROOT_CAUSE`, PROVEN). A curva da onda 1 do oleoduto na junção (`PIECEWISE`) é
uma única linearização que só detecta cruzamentos de comutador em número ímpar. `INTEGRAL` (RK4 + Illinois,
qualificada na R27.5) remove essa causa. A seleção de regime não muda o estado da junção nessa janela: J3 é bit a bit
igual ao controle, e as variantes com nova tentativa param ainda mais cedo. **9624 de T3C11 = ROOT_CAUSE_RESOLVED na
configuração K.** A causa e a correção são as da R27.5, aqui verificadas desde t = 0 com a regra nova. Na configuração
J3 sem INTEGRAL, a falha permanece.

## 2. 9621 de T3C11 em 258,57 s (pressão de 0,095 bar)

R27.6 (`r276/runs/D_T3C11_330`, INTEGRAL, restart em 102,2 s a partir de uma trajetória PIECEWISE): 9621 em
258,570 s, com p na base do riser = 0,0948 bar. K8_T3C11 (INTEGRAL desde t = 0) passa por 258,6 s. Em toda a
corrida (até 572,15 s), a mínima na base é 1,492 bar (493,76 s, no blowdown, com recuperação no mesmo ciclo), contra
P_sep = 2,01 bar. As trajetórias diferem desde 102,2 s: os estados de partida não são os mesmos. **9621 =
FAILURE_AVOIDED** (não reproduzido na trajetória K8). A causa da pressão de 0,095 bar está em
[COLUMN_SEPARATION_PRESSURE_AUDIT](COLUMN_SEPARATION_PRESSURE_AUDIT.md).

## 3. Falha nova da candidata: 9623 de T3C11 em 572,15 s

K8_T3C11 completa 4 ciclos de tipo SS1 (T = 78,44 s, amplitude 1,152 bar, L_s = 8,91 m, blowdown 0,74; o riser enche
até 27,1 kg e esvazia até ~7 kg, ~43 s de gás nulo na base por ciclo) e para na **reabertura da base do riser**
(configuração da junção 7 em 571,96 s, 4 em 572,09 s com α* = 0,724 | 0,126, e 9623 em 572,15 s). O estado aceito tem
p na base = 2,018 bar e nenhuma célula fora do estratificado.

### 3.1 Reprodutor e cadeia causal (medida, sem nova corrida longa)

Reinício a partir do `restart.dat` final (estado aceito em 572,15 s): a falha reaparece no primeiro
`prepare_dissipation` (RP_K8_T3C11_A, segundos de CPU). Build diagnóstico fora do repositório
(`evidence/r278/tools/r278_fdiag_build.sh` + `r278_fdiag_patch.py`, ganchos inertes sem variáveis de ambiente):

| passo | fato medido | fonte |
|---|---|---|
| face | junção (célula 53), fechamentos estratificado (oleoduto) e deriva (riser); riser com U3 = −1,87 (líquido descendo) | `pdfail.csv` |
| seleção | g(z) = Fg(U_L*) − Fg(U_R*(z)) < 0 em todo z ∈ [0; 0,95] (201 amostras); g(z_c = 0,673) < 0, g0 = −0,0149 → selo H7 (decisão coerente: não há raiz H4) | `pdfail.csv`, `h7scan.csv.trace` |
| falha | o Newton interno do H7 (`t1s_solve2`, cfgn = 7) estaciona com r1/sc = −1,34e-3 (tolerância 1e-11) → 1623 | marcas de sítio, `h7scan.csv` |
| existência | as curvas r1 = 0 e r2 = 0 se cruzam na célula vizinha do iterado (grade ±2 %); em ±1e-6 relativo, r1 tem um **salto** de 1,29e-2 em um passo de 3,3e-8 relativo em p_L1 (passos típicos 2,0e-5; razão 632); s_front e r2 saltam no mesmo ponto | `h7scan.csv`, grades 3–4 |
| origem | com `PIECEWISE` o mesmo estado avança até 600 s (COMPLETED); com INTEGRAL o salto escala com 1/M: 1,29e-2 (M = 2) → 3,12e-3 (M = 8); M = 32 completa 600 s; M = 2 e 8 falham | RP_K8_T3C11_P, _S1/_S2/_S8/_S32, _F8 |

Causa: a curva integral da onda 1 do oleoduto (`t1s_curve_int`, R27.5) **não é contínua em p1**, ao contrário do que
afirma o seu comentário. Dentro de um sub-passo RK4, uma travessia dupla de uma comutação de Reynolds (o "V" de
u_g por zero) só é triada no estado de meio passo de Euler. Quando p1 varia, essa triagem muda de forma discreta e
u1(p1) salta O(1/M). Na reabertura, o zero do resíduo H7 cai dentro de um desses saltos, e a face discreta não tem raiz.
`9623@572 s = ROOT_CAUSE_IDENTIFIED` (mecanismo localizado e medido; o mecanismo exato de triagem é a explicação
coerente com a escala 1/M, mas não foi isolado linha a linha).

### 3.2 Correção

- Opt-in desta rodada (commit `e207276`, só no parser): `junction_t1_acoustic_substeps = M > 1` com INTEGRAL (M = 2
  continua o valor da R27.5). Atenua o salto (O(1/M)), não o elimina. Não é tolerância relaxada nem troca de fechamento:
  mesmo campo, mesmo fechamento, mesma tolerância da face.
- Verificação dirigida K32 (= K + M = 32) em T3C11 600 s e T3C02 900 s na fila q15, com horizontes fixados antes;
  resultado em §3.3.
- A correção completa (triagem contínua das travessias duplas) não foi implementada nesta rodada.

### 3.3 Resultado K32

Não executado: a fila q15 foi cancelada antes de iniciar e substituída pela q17 (configuração final K_E, §3.4).
Pelo complemento técnico, M = 32 é mitigação e controle de refinamento, não correção definitiva.

### 3.4 Correção causal: localização explícita dos eventos constitutivos (FROZEN) e decisão de direção

**Hipótese confirmada.** O salto de r1(p_L1) vem do tratamento de eventos da curva INTEGRAL. No LEGACY, os quatro
estágios RK4 de um sub-passo usam cada um a peça de Reynolds do seu próprio ponto. Assim, o mapa p1 → u1 é
descontínuo quando o padrão de peças entre os estágios muda. A varredura de ±1e-6 em p_L1 no estado da parada
(build fdiag, `h7scan.csv.curve`, `r278_curve_cont.py`) mede a razão salto/variação típica entre pontos vizinhos:

| modo | M = 2 | 4 | 8 | 16 | 32 | 64 | 4096 |
|---|---|---|---|---|---|---|---|
| LEGACY | **1,3e4** | 1 | 1 | 1 | 1 | 1 | **10,4** |
| FROZEN | 1 | 1 | 1 | 1 | 1 | 1 | 1 |

O LEGACY M = 4096 também salta: refinar não elimina o defeito, e M grande só o move de lugar. Com FROZEN, a curva e
o resíduo H7 são contínuos em todos os M. Nenhuma das 2 807 avaliações FROZEN da varredura (7 valores de M × 401 pontos) falhou.

**Implementação** (opt-in `junction_t1_curve_events='FROZEN'`, só com INTEGRAL; o padrão `LEGACY` fica bit a bit):

1. Em cada sub-passo, as peças [cisalhamento do líquido, cisalhamento do gás, u_i] ficam congeladas nas do início
   (`strat_piece_freeze`, `ffan_piece_force`). Os quatro estágios e os indicadores usam a extensão suave desse ramo.
2. O primeiro zero de indicador é localizado por Illinois sobre esse mapa suave. Há também uma triagem de meio passo
   para travessias duplas, que cobre as travessias pares. A integração para logo depois do zero, e as referências de
   sinal vêm da ponta do colchete além do zero (decisão dirigida pelo evento).
3. Teste de direção (introduzido depois do FZ4, abaixo). No zero, compara-se a taxa de e_k ao longo dos dois campos
   unilaterais, com a mesma extensão do indicador para os dois, porque o campo du/dp é descontínuo numa comutação
   C0. Há três desfechos:
   - transversal: segue o lado novo;
   - tangencial (grazing): os dois campos voltam ao lado antigo, e segue o lado antigo;
   - deslizamento de Filippov: os dois campos apontam para a comutação, du/dp = f_a + λ(f_b − f_a) com
     λ = r_a/(r_a − r_b), até λ sair de [0, 1]. É o limite de qualquer suavização da comutação.
4. Faixa de arredondamento da componente sobre a qual a parte começa. Depois de um evento, o estado fica sobre a
   comutação, e o indicador dessa componente é ruído da recuperação (medido em ~5e-11 em unidades de Re). O sinal
   vem da decisão de direção. Um novo cruzamento dessa componente só conta fora de |e| ≤ τ = 1e-9 × 2300, cerca de
   4e4 vezes o ruído. O erro de localização é ≤ τ/|de/dp| ≈ 3e-12 em p. Isso não relaxa tolerância do solver: define
   quando o sinal de um indicador é significativo.
5. Falhas ficam expostas: −11 (mais de 16 eventos num sub-passo) e −12 (outra comutação durante o deslizamento).

**Reprodutores a partir do estado aceito de 572,15 s** (restart de K8_T3C11, mesmo horizonte de 600 s):

| ID | configuração | binário | resultado | eventos (transversais / tangenciais / deslizamentos) |
|---|---|---|---|---|
| K8_T3C11 (q9b) | LEGACY M = 2 | r278_a | 9623 em 572,15 s | — |
| RP_K8_T3C11_FZ1 (M 2) / FZ8 | FROZEN, itens 1–2 | r278_c | 600 s COMPLETED | — |
| RP_K8_T3C11_FZ4 | FROZEN, itens 1–2, M = 4 | r278_c | 9625 em 572,15 s (−11) | — |
| RP_K8_T3C11_FS2/FS4/FS8 | itens 1–3 | r278_d | 600 s COMPLETED (os três) | 0 deslizamentos |
| primeira versão de FE2 / FE4 | itens 1–3 | r278_e (sem o item 4) | 600 s | 65 206 / **59 463** / 0 e 59 226 / 55 / 0 |
| **RP_K8_T3C11_FE2** (K_E) / FE4 / FE8 | itens 1–5 (final) | r278_e `364ee6b2…` | **600 s COMPLETED (os três)** | 59 226 / 0 / 0; 58 909 / 0 / 0; 59 296 / 0 / 0 |

**Causa do −11 do FZ4 e das decisões "tangenciais"** (log de decisões do build fdiag, `PRIMS_FRZ_DECISIONS`,
`RP_K8_T3C11_DEC2.decisions.txt`):

1. Um evento transversal de Re_g = 2300, descendo, troca a peça turbulenta pela de interpolação. A parte seguinte
   começa sobre a comutação com e₂ = −2,3e-11.
2. No mesmo sub-passo, u_g passa por zero: Re_g, que usa |u|, tem um V, e e₂ volta a ser positivo no fim do sub-passo.
3. O colchete de Illinois de e₂ começa então em [−2,3e-11, +2,7e3], e a interpolação aponta para s ≈ 1e-14. Nesse
   ponto o ruído dá e₂ = +5e-12, e o colchete colapsa num zero falso.
4. Sem o item 3, a decisão dirigida pelo evento alterna entre as peças até −11 (FZ4).
5. Com o item 3 sem o item 4, o teste de direção classifica corretamente o falso zero como "os dois campos voltam ao
   lado antigo": as duas taxas são da ordem de −6e5 (a curva se afasta). Mas o falso zero reaparece no passo seguinte e
   se repete até −11, e o Newton rejeita o passo. Isso explica as 59 463 "tangenciais" com taxas grandes: não eram
   contatos tangenciais.
6. Com o item 4, nenhuma decisão tangencial nem deslizamento ocorre. O número de eventos cai para o de transversais
   reais, e a menor variação do indicador num sub-passo transversal é de 14–46 em Re, contra τ = 2,3e-6.

Os caminhos tangencial e de deslizamento de Filippov ficam implementados e expostos nos contadores, mas **não foram
exercitados** em nenhum reprodutor. A decisão em si não foi verificada num caso que os exija.

Classificação: **9623 de T3C11 em 572,15 s = ROOT_CAUSE_RESOLVED na configuração K_E** (K + FROZEN), condicionada à
regressão bit a bit do binário final e às corridas completas da q17. Em K (LEGACY) a falha permanece; ela não foi
ocultada. Nenhuma tolerância foi relaxada, nenhum fechamento foi trocado, e PIECEWISE não foi promovido.


Na configuração K (LEGACY, sem FROZEN): **9623 de T3C11 em 572,15 s = OPEN** (causa identificada; corrigida apenas
em K_E). O classificador congelado devolve `FAIL` para K8_T3C11 (4 ciclos, menos que 5). Nada foi ocultado:
nenhum piso, recorte, troca de fechamento ou tolerância relaxada.

Consequência: K resolve as paradas de 102 s (9624) e de 258,57 s (9621), mas não a reabertura em 572 s. K_E resolve
também a de 572 s no reprodutor. A qualificação de K_E depende das corridas completas da q17, desde t = 0.

### 3.5 Falha nova de K_E desde t = 0: KE_T3C11 6000 em 47,136 s (q17)

A corrida completa KE_T3C11 (`r278_e`, K + FROZEN, M = 2, desde t = 0) parou em 47,136 s com 6000
(NEWTON_GLOBALIZATION_FAILURE). A escada de rejeição é toda 3623 (= 2000 + 1623) no estágio FACE da face 53, a junção.
1623 significa que o t1s_solve2 do H4 (cfgn = 4) não encontrou passo amortecido. O dump da falha de montagem (seção
11 do patch fdiag, `PRIMS_AS_FAIL_OUT`, `fdiag_ke11b/asfail.txt`) e a varredura da curva no estado aceito
(`fdiag_ke11b/h4scan.csv.curve`, 401 pontos em p1, `logs/curvefail.py`) mostram a cadeia:

1. Para p1 abaixo de um limiar, a curva INTEGRAL FROZEN com M = 2 devolve o código 14, falha de primitivas ou de
   fechamento, em 200 dos 401 pontos. O H4 não tem raiz avaliável e o Newton esgota o passo.
2. Com LEGACY e com FROZEN de M ≥ 4, nenhum ponto falha. A falha é do sub-passo longo: um sub-passo de M = 2 cruza a
   comutação Re_g = 2300 e segue até u_g → 0. Re_g usa |u| e tem um V.
3. A peça congelada é a do início do sub-passo. Sua extensão suave não tem sentido muito abaixo da faixa de Reynolds
   que a define. A interpolação f = ((Re − 2000) f_t + (2300 − Re)·0,008)/300 fica negativa abaixo de Re ≈ 1,3e3, e a
   lei turbulenta explícita falha em Re pequeno. Um estágio RK4 do passo inteiro cai nessa região, e por isso o passo
   inteiro não é avaliável. O evento que o tornaria avaliável é a comutação de peça, que fica antes desse ponto.

**Correção** (só dentro de FROZEN; LEGACY intocado). Quando o passo inteiro não é avaliável, a fração do passo é
contraída diádicamente (s = 1/2, 1/4, …) sobre o **mesmo mapa** s → RK4(u_a, s·Δp) até a primeira fração avaliável.
A contração serve **somente para colchetar um evento**:

- **com** cruzamento de indicador em [0, s], o evento é localizado por Illinois sobre esse mapa, como em qualquer
  outro evento;
- **sem** cruzamento, o código de falha original é devolvido. A partição da integração nunca depende de onde termina a
  avaliabilidade.

Uma primeira versão (`r278_f`, não adotada) abria uma nova parte na fração avaliável, mesmo sem cruzamento. Ela
completou o reprodutor, mas mudou o resultado do FE2 em 261 011 passos que antes funcionavam por outro caminho do
chamador. A versão final (`r278_g`, sha256 `68a030c877a58bad…`) descarta esse caminho. Contador novo em
`run_status.txt` (só com FROZEN): `acoustic_curve_step_contractions_and_parts` = contrações que acharam fração
avaliável / dentre elas, as sem cruzamento devolvidas como falha. Na tabela abaixo: (primeiro − segundo) / segundo.

| reprodutor | binário | resultado | contrações (com evento / devolvidas) |
|---|---|---|---|
| RK_E_738 (restart do passo 738 de KE_T3C11, até 60 s) | r278_e | 6000 em 47,136 s (falha reproduzida) | — |
| RK_K_738 (mesmo estado, K LEGACY) | r278_e | 60 s COMPLETED | — |
| RK_E4_738 / RK_E8_738 (FROZEN M = 4/8) | r278_e | 60 s COMPLETED | — |
| **RKG_E_738** (K_E, M = 2) | **r278_g** | **60 s COMPLETED** | 96 / 0 |
| RP_K8_T3C11_FE2G (572,15 → 600 s; sem evento colchetado) | r278_g | 600 s, **dados bit a bit IDÊNTICOS** a FE2 (`r278_e`) | 0 / 16 781 |
| RKE_T3C02 (KE_T3C02 6000 em 398,96 s; restart do último estado aceito, até 460 s) | r278_e | 6000 em 398,96 s (falha reproduzida) | — |
| **RKG_T3C02** (mesmo restart) | **r278_g** | **460 s COMPLETED** | 4 050 / 0 |

No FE2G, `run_status.txt` difere do FE2 apenas nos contadores de memo de `alpha2gamma`, porque as tentativas de
contração avaliam o fechamento mais vezes. Todos os arquivos de dados (monitor, fields, conservation,
junction_transmission, boundary_conditions, momentum_ledger, checkpoint, front, riser_front, global_balance) são
idênticos. Classificação: **KE_T3C11 47,136 s e KE_T3C02 398,96 s = ROOT_CAUSE_RESOLVED nos reprodutores** (mesmo mecanismo: 3623 FACE na face 53), condicionada à corrida completa
com `r278_g`. Não há piso, recorte, troca de fechamento nem tolerância relaxada. M = 4 também evitaria a falha, mas
trocar M depois de observar a falha seria selecionar configuração pelo resultado, e não foi feito.

### 3.6 KG_T3C11 (K_E, `r278_g`) 6000 em 97,10 s; ADAPTIVE reprovado; REFINE

**Parada.** KG_T3C11 (K_E desde t = 0, q19) parou com 6000 em 97,10 s: 3623 FACE, face 53. O diagnóstico (fdiag
seção 12, `fdiag_kg11b`) mostrou:

- não há evento constitutivo: todas as peças são turbulentas, com Re ≈ 5e4;
- a junção resolve uma rarefação de cerca de 6 % do lado do tubo;
- com M = 2, um estágio RK4 sai do domínio do fechamento (código 13), e o erro da curva M = 2 é de cerca de 1e-3
  contra M = 4096;
- LEGACY completa até 98 s (RKG_K_1566); FROZEN M = 4 (RKG_E4_1566) e `r278_f` falham no mesmo ponto.

**Tentativa 1: ADAPTIVE** (`junction_t1_curve_step='ADAPTIVE'`, `r278_i`, a740dc4). RK4 com step-doubling dentro de
cada sub-passo; rtol = 1e-8 pelos critérios pré-registrados (STATUS 00:15). **Reprovado:**

| reprodutor | binário / modo | resultado |
|---|---|---|
| RKI_E_738 (estado de 47,136 s) | r278_i ADAPTIVE 1e-8 | 9624 em 47,70 s (3623 FACE); FIXED `r278_g` completa 60 s |
| RKI_T3C02 (estado de 398,96 s) | r278_i ADAPTIVE 1e-8 | 9623 em 399,77 s (3623 FACE); FIXED `r278_g` completa 460 s |
| RKI_A_1566 (95,40 s → 110 s) | r278_i ADAPTIVE 1e-8 | preso mais de 1,5 h num passo depois de 96,90 s; morto pelo timeout de 5400 s |
| **RKJ_E_738_R12** (teste discriminante) | r278_i ADAPTIVE **1e-12** | **60 s COMPLETED** (335 s de parede, 2,9 M passos de curva) |

Mecanismo:

- Os Newtons da junção (`t1s_solve2`, `h4_full_solve`) usam Jacobiano por diferenças com passo 1e-7·|q| e exigem
  resíduo escalado < 1e-11 (`junction_seal_face_tol`).
- O ADAPTIVE escolhe a sequência de passos em cada chamada. O mapa p₁ → u₁ passa a ter saltos de ordem rtol·|u|
  onde essa sequência muda.
- Com rtol = 1e-8, os saltos ficam acima da tolerância e o Newton perde o passo amortecido. Com rtol = 1e-12, ficam
  abaixo, e a falha de 47,70 s desaparece.

Os critérios pré-registrados (a) e (b) mediam saltos entre os 401 pontos da varredura e não na escala da diferença
finita. Essa lacuna do pré-registro fica registrada. rtol = 1e-12 não foi adotado: o custo é cerca de 4,5× o do FIXED
nesse reprodutor, e o valor não estava pré-registrado.

**Tentativa 2: REFINE** (`junction_t1_curve_step='REFINE'`, `r278_j`, sha256 `d42b00e168b78471…`). É FIXED (M = 2)
com uma única regra adicional, igual para todos os casos e independente de regime ou resultado:

- quando um sub-passo FROZEN não é avaliável e não há evento colchetado antes da fração avaliável (exatamente a
  condição em que FIXED devolve falha), M é dobrado, até 32×;
- o M dobrado vale para o resto do passo de tempo;
- a face da junção é resolvida de novo, desde o início, com o novo M.

Assim, toda face aceita usa um único mapa suave (passo fixo), sem o ruído do ADAPTIVE. Contador:
`acoustic_curve_refine_raises_steps_resolves_maxmult`.

| reprodutor | resultado com REFINE (`r278_j`) | elevações de M |
|---|---|---|
| RKR_E_738 | 60 s COMPLETED (75 s de parede) | 0 |
| RKR_T3C02 | 460 s COMPLETED (144 s de parede) | 0 |
| FE2J (FIXED padrão de `r278_j`) | bit a bit **IDÊNTICO** a FE2G (`r278_g`) | — |
| RKR_A_1566 (95,40 s → 110 s) | **não passa de 97,10 s**: passo 1594 em 814 s; depois, rejeições 3623 FACE com dt caindo até 4,7e-3; interrompido | — |

O REFINE não piora os estados que o FIXED resolve, mas **não resolve a parada de 97,10 s**. Lá, a curva refinada é
avaliável em todo o intervalo (varredura `fdiag_kg11_rtol1e-8`: 0 falhas em 401 pontos), e mesmo assim a face falha.
O dump da primeira falha (`fdiag_kg11b/asfail.txt`) mostra o último Newton interno 2×2 convergido (resíduo 2,5e-14).
O diagnóstico abaixo mostra por quê.

**Diagnóstico de 97,10 s com REFINE** (`prims_f_r278_fdiag` 9bd567f4, das fontes de `r278_j`; restart a 97,09 s
gerado por RKR_P_1566; `fdiag_kg11_refine2/h4scan.csv`). O mapa do resíduo H4 (p_L*, p_M) em grades 61 × 61 em volta
do iterado que falha (±2 %, ±30 %, ±1e-4 e ±1e-6) mostra:

- o domínio avaliável é exatamente **p_L* ≥ 2,1810046**, em todas as escalas. Abaixo disso, o estado final da curva
  acústica do lado do tubo dá **código 13 (PRIMITIVE_CLOSURE)**, com qualquer M (FIXED M = 2 e REFINE até M = 64 dão
  a mesma fronteira: 1 830 de 3 721 pontos nas grades de ±2 %, ±1e-4 e ±1e-6);
- na fronteira, o estado da curva é α ≈ 0,725, u_l ≈ 2,85, u_g ≈ 22,9 (adimensionais), Re ≈ 6e4. A rarefação
  acelera o gás até a recuperação de primitivas do fechamento estratificado deixar de ter solução;
- o resíduo escalado na fronteira ainda é r₁ ≈ −3,2, e o menor |r| em **toda** a região avaliável das quatro grades
  (inclusive ±30 %) é 0,042. **Não existe raiz H4 dentro do domínio do fechamento.** O Newton é empurrado para a
  fronteira e não encontra passo amortecido (1623).

**Classificação:** a parada de 97,10 s **não é numérica**. Nenhum M, passo adaptativo ou tolerância a resolve sem
mudar a física. A configuração H4 da junção deixa de ser admissível porque a onda 1 do lado do tubo alcança a
fronteira do domínio do fechamento estratificado. LEGACY completa esse trecho (RKG_K_1566). A explicação plausível
(não verificada) é que o erro O(1e-3) da curva LEGACY desloca a raiz para dentro do domínio, ou seja, LEGACY passa por
causa do erro, não por ter a física certa.

A correção fundamentada exige uma decisão de modelagem, a ser tomada pelo usuário. As alternativas são:

- configuração de junção crítica/sônica (rarefação transônica, estado da face no limite);
- transição constitutiva quando a onda alcança o limite do estratificado (seleção constitutiva adjacente);
- recusar H4 com 1621 (configuração não admissível) e deixar o seletor tentar as demais configurações. Isso só é
  correto se se provar que nenhuma configuração existente cobre o estado.

Nada disso foi implementado nesta rodada, porque seria escolher física depois de observar a falha.
**KG_T3C11: FAIL em 97,10 s; causa identificada (MODEL_DOMAIN_LIMIT); ROOT_CAUSE_NOT_RESOLVED.**

**Decisão de configuração.** O REFINE não mudou nenhum reprodutor (0 elevações) e não resolve 97,10 s. Fica como
opt-in experimental e **não é adotado**; o ADAPTIVE é reprovado. A configuração final continua **K_E** com
`prims_f_r278_g` (o FIXED padrão de `r278_i` e de `r278_j` é bit a bit igual: FE2I = FE2J = FE2G). KG_T3C02 (K_E,
900 s COMPLETED) segue válido. A fila pré-registrada continua como q19b (mesma lista, horizontes e ordem, a partir de
KG_T3C17_N51), sem combinar configurações. (Revisto em §3.7: a configuração final passa a K_F.)

### 3.7 KG_T4C18_N51 (OSC independente, K_E): estagnação na partida, t = 0,073996 s

**Sintoma.** O guard encerrou a corrida por COST_STAGNATION depois de 7980 s de parede, sem FAIL do solver: o tempo
simulado avançou 4,7e-6 s em 3600 s. A face 53 dava 3623/3624/3625 FACE com proposta NaN, e o Δt caiu de 7,7e-3 até
1,9e-7. O passo 1 já custava cerca de 337 s de CPU. A configuração R26 (M26_T4C18) completava 1200 s.

**Matriz de variantes, pré-declarada** (desde t = 0, 1 s, teto de 1500 s; `logs/do_t18.sh`, `do_t18b.sh`):

| variante | traço | curva / eventos | resultado |
|---|---|---|---|
| S1 | ADJACENT_CELL | LINEAR | passa de 0,074 s; 0,816 s no teto |
| S2 | BURR_TD | INTEGRAL / FROZEN | 1 s COMPLETED |
| S3 (R27.7) | BURR_TD | LINEAR | 1 s COMPLETED |
| S4 | OFF | INTEGRAL / FROZEN | para em 0,0724 s |
| S5 | ADJACENT_CELL | INTEGRAL / **LEGACY** | 1 s COMPLETED |
| S6 | ADJACENT_CELL | INTEGRAL / FROZEN + REFINE | nenhum passo em 1500 s (inconclusivo) |

A parada exige o traço estratificado na face 53 e o tratamento FROZEN dos eventos. O BURR_TD escolhe o ramo de deriva
(código 2) desde o passo 1.

**Diagnóstico** (fdiag a partir do restart K_E em 0,0724 s; `fdiag_t18`, `fdiag_t18b`):

- A raiz existe: o resíduo mínimo do sistema da face é 1,5e-5 junto ao ponto de falha, e 10 431 de 14 884 pontos da
  grade são avaliáveis. Ao contrário de §3.6, não é limite de domínio.
- A curva LEGACY avalia os 401 pontos com todos os M. A FROZEN falha com código 14 (= 10 + PRIMITIVE_ROOT_SEARCH_FAILURE)
  em 200/401 pontos com M = 2, 178/401 com M = 4 e 8, e 401/401 com M ≥ 16. A falha está sempre no 1º sub-passo, com as
  peças congeladas todas turbulentas (`pz = [2,2,2]`). O estado inicial é Re_g = 2460, gás quase parado (u_g ≈ 0,5 m/s),
  Re_l ≈ 7,5e4.
- Varredura de frações 2^-k do sub-passo (`r278_fdiag_patch.py` §14):
  - s = 1: a FROZEN falha no **estágio 2** do RK4;
  - s = 1/2: falha no estágio 4;
  - s ≤ 1/4: FROZEN e LEGACY são bit a bit iguais;
  - a LEGACY completa o sub-passo com Re_g = 2352 no fim. Nenhuma comutação é cruzada.
- Mecanismo (inferência forte): a extensão congelada da lei de parede turbulenta (`ffan` forçada) não é definida muito
  abaixo da sua faixa de Reynolds. A busca de raiz da recuperação primitiva (balanço de cisalhamentos do estratificado)
  visita esses Re_g pequenos em **iterandos de teste**, embora a solução procurada esteja dentro do ramo turbulento.
  Logo, a falha é da busca, não da física nem da curva.

**Correção causal** (opt-in, padrão OFF; `prims_f_r278_k`, `e9a54648…`): `junction_t1_frozen_recovery='NATURAL'`
(`t1_frz_retry`, chamado por `t1_flux` e `t1_eig`).

1. Se a recuperação com as peças congeladas falha com código 14, ela é repetida com as peças naturais.
2. O resultado é aceito **somente** se as peças naturais do estado recuperado (`frz_pieces` dos indicadores de Reynolds
   do próprio estado) forem as congeladas. Nesse caso o estado resolve as mesmas equações do ramo congelado.
3. Caso contrário, a falha original é mantida.

A correção não muda tolerância, fechamento nem piso, e não cria massa. Com a opção OFF, ou quando a recuperação
congelada converge, o resultado é bit a bit o de antes. Contadores em `run_status`:
`frozen_recovery_retries_accepts_refusals`.

**Testes pré-registrados** (`logs/do_t18k.sh`):

| teste | resultado |
|---|---|
| FE2K (OFF) contra FE2G | bit a bit IDENTICAL |
| T18_S7 (T4C18 desde t = 0, NATURAL, 1 s) | COMPLETED em 24 s de parede; 2991 repetições, 2991 aceitas, 0 recusas |
| RKK_17N101 (KG_T3C17_N101 desde 236,77 s), OFF e NATURAL | os dois param em 236,774 s, com 0 repetições: **outro mecanismo** |
| RKK_A_1566 (KG_T3C11, NATURAL) | para em 97,10 s; 14 repetições, **14 recusas** (as peças naturais diferem): confirma §3.6 |
| make test | 49/49 PASS |
| regressão LEGACY de 8 pares | portão da q20 |

**Decisão.** A configuração candidata final passa a **K_F = K_E + `junction_t1_frozen_recovery='NATURAL'`**
(`prims_f_r278_k`). Pela frente F, os cinco representativos e todos os casos da q19 são refeitos com K_F (q20, depois substituída pela q21 com K_R, §3.8). As
corridas KG_* (K_E) ficam como evidência de K_E, sem combinação. (Revisto em §3.8: a configuração final passa a K_R.)

### 3.8 KG_T3C17_N101 (K_E) 6000 em 236,77 s; adoção do REFINE

**Sintoma.** 3623 FACE na face 103 (a junção em N101), com proposta NaN. O reprodutor desde o último estado aceito
(restart.dat) com `r278_k` para no mesmo instante, com a opção NATURAL desligada e também ligada (0 repetições).
Portanto não é o mecanismo de §3.7.

**Diagnóstico** (fdiag, `fdiag_t17n101`):

- rarefação de cerca de 2,5 % do lado do tubo (p₀ 2,861 → q_fail 2,791);
- só a curva FROZEN com **M = 2** falha, com código 13: um estágio do RK4 sai do domínio do fechamento estratificado, em
  200 de 401 pontos da varredura;
- FROZEN com M ≥ 4, FROZEN+ADAPTIVE e LEGACY avaliam os 401 pontos;
- menor |r| na região avaliável com M = 2: 0,0019.

Ao contrário de §3.6, aqui a **curva** fica dentro do domínio e o que sai é um estágio de M = 2. É a condição para a qual
o REFINE foi definido (§3.6, opt-in já implementado em `r278_j`/`r278_k`).

**Testes pré-registrados** (`logs/do_t17r.sh`), com NATURAL + REFINE:

| reprodutor | resultado | REFINE: elevações / passos / re-resoluções / M máx. | NATURAL: repetições / aceitas / recusas |
|---|---|---|---|
| RKK_17N101_NR (236,77 → 260 s) | COMPLETED | 555 / 115 / 176 / 32× | 362 / 0 / 362 |
| T18_S8_NR (T4C18, 0 → 1 s) | COMPLETED | 0 / 0 / 0 / 1 | 2991 / 2991 / 0 |
| RKK_E_738_NR (KE_T3C11, até 60 s) | COMPLETED | 0 / 0 / 0 / 1 | 96 / 0 / 96 |

O custo em RKK_17N101_NR é alto: 1604 s de parede para 23 s simulados. Fica registrado para o relatório operacional.

**Decisão** (regra fixada antes dos resultados, STATUS 14:55): **K_R = K_F + `junction_t1_curve_step='REFINE'`**, no
mesmo binário `prims_f_r278_k`. Com 0 elevações, o REFINE é bit a bit FIXED. A q21 refaz todos os casos com K_R
(prefixo KR_), e o portão é a regressão de 8 pares do mesmo binário.

### 3.9 KR_T3C17_N51 (K_R, `r278_k`, OSC representativo): estagnação em 284,42 s, MODEL_DOMAIN_LIMIT

**Parada.** KR_T3C17_N51 (q22, 600 s) avançou só 4,6e-6 s de simulação entre 6 600 s e 10 200 s de parede, e o guard
pré-declarado COST_STAGNATION a encerrou. Não foi TIMEOUT nem falha do solver: o último estado aceito e o checkpoint
foram preservados. A última iteração rejeitada é NEWTON_GLOBALIZATION_FAILURE, proposta 3623 FACE na face 53, com λ =
7,6e-6. É a mesma assinatura de KR_T3C11 em 97,10286 s (STATUS 20:01).

**Diagnóstico** (`logs/do_t17n51fd.sh`, saída `fdiag_kr17n51/`):

- (a) Reprodutor K_R (`r278_k`) a partir de `restart.dat`: chegou a 284,414 s e ficou no mesmo trecho rígido (Δt de
  1,56e-2 a 9,4e-3, rejeições crescentes) até o limite de parede de 1 500 s. **A parada se reproduz.**
- (b) Binário diagnóstico `prims_f_r278_fdiag` (fontes de `r278_j`), sem a chave NATURAL (K_E + REFINE), do mesmo
  restart:
  - a primeira falha interna H7/1623 aparece por volta de 283,5 s, e o mapa do resíduo H4 foi gravado nesse ponto;
  - depois disso, a corrida também ficou presa até o limite de parede;
  - portanto o NATURAL **não** é a causa: com e sem ele, a junção para no mesmo trecho.
- Mapa do resíduo H4 (p_L*, p_M) nas quatro grades 61 × 61 (±2 %, ±30 %, ±1e-4, ±1e-6) em volta do iterado que falha
  (q_fail = (2,7870765; 2,7904112)):
  - o domínio avaliável é exatamente **p_L* ≥ 2,7870765** em todas as escalas (1 830 de 3 721 pontos com código 13,
    PRIMITIVE_CLOSURE, nas grades de ±2 %, ±1e-4 e ±1e-6);
  - o Newton está apoiado na fronteira, e o resíduo escalado no iterado é r ≈ (−0,0175; −1,0e-4);
  - o menor |r| em toda a região avaliável é 2,1e-3, na própria fronteira, ou seja, longe da tolerância de 1e-11. Ao
    longo da coluna da fronteira, r₁ e r₂ trocam de sinal uma vez cada, mas em valores de p_M diferentes, e por isso
    não há raiz comum;
  - extrapolação linear do resíduo pelas quatro colunas mais próximas da fronteira: a raiz H4 fica em Δp_L* =
    −3,5e-3 (grade de ±2 %) e −3,9e-3 (grade de ±1e-4), isto é, **cerca de 0,13 % abaixo da fronteira, fora do
    domínio do fechamento estratificado**.

Para comparar, o mesmo cálculo para KG_T3C11 em 97,10 s (`fdiag_kg11_refine2`) dá a raiz 2,2 % fora do domínio, com
|r| = 3,16 na fronteira.

**Classificação: MODEL_DOMAIN_LIMIT**, o mesmo mecanismo de §3.6. A rarefação da onda 1 do lado do tubo leva o estado
da curva acústica para fora do domínio de recuperação de primitivas do fechamento estratificado, antes de a junção H4
encontrar a raiz. A raiz está fora do domínio, só que mais perto da fronteira do que em T3C11. Nenhum M, passo,
tolerância ou recuperação de peças congeladas resolve isso sem mudar a física. A correção depende da **mesma decisão
de modelagem do usuário** de §3.6: junção crítica/sônica, transição constitutiva quando a onda alcança o limite do
estratificado, ou ampliação do domínio do fechamento.

**Independência de malha e passo (q22).** O mesmo caso para nos outros dois níveis, com a mesma assinatura:

- KR_T3C17_N101: 260,525 s, 3623 FACE na face 103;
- KR_T3C17_N51_DT2: 260,581 s, face 53.

Mapa H4 de N101 (`logs/do_t17n101fd.sh`, `fdiag_kr17n101/`, binário diagnóstico sem NATURAL, a partir de `restart.dat`;
primeira falha 1623 perto de 259,7 s):

- o domínio avaliável termina exatamente no iterado (p_L* ≥ 2,7837497) nas três grades finas (1 830 de 3 721 pontos
  com código 13);
- o menor |r| avaliável é 5,1e-3;
- a raiz extrapolada fica 0,36–0,37 % abaixo da fronteira.

O mecanismo não depende da malha nem do passo: é limite de domínio do modelo. Antes da parada, as três corridas
oscilam sem bloqueio, com T = 23,8–24,0 s (experimental: OSC, 21,8 s). Essa oscilação não é classificada, porque cabem
só 3 a 4 ciclos na janela, e por isso não é contada como acerto.

Consequência para P5: o caso **OSC representativo (T3C17) não completa o horizonte com K_R**. O resultado entra na
matriz como FAIL (284,42 s), e não como regime previsto.

### 3.10 KR_T4C07_N51_DT4 (K_R, Δt_max = 0,015625 s): 9623 PREPARE_DISSIPATION em 674,10 s

**Sintoma.** Depois de 43 183 passos aceitos (Δt efetivo 0,0156 s), o passo em 674,093 s tem 15 rejeições (3623/3624
FACE na face 53, proposta NaN), e o `prepare_dissipation` do último estado aceito (674,102 s) falha. N51 e N51_DT2 (os
níveis 0,0625 e 0,03125 s) completam 900 s.

**Reprodutor fiel de K_R** (`prims_f_r278_k`, deck original, restart.dat final; `logs/do_t07dt4k.sh`): falha no
primeiro `prepare_dissipation`, em segundos. Contadores: NATURAL com 1206 repetições, **0 aceitas e 1206 recusas**;
contrações diádicas 0; REFINE com 0 elevações. Na corrida inteira de 674 s foram 1 891 540 repetições NATURAL, todas
recusadas. Fonte: `evidence/r278/t18/T4C07_DT4_KR_reproducer_status.txt`.

**Mapa H4** (fdiag sem NATURAL, `fdiag_kr07dt4`, `r278_h4_grid_summary.py`):

| grade | pontos avaliáveis | menor max(\|r1\|,\|r2\|) | salto de r1 ao longo de p_L (máx/mediana) |
|---|---|---|---|
| ±2 % | 3721/3721 | **2,2e-11 no próprio q_fail** | 1,5 |
| ±30 % | 793/3721 (−7 e 13 longe de q_fail) | 6,5e-7 | 4,8 (a +4 %) |
| ±1e-4 | 3721/3721 | 6,5e-7 | 1,0 |
| ±1e-6 | 3721/3721 | 8,3e-8 | 1,0 |

r1 e r2 trocam de sinal dentro de todas as grades finas. Para comparação, o T3C17 (§3.9) tem 0 trocas de sinal e
min |r| = 1,7e-2 em ±1e-6. **Conclusão: não é MODEL_DOMAIN_LIMIT.** A raiz da face existe dentro do domínio, o resíduo
é contínuo, e o iterado da falha está sobre ela, a 2,2e-11 contra a tolerância de 1e-11.

A diferença entre o valor em q_fail na grade ±2 % (2,2e-11) e o centro das grades ±1e-4 e ±30 % (6,5e-7) mostra que o
resíduo avaliado depende do histórico das avaliações anteriores, pelas peças congeladas do FROZEN dirigidas por
eventos. É uma propriedade do desenho FROZEN, registrada aqui como observação.

**Mecanismo** (`T4C07_DT4_frzscan_head.txt`, varredura de frações 2^-k do sub-passo, como em §3.7):

- no estado inicial da curva, Re_g ≈ 2697, u_g ≈ 1,06 m/s, α ≈ 0,709, peças turbulentas `[2,2,2]`;
- com o sub-passo inteiro, a curva LEGACY termina com **Re_g ≈ 24 e u_g ≈ 0,009 m/s**: o gás para do lado do oleoduto
  da junção, no "V" de u_g por zero;
- a FROZEN falha com código 14 (busca da raiz primitiva) no estágio 4 do RK4;
- com s = 1/2, as duas terminam em Re_g ≈ 1,3e3, abaixo da comutação de 2000;
- com s ≤ 1/8, FROZEN e LEGACY são bit a bit iguais.

Como em §3.7, a lei de parede turbulenta congelada não é definida muito abaixo da sua faixa. Mas aqui a solução física
**está** do lado laminar, então a NATURAL recusa por regra (peças naturais ≠ congeladas). A recusa é correta: aceitar
seria resolver outra equação sem localizar o evento.

No reprodutor K_R, o bloco de contração (§3.5) não é acionado: 0 contrações, 0 partes, 0 elevações REFINE. O código 14
que derruba o `prepare` sai, portanto, de outro ponto de chamada.

**Ponto de chamada isolado (2026-12-06).** Para achá-lo, foi feito o build diagnóstico `prims_f_r278_sdiag`, a partir de
uma cópia dos fontes K_R, fora do repositório (`tools/r278_sdiag_build.sh` e `r278_sdiag_patch.py`). Ele escreve uma
linha em stderr em cada retorno com falha de `t1s_curve_int_frozen` e não muda o controle. Rodado no mesmo restart
(674,10 s), o build mostra que **as 1206 falhas saem do mesmo ponto**, o laço Illinois de localização do evento
(linha 3368 da fonte K_R: `t1s_rk4p(ua, smid·dp)` ou `t1s_regime` na fração de teste), com:

- m = 1, parte 1, sfr = 1;
- peças `[2,2,2]`, sem deslizamento;
- contagem e amostra em `evidence/r278/t18/T4C07_DT4_frzsite_counts.txt`.

**Mecanismo completo.** O sub-passo inteiro é avaliável e colchetou um cruzamento de indicador: o fim do passo está do
outro lado da comutação de Re. Numa fração intermediária smid, porém, o estágio 4 do RK4 desce o "V" de Re_g até
u_g → 0, muito abaixo da faixa das peças turbulentas congeladas, e a busca da raiz primitiva dá código 14. O bloco de
contração de §3.5 só cobre a falha **no passo inteiro**. A localização do evento devolvia a falha sem contrair, e a
falha subia até o `prepare`.

**Correção (opt-in, padrão bit a bit):** `junction_t1_event_locate='CONTRACT'` (commit `f09d8ba`, binário
`prims_f_r278_l`, sha256 `35b8bbbe…`).

- Quando uma fração de teste do Illinois não é avaliável, ela é contraída diadicamente em direção ao limite inferior
  slo, até a maior fração avaliável **no mesmo mapa** s → RK4(ua, s·dp).
- A localização continua ali **somente** se o cruzamento estiver colchetado antes dessa fração. Caso contrário, devolve
  a falha original.
- É a mesma regra do bloco de contração de §3.5, então o evento nunca depende de onde a avaliabilidade termina. Nenhuma
  tolerância, piso, peça ou raiz muda.
- Contadores: `acoustic_curve_locate_contractions_failures`.

Verificação no reprodutor de 674,10 s ([T4C07_DT4_contract_reproducers.txt](../../validation/diagnostics/ss1_mesh_20261123/evidence/r278/t18/T4C07_DT4_contract_reproducers.txt)):

| reprodutor | binário / opção | término | contadores |
|---|---|---|---|
| R07DT4_K | `r278_k` (K_R) | 9623 PREPARE_DISSIPATION em 674,1023 s | NATURAL 1206/0/1206 |
| R07DT4_L0 | `r278_l`, padrão PLAIN | 9623 no mesmo instante; **19 arquivos de saída idênticos** a R07DT4_K e `steps.csv` col. 1–12 idêntico (só o nome do deck difere em `closure_contract.txt`) | igual |
| R07DT4_LC | `r278_l`, CONTRACT | **COMPLETED até 674,2 s** | 14 contrações de localização, 0 falhas; NATURAL 18/0/18 |

**Classificação:** `9623@674 s (T4C07 DT4) = NUMERICAL, ROOT_CAUSE_PROVEN`. A correção causal foi verificada no
reprodutor e na corrida completa.

**Verificação na corrida completa (q23b, pré-registrada na q23).** Portão LEGACY de `r278_l`: 8/8 IDENTICAL contra a
base da rodada (REGRESSION_REPORT §9.1). Depois, K_S = K_R + CONTRACT a 900 s:

| corrida | término | classe | contrações de localização / sem cruzamento colchetado |
|---|---|---|---|
| KS_T4C07_N51_DT4 | **COMPLETED 900 s** (K_R: 9623 em 674,10 s) | SS1 | 10 982 / 941 666 |
| KS_T4C07_N51 | COMPLETED 900 s | SS1 | 2 507 / 195 167 |
| KS_T4C07_N51_DT2 | COMPLETED 900 s | SS1 | 5 604 / 371 981 |

- A comparação por prefixo pré-registrada dá **DIFFERS** nos três níveis. As saídas são idênticas às de K_R até a
  primeira contração de localização bem-sucedida, em t ≈ 37,8 s (primeiro ciclo), e se separam a partir dela.
- Portanto, CONTRACT não é uma correção que só age no ponto da falha: ela muda o tratamento de todo evento cuja fração
  de teste não é avaliável. Os ciclos limite K_S e K_R de T4C07 coincidem a 0,3 % (SS2_T4C07_CONVERGENCE §2.3), mas a
  equivalência só fica demonstrada para T4C07. Os outros sete casos não foram rodados com K_S.
- `9623@674 s (T4C07 DT4)` com K_S: **RESOLVED** nesta corrida. Com K_R (configuração final): continua FAIL.

K_S é uma configuração **separada**. A configuração final da rodada continua K_R: repetir os cinco representativos e os
três independentes com K_S não cabe nesta rodada. CONTRACT não é promovido a padrão.

Consequência para P4: pela regra pré-registrada (SS1_SS2_BOUNDARY_UNCERTAINTY §3, acréscimo 2), o nível DT4 vira
`FAIL` e não entra na faixa.

## 4. 9623 de T3C05 (41,084 s) e 9624 de T3C05 BDF2 (44,703 s)

Na R27.7: 9623 contornado pela variante BURR_TD (PARTIAL), 9624 BDF2 resolvido na janela pelo traço em deriva.
As duas passagens dependiam do traço em deriva da R27.7, que a R27.8 provou ser um artefato absorvente. As janelas
críticas com a candidata K estão em [MUSCL_BE_BDF2_RESTART_QUALIFICATION](MUSCL_BE_BDF2_RESTART_QUALIFICATION.md) §2
(status registrado lá; sem extrapolação a partir de T3C11).

### 4.1 Com K_R (q22): T3C05 para em 38,0–38,2 s em BE e em BDF2

| janela K_R | término |
|---|---|
| KRW_T3C05_IM (BE) | 9623 PREPARE_DISSIPATION em 38,2012 s |
| KRW_T3C05_H2M (BDF2) | 6000 NEWTON_GLOBALIZATION_FAILURE em 38,0045 s |

Os dois param ~3,3 s depois do restart de 34,83 s. Com BURR_TD, as duas janelas completavam 64,70 s.

**Sítio da falha (BE).** O reprodutor `R05IM_SD` usa o build diagnóstico de §3.10 (`prims_f_r278_sdiag`), parte do
restart de KRW_T3C05_IM em 38,2012 s e falha no passo 630, em 38,2325 s (contagem em
[T3C05_IM_frzsite_counts.txt](../../validation/diagnostics/ss1_mesh_20261123/evidence/r278/t18/T3C05_IM_frzsite_counts.txt)).

- **14 951 entradas** no bloco de contração do passo inteiro (§3.5), todas com **código 13** (estado fora do domínio
  do fechamento no sub-passo inteiro). Os sub-passos m vão de 53 a 64 com M = 32 depois do REFINE.
- Todas saem pelo retorno "sem cruzamento antes da fração avaliável" (linha 3337 da fonte K_R). A fração avaliável
  contraída fica entre 6,1e-5 e 0,5, mas nenhum indicador cruza antes dela.
- O REFINE sobe 6 vezes até M = 32 e não resolve.
- Nenhuma falha vem da localização do evento (Illinois). Por isso, com CONTRACT (`R05IM_LC`, `r278_l`), o resultado é
  o mesmo: 9623 em 38,2325 s, com 0 contrações de localização e 0 falhas.

**Classificação:** `9623@38,2 s (T3C05, K_R) = MODEL_DOMAIN_LIMIT (provável), causa = estado do sub-passo fora do
domínio do fechamento estratificado, sem evento de comutação a localizar`.

- É a assinatura de §3.6/§3.9 (código 13 no passo inteiro, sem cruzamento).
- Não foi feita a extrapolação da raiz H4 (grade de §3.9) para este estado. Por isso fica "provável", e não provado.
- Diferente de §3.10, aqui não há correção numérica admissível. A contração já encontra a fronteira de
  avaliabilidade e não existe evento de comutação a localizar.
- O BDF2 para no mesmo intervalo: a parada não depende do esquema de tempo.

## 5. Proibições respeitadas

Nenhum piso de pressão, recorte, deslocamento de j*, tolerância relaxada ou troca constitutiva para aceitar passo na
candidata K (J3 não tem nova tentativa de regime). As falhas de J4/J5 foram registradas, não ocultadas.
