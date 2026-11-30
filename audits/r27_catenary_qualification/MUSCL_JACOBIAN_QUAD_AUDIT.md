# Jacobiano MUSCL — auditoria em precisão quádrupla (P0.3)

## Estado

| Item | Situação | Evidência |
|---|---|---|
| Jacobiano montado MUSCL (pentadiagonal) × diferenças finitas em quádrupla, 306 colunas | **PASS** (R26, reaproveitado; nenhuma linha do operador MUSCL mudou na R27) | `validation/diagnostics/ss1_mesh_20261123/evidence/r26/analysis/ev_quad_MUSCL_h1e-12.csv`; relatório R26 § 4.3 |
| Suporte real do compilador à precisão pedida | **PASS** — `real128` (IEEE binary128, 113 bits de mantissa) do GNU Fortran 13.3, LAPACK quádruplo próprio (R21) | binário `prims_f_r26_quad` (SHA-256 `e21767e4…`) |
| Derivadas da transição Bendiksen LINEAR (faixa Fr_j 3,495–3,505) | **PASS** — 320 verificações contra diferenças centrais (2·10⁻⁶); quinas recusadas (`CLOSURE_DERIVATIVE`) | `tests/test_bendiksen_transition.f90` |
| Jacobiano do limitador de positividade (∂ψ/∂U, `gas_flux_jacobian='EXACT'`) | **PASS** em quádrupla a 1,4·10⁻¹⁴ (R23) | relatório R23 |
| Jacobiano implícito da face de selo (configuração líquido à esquerda) com a escala `ACOUSTIC` | inalterado: a escala muda só o teste de parada do Newton interno, não as equações nem `t1s_ijac` | `scr/module_simulate_pipe_riser.f90` (`t1s_liquid_left`) |
| Recuperação com `recovery_root_test='BRACKET'` | inalterado: mesma raiz (o critério só decide quando parar); o jacobiano analítico `DFduj` é avaliado no estado recuperado | `tests/test_recovery_bracket.f90` |
| Coluna U₃ da célula 64 (frente do riser) | **NOT_RUN** — exige ler o restart binário (com as frentes) no binário quádruplo; o formato do restart é real64 e não há conversor. A R22 mostrou concordância de 7·10⁻⁸ no passo resolvido | relatório R22/R26 |

## Resultado R26 (reproduzido aqui para rastreabilidade)

Estado da R21 (células 66–102 cheias de líquido com gás evanescente), deck `EVQ2_MUSCL` (Van Leer), passo relativo
h = 10⁻¹², colunas de gás h = 10⁻⁶ U₂. Máxima diferença relativa coluna a coluna, montado × diferenças em quádrupla:

| Região | U₁ | U₂ | U₃ | primeira ordem (R21) |
|---|---|---|---|---|
| riser 66–102 | 2,6·10⁻²² | 3,8·10⁻¹³ | 1,0·10⁻²⁰ | 2,6·10⁻²² / 5,3·10⁻¹³ / 2,8·10⁻²² |
| oleoduto e base do riser 1–65 | 2,0·10⁻² | 5,1·10⁻⁵ | 6,8·10⁻⁴ | 2,0·10⁻² / 6,4·10⁻⁵ / 6,8·10⁻⁴ |

No riser o jacobiano MUSCL é exato até o arredondamento quádruplo. No oleoduto os desvios coincidem coluna a coluna com
os de primeira ordem: a limitação é da referência (tolerâncias fixas dos solves internos do fechamento estratificado,
`tol = 10⁻¹²`, `tola = 10⁻¹³`), não do esquema MUSCL.

## Separação pedida (fluxos, primitivas, fechamento, reconstrução, limitadores, fontes, contornos, junção)

A auditoria R21–R26 foi feita sobre o **jacobiano global** do operador semidiscreto; a decomposição por contribuição já
existe em testes unitários dedicados:

| Contribuição | Teste | Situação |
|---|---|---|
| fluxo e transformação conservativas → primitivas | `test_primitives_numerics` (285 asserções), `test_closure_physics` (1110) | PASS (R27) |
| derivadas dos fechamentos (Chexal, Bendiksen STEP/LINEAR) | `test_chexal_derivative_tail`, `test_bendiksen_transition` (320) | PASS |
| reconstrução MUSCL e limitador | `test_muscl` | PASS (suíte R26) |
| fontes (gravidade, atrito) | `test_fv_operators`, `test_source_boundary` | PASS (suíte R26) |
| contornos | `test_boundaries_time`, `test_hydrostatic_outlet` | PASS (suíte R26) |
| junção (T1/H4/H7, jacobiano implícito) | `test_junction_seal` (38), `test_junction_t1` (14), `test_front_subcell` (181) | PASS (R27, após as mudanças) |

Nas quinas (transição LINEAR), as derivadas laterais são as dos ramos adjacentes; o código recusa exatamente a quina,
como no salto original, e o jacobiano de Clarke é o fecho convexo dos dois laterais — ver `FAMILY_A_BENDIKSEN.md` para o
efeito no Newton externo.

## Conclusão

**Jacobiano MUSCL: correto** no domínio auditado (PASS, R26, sem mudança de código R27 no operador). A coluna U₃ da
célula 64 continua **NOT_RUN** (falta ferramenta de leitura do restart em quádrupla), sem defeito demonstrado.
