# R27.8 — P2.5: Jacobiano global em precisão dupla e quádrupla (executado)

## 1. Procedimento

`evidence/r278/tools/r278_quad_audit.sh` e `qa8.sh`:

1. O binário `prims_f_r278_txtw` reinicia do `restart.dat` nativo da corrida-fonte por 0,0625 s e grava um restart
   **texto**, com 2 199 tokens, um valor por registro (`r273_text_restart.py tokens`).
2. `prims_f_r278_txtr` (real64) e `prims_f_r278_quad` (real128, `wp = real128`, mesmas fontes de `66b2a68`) partem
   desse mesmo estado e auditam, com `PRIMS_JAC_AUDIT_OUT`, a primeira iteração de Newton do passo seguinte. A
   comparação é entre o Jacobiano de blocos **montado** (o usado pelo Newton) e as diferenças centrais do **mesmo**
   resíduo, com dois passos e extrapolação de Richardson.
3. Regimes congelados no passo: as diferenças são derivadas clássicas **dentro do ramo** decidido no estado aceito.
   Não se aplicam diferenças através de um comutador. Em todas as linhas o código de montagem das avaliações ±h foi 0:
   nenhuma avaliação mudou de ramo ou falhou.
4. Classes (as da R27.3): **A**, diferença relativa < 1e-9; **B**, diferença ≤ 10× a estimativa de erro da própria
   referência (inconclusivo); **C**, diferença > 10× essa estimativa; **Z**, gás ausente (não é incógnita).
5. `restart_closure_change='REPLAY'`: o registro do fechamento difere só na representação decimal entre real64 e
   real128. Em BE, REPLAY descarta apenas a partida a quente, e o estado auditado é o lido.

## 2. Estados auditados

| ID | estado | caminho Fortran exercitado |
|---|---|---|
| QA_V5_T3C02_900R | V5_T3C02 a 900 s: oleoduto inteiro em deriva (Bendiksen), traço em deriva | recuperação drift-flux, DYNAMIC_BURR, junção com traço não estratificado, riser bifásico, BOUND/ACTIVE_SET, contornos |
| QA_J3_T3C02_900 (h_q = 1e-12) e _900H (h_q = 1e-9) | J3_T3C02 a 900 s: oleoduto estratificado com frente SUBCELL a 3 células da junção, líquido atrás da frente | recuperação estratificada, SUBCELL (célula da frente e células líquidas), seleção da face, junção com H4, riser bifásico com gás evanescente |
| QA_V5_T3C02_900H | como 900R com h_d = 1e-7 e h_q = 1e-9 | estudo de passo |

## 3. Resultados (linhas = coluna célula × componente; 306 por estado)

| tipo de célula | V5 900R dupla h=1e-5 | V5 900R quádrupla h=1e-12 | J3 dupla h=1e-5 | J3 quádrupla h=1e-12 | J3 quádrupla h=1e-9 |
|---|---|---|---|---|---|
| 1 oleoduto (deriva em V5, estratificado em J3) | 147 A (4,7e-10) | **147 A (3,3e-21)** | **141 A (4,0e-10)** | 47 A, 5 B, 89 C (2,5e-3) | 47 A, 82 B, 12 C (3,1e-6) |
| 2 riser bifásico | 147 A (4,7e-10) | **147 A (3,5e-21)** | 103 A, 44 B (1,38, U₂ evanescente) | **147 A (5,2e-18)** | 147 A |
| 3 célula da frente SUBCELL | — | — | 2 B, 1 C (2,7e-7) | **3 A (2,6e-11)** | 3 A |
| 5 junção | 4 A, 2 B (2,6e-9) | **6 A (9,5e-11)** | 2 B, 1 C (1,0, U₂ evanescente) | **3 A (2,7e-10)** | 3 A |
| 6 contornos | 6 A | 4 A, 2 C (4,2e-6, célula 1) | 5 A, 1 B | 4 A, 1 B, 1 C (2,3e-4, célula 1) | 4 A, 2 B (2,1e-6) |
| 7 oleoduto líquido atrás da frente | — | — | 3 A, 1 B, 2 Z | **4 A, 2 Z** | 4 A, 2 Z |

