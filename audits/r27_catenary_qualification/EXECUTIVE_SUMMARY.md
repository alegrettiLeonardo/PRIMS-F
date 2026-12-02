# R27 — Sumário executivo

**Catenary V1 RC: NO_GO.** As falhas do solver que limitavam a R26 têm causa raiz demonstrada e correção testada, o restart
ficou determinístico e há guardas de domínio; mas a regressão do mapa de 41 casos com as correções — condição para a RC —
ficou incompleta: três paradas preventivas de disco, causadas pela expansão do pagefile do Windows sob pressão de memória
do sistema (fora do WSL), interromperam a campanha.

## Achados principais (todos com evidência em `evidence/`)

1. **Família B (6 casos da R26) — causa raiz PROVEN, corrigida.** O Newton interno da face da junção (selo com líquido à
   esquerda) testava a vazão de líquido relativa a |F₁|; na inversão do líquido F₁ → 0 e a precisão exigida ficava abaixo do
   arredondamento de F₁ (~c_l·ulp(ρ)). A raiz existe, é única e bem condicionada (5/5 despejos). Opção
   `junction_seal_flux_scale='ACOUSTIC'` (mesma precisão relativa em pressão para as duas condições): fixtures 5/5 passam;
   teste de 464 verificações; a configuração admite refluxo de líquido pela junção e o limite de admissibilidade
   (λ₂ = 0, j = −0,376 m/s) foi demonstrado.
2. **Família A (13 casos) — duas causas.** (a) PROVEN, corrigida: com a transição LINEAR do código dos autores, a
   recuperação falhava por critério de parada nas quinas da faixa, com raiz existente (18/18 despejos); opção
   `recovery_root_test='BRACKET'` (nunca inventa raiz num salto; teste de 35 verificações). (b) **Limites de modelo**: acima
   de **α_c = 1/C₀ o sistema de Burr com Bendiksen deixa de ser hiperbólico** (par acústico complexo, demonstrado a
   40 dígitos) e, após o blowdown, o **refluxo no topo** exige gás do separador, não representável pelo fechamento.
3. **Restart (P0)**: três defeitos corrigidos (bytes não inicializados no passo 0, restart do passo 0 ilegível pela própria
   corrida DELTA, registro de junção com memória indefinida). Contrato D1–D5 bit a bit em Euler e BDF2.
4. **Guardas**: guarda prévia de decks (15 testes) e monitor em execução OFF/WARN/STOP (STOP verificado).
5. **Novos ciclos**: T3C03 (família B) e T3C12 (família A), que a R26 não completava, dão ciclos SS1 de 353,5 s e 111,0 s,
   com perda de 54–65 % do líquido do riser por ciclo; fora do domínio qualificado (refluxo no topo) e não convergidos.
6. **Regressão de código**: caminho padrão e opções R13–R26 bit a bit; 43/43 testes Fortran; 150 + 22 pytest; casos válidos
   da R26 reexecutados com o conjunto R27 dão resultados idênticos bit a bit (T3C21, T4C15; T3C02 nos 912 s executados).
7. **Bendiksen (1984) conferido no original** (adendo pós-rodada, PDF fornecido pelo usuário): a forma de BBN 2010 usada
   no código coincide com o original na relação de deriva, no Fr, no limiar 3,5 e nos U_d; diverge na forma angular de C₀
   (original sen²θ) e na transição, que o autor declara **contínua em v_B** — a lacuna sem solução da forma `STEP` é
   artefato da correlação, não física. Ramo alto e transição só foram medidos em D ≤ 2,42 cm (extrapolação em 52,5 mm).
   Os dados de escoamento descendente corroboram o limite da junção j* em ~10 %. Sem mudança de código (decisão de modelo
   fica para o usuário, `FAMILY_A_BENDIKSEN.md` § 1.5).

## Vereditos

```
R26_BASELINE              = FROZEN
R27_NUMERICAL_QUALIFICATION = PARTIAL
FAMILY_A                  = PARTIAL
FAMILY_B                  = PARTIAL
SS2                       = NOT_QUALIFIED
SS3                       = NOT_QUALIFIED
REGRESSION_GATE           = INCOMPLETE
CATENARY_V1_RC            = NO_GO
PUSH                      = NOT_PERFORMED
MERGE                     = NOT_PERFORMED
```

Documentos: `STATUS.md`, `RESTART_AUDIT.md`, `FAMILY_B_SEAL_REFLUX.md`, `JUNCTION_WAVE_CURVES.md`, `FAMILY_A_BENDIKSEN.md`,
`HYPERBOLICITY_ANALYSIS.md`, `MUSCL_JACOBIAN_QUAD_AUDIT.md`, `REGIME_CLASSIFIER_QUALIFICATION.md`, `SS2_SS3_QUALIFICATION.md`,
`SPATIAL_TEMPORAL_CONVERGENCE.md`, `N401_PERFORMANCE.md`, `DOMAIN_OF_APPLICABILITY.md`, `R26_R27_COMPARISON.md`,
`CATENARY_V1_RC_READINESS.md`, `REFERENCES.md`, `R26_CATENARY_BASELINE.json`, `R27_CASE_MATRIX.csv`, `MANIFEST_SHA256.txt`.