Estudo de passo (V5 900H): dupla h = 1e-7 → classes B por arredondamento (o passo maior, 1e-5, é o certo em dupla);
quádrupla h = 1e-9 → oleoduto e riser 147 A (3,8e-24), junção 6 A, contorno 1 C a 8,0e-8. Os desvios da célula 1 e do
oleoduto estratificado **diminuem quando o passo cresce** (célula 1: 4,2e-6 → 8,0e-8; oleoduto estratificado:
2,5e-3 → 3,1e-6). Esse comportamento é o de uma referência contaminada pela tolerância interna da recuperação
(iterativa, tolerância absoluta 1e-12 adimensional), cujo erro escala com tol/h. Um erro do Jacobiano montado não
dependeria de h. Em dupla, com h = 1e-5, esses mesmos blocos são classe A.

## 4. Leitura

- **Recuperação drift-flux + DYNAMIC_BURR** (estado V5 900 s): verificada em dupla e em quádrupla (1e-21).
- **Recuperação estratificada**: verificada em dupla (141/141 A). Em quádrupla, a referência por diferenças está
  limitada pela tolerância interna, não pelo Jacobiano, como na R27.3.
- **SUBCELL** (célula da frente e células líquidas atrás dela): verificado em quádrupla (≤ 2,6e-11). Em dupla, o passo
  não resolve as componentes evanescentes.
- **Junção**: nos dois estados auditados, classe A em quádrupla (≤ 2,7e-10). Na R27.3, a junção com o selo H7 tinha
  erro de ~1e-4 por construção (mapas elementares numéricos). Nenhum dos dois estados da R27.8 estava selado, então
  esse caminho não foi reexercitado aqui. O resultado da R27.3 continua válido para ele.
- **Riser com gás evanescente**: verificado em quádrupla. As classes B/C em dupla são resolução do passo.
- **Contornos**: classe A em dupla. Em quádrupla, a célula de entrada tem a mesma contaminação de tolerância.
- Não cobertos nesta rodada: H7R ativo (MIRROR_H7R), INTEGRAL/MIXTURE e MUSCL. Os estados disponíveis não os
  exercitam: os decks de controle usam reconstrução de primeira ordem. Espelho Python independente: não executado.
- O operador semidiscreto da análise de estabilidade (J_FULL/J_LAG) é verificado à parte, por resíduos de pares
  próprios ≤ 6e-18 e pela concordância LAG × FULL (ver [GLOBAL_STABILITY_DERIVATION](GLOBAL_STABILITY_DERIVATION.md)).

## 5. Complemento técnico, frente C: as linhas classe C

Hipótese H_C1, definida antes das corridas em `qc8.sh`: as linhas C da quádrupla no oleoduto estratificado e na célula
de entrada são erro da **referência** por diferenças, não do Jacobiano montado. A causa seria a inversão α → γ
(ângulo molhado) por bissecção, com xtol = max(4 eps, min(tol, 1e-12)) = 1e-12 também em real128. γ fica constante
por trechos na escala de 1e-12, e a diferença central com h pequeno vê degraus.

Teste discriminante: o mesmo estado (J3_T3C02 a 900 s, frente SUBCELL a 3 células da junção) com
`closure_geometry_cache='NEWTON'` (γ a 4 ulp da precisão do binário), em quatro passos. Só a referência muda; o
Jacobiano montado é o do mesmo estado.

| corrida | α→γ | h quádrupla | oleoduto (A/B/C) | contornos (A/B/C) | célula da frente | junção | riser |
|---|---|---|---|---|---|---|---|
| QC_J3_h6 | bissecção | 1e-6 | 96 / 42 / 3 | 5 / 1 / 0 | 3 A | 3 A | 147 A |
| QA_J3_T3C02_900H | bissecção | 1e-9 | 47 / 82 / 12 | 4 / 2 / 0 | 3 A | 3 A | 147 A |
| QA_J3_T3C02_900 | bissecção | 1e-12 | 47 / 5 / **89** | 4 / 1 / **1** | 3 A | 3 A | 147 A |
| QC_J3_h15 | bissecção | 1e-15 | 47 / 1 / **93** | 4 / 0 / **2** | 3 A | 3 A | 147 A |
| QC_J3N_h9 | Newton | 1e-9 | **141 / 0 / 0** (1,3e-16) | **6 / 0 / 0** | 3 A | 3 A | 147 A |
| QC_J3N_h12 | Newton | 1e-12 | **141 / 0 / 0** (1,3e-16) | **6 / 0 / 0** (7,5e-13) | 3 A (2,6e-11) | 3 A (2,7e-10) | 147 A (2,3e-18) |
| QC_J3N_h15 | Newton | 1e-15 | **141 / 0 / 0** | **6 / 0 / 0** | 3 A | 3 A | 147 A |

Com a bissecção, o número de linhas C cresce quando h diminui (3 → 12 → 89 → 93). É a assinatura de um erro de
referência que escala com δγ/h. Com Newton, o mesmo Jacobiano montado concorda com a referência em todas as linhas e
em todos os h, com diferença relativa ≤ 1,3e-16 no oleoduto. **H_C1 = PROVEN.** As linhas C da quádrupla eram erro de
recuperação da referência (resolução da inversão geométrica), não erro do Jacobiano.

Classes C em dupla precisão (célula da frente SUBCELL e junção, com U₂ evanescente ~1e-17): o passo relativo h·|U| não
resolve a componente de gás evanescente (arredondamento e truncamento da referência). Nos mesmos estados, a quádrupla
dá classe A nessas linhas (≤ 2,7e-10). Logo, é erro de referência por arredondamento.

Separação pedida no complemento técnico:

| fonte | onde | evidência |
|---|---|---|
| truncamento da referência | dupla, h grande (1e-3) no riser | B/C somem com h menor em dupla |
| arredondamento da referência | dupla, U₂ evanescente (frente, junção) | A em quádrupla |
| erro de recuperação (α → γ) | quádrupla, oleoduto estratificado e célula de entrada | C cresce com 1/h; some com Newton |
| derivada incorreta | nenhuma linha | todas as linhas são A em quádrupla com Newton, para três h |
| troca de ramo | nenhuma avaliação ±h mudou de ramo (código 0 em todas) | por construção (regimes congelados no passo) |

Cobertura: entrada (célula 1), saída (célula 102), SUBCELL, junção não selada, oleoduto estratificado e líquido, e
riser bifásico com gás evanescente: classe A em quádrupla. **Não cobertos**: o selo H7 e H7R ativos, e as próprias
transições constitutivas. Uma transição não é diferenciável, e o Newton usa o Jacobiano do ramo congelado no passo.
O H7 foi auditado na R27.3 (erro ~1e-4 por construção, mapas elementares numéricos), mas não nesta rodada. O estado
selado de K8_T3C11 em 572,15 s não serve, porque a conversão para restart texto usa o binário de controle, que para
nesse estado.

`GLOBAL_QUAD_JACOBIAN = PARTIAL` (atualizado): todas as linhas classe C dos estados auditados estão explicadas
(erro de referência) e o Jacobiano montado é classe A em quádrupla com γ resolvido. O selo H7/H7R ativo e
INTEGRAL/MIXTURE não foram reauditados.

Histórico (texto anterior): `GLOBAL_QUAD_JACOBIAN = PARTIAL`: executado e verificado nos caminhos de deriva, estratificado, SUBCELL, junção não
selada, riser e contornos. Não executado para H7R/selo, INTEGRAL/MIXTURE e MUSCL.

Evidência: `r278/quad/QA_*/{jacd,jacq,jac_classes}.csv`.
