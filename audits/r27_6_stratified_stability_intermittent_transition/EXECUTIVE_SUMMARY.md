# R27.6 — Estabilidade do estratificado e transição para escoamento intermitente — Sumário executivo

Branch `feature/r27-6-stratified-stability-intermittent-transition` (de 8c6bccf). Commits: 5271b27 (ferramentas),
485ac47 (solver + testes), 38abd24 (diagnósticos), 47d07c1 (auditoria), 756d259 (handoff), 7366ee8 (orçamento de
tempo do CI) e o fechamento da janela estendida no commit seguinte. Continuidade em `STATUS.md`.

## Resultado em uma frase

A perda de hiperbolicidade do fechamento estratificado é causada **exatamente** pela faixa de transição linear da
velocidade interfacial (2000 < Re_l < 2200, ∂u_i/∂u_l ≈ −6…−7) — corrigida por uma lei monótona opt-in sem parâmetro
livre —, mas não é ela que bloqueia as simulações: T3C11 atravessa 102,404 s com o código final (a parada da R27.5
vinha de corridas interrompidas com binários intermediários), e T3C05 para porque a junção exige um estado do oleoduto
**fisicamente intermitente** (IKH ≪ 0, X_TD ≈ 600), o que demonstra a necessidade de um fechamento intermitente na
junção, ainda não implementado. Na janela estendida (`D_T3C11_330`), o fechamento padrão produz **dois ciclos
completos de golfada severa SS1** em T3C11 (intervalo de 78,21 s), enquanto o experimento é SS3. A corrida para na
reabertura da base do riser após o 2º blowout, por refluxo intenso na junção (família A da R26), e não por perda de
hiperbolicidade.

## Respostas (33)

1. **Disco recuperado:** 275 MB no ext4 (objetos de compilação e `__pycache__`, inventariados); 0 no C: (VHDX não
   encolhe, por construção). C: 20,95 → ≈ 13,3 GiB por consumo do lado Windows (VHDX e pagefile constantes).
2. **Capacidade:** acima do alerta de 10 GiB toda a rodada; alvo de 20 GiB **não atingido**.
3. **Scripts:** `evidence/r276/tools` (supervisor, filas, regressão) versionados; R27.5 reconstituídos.
4. **Bundles:** r27_start…r275 restaurados num clone isolado: HEAD 8c6bccf, árvore idêntica, fsck rc 0.
5. **Regressão R27.5:** PASS 8/8 — 7 idênticos e GFH_T3C05 cuja referência foi gerada por binário intermediário
   R27.4 (1adae47 = f6309fa nesse par, provado). Baseline `R275_STRATIFIED_ACOUSTIC_BASELINE` = `r276/runs/QR_i_*`.
6. **Primeiro estado não hiperbólico:** estado intermediário da curva integral da onda 1 do oleoduto (candidato de
   junção), exatamente na entrada da faixa 2000 < Re_l < 2200 (Re_l = 2000,000000001 ou 2199,99999999).
7. **Categoria:** intermediário da curva integral / candidato de junção — nenhum estado aceito, iterado de Newton ou
   reconstrução MUSCL é não hiperbólico (todas as células, 4 estados, 40 dígitos).
8. **Hugoniot resolve?** Não: o ramo de Hugoniot viola Lax em todos os pontos (para p* > p₀ a onda 1 é rarefação).
9. **Validade do estratificado:** células aceitas IKH > 0 e VKH < 0 (ondas de rolo); ao longo da compressão de T3C11
   IKH < 0 a partir de p = 2,46 e X_TD > 1 a partir de ≈ 2,40 (antes da perda matemática); em T3C05 a perda ocorre
   com o estado ainda estratificado (IKH > 0, X_TD 0,68).
10. **Ligação com instabilidade interfacial:** λ₂ do PRIMS-F = C_V de Barnea & Taitel (1,4502 m/s nas duas vias);
    a hiperbolicidade **não** equivale a IKH > 0 (1230/896 estados hiperbólicos com IKH ≤ 0 nos mapas).
11. **Critério:** físico, não espectral — estratificado se IKH > 0 e X_TD < 1 (Barnea 1991a via B&T 1992 p. 828;
    T&D 1976 eq. 25); u_l < 0 e ∂F/∂R_L < 0 registrados. Implementado como diagnóstico `stratified_stability`.
12. **Contracorrente:** hiperbólico com u_l < 0 fora da faixa de u_i; fisicamente sinaliza golfada (B&T p. 826).
13. **Fechamento intermitente:** NOT_IMPLEMENTED; necessidade **demonstrada** em T3C05, não em T3C11.
14. **Estratégia C:** NOT_NEEDED — o vetor de estado já é conservativo; troca de fechamento a U fixo é exata.
15. **Transições conservativas:** PASS (por construção; balanços ≤ 1,4e-12 kg; remapeamentos ≤ 3e-15).
16. **Convergência INTEGRAL:** 4ª ordem no trecho suave (T3C11); não monótona sem localização das trocas (T3C05),
    o que sustenta a localização feita pelo solver.
17. **Jacobianos quad:** não refeitos (análise de sinal em 40 dígitos na ferramenta independente).
18. **Resíduos MIXTURE:** sem novas corridas; R27.5 mantido.
19. **9624:** `prepare_dissipation` + face de junção sem convergência; **não** removido por `INTEGRAL` nem por
    `MONOTONE` (44,703 s nos dois) — mesma necessidade física da junção.
20. **Positividade MUSCL:** NOT_RUN (janelas críticas sem reconstrução).
21. **Janelas BE/BDF2:** `CRITICAL_WINDOWS_BE_BDF2.csv` — T3C11 BE completa; T3C05 BE e BDF2 param (LINEAR e
    MONOTONE).
22. **Speedup:** nenhum; MONOTONE custa 3,8× em T3C11 (961 × 250 s de parede).
23. **N401:** NOT_RUN.
24. **T3C02:** 900 s idênticos bit a bit com o binário final (SS1 herdado, T = 79,48 s).
25. **T3C11 desde t = 0:** NOT_RUN. A janela a partir de ≈ 102,3 s completa 130 s; estendida (`D_T3C11_330`), dá
    dois ciclos SS1 completos (bloqueio 105,08/184,00 s, penetração 164,47/242,68 s, intervalo 78,21 s, p_rb máx.
    2,996 bar) até parar em 258,570 s (9621, refluxo na junção na reabertura da base: Fr_j 2,92,
    j_trace −1,12 m/s). Balanço ≤ 5,9e-12 kg. Detalhes em `P3_P6_STATUS.md`.
26. **SS2:** não demonstrado (NOT_RUN desde t = 0).
27. **SS3:** não demonstrado. T3C11 é SS3 experimental, mas a simulação dá **SS1** (bloqueio completo e líquido no
    topo antes da penetração, dois ciclos): com o fechamento padrão, o modelo superestima a severidade, com as ressalvas
    de reinício, malha e capacidade a montante. Nenhum parâmetro foi ajustado.
28. **Convergência:** NOT_RUN.
29. **Domínio:** inalterado (Catenary V1.0 RESEARCH_ONLY); opções novas opt-in, não promovidas.
30. **Bloqueios:** fechamento intermitente na junção, exigido por T3C05 (41,084 s) e pela reabertura da base após o
    blowout em T3C11 (258,570 s); divergência de regime em T3C11 (SS1 simulado × SS3 experimental); T3C11/T3C05 desde
    t = 0; decisão do usuário sobre MONOTONE; C: < 20 GiB.
31. **41 casos:** NOT_READY; campanha não iniciada.
32. **Push:** branch publicada sem force; SHA local = remoto (`GITHUB_PUBLICATION_REPORT.md`). O CI falhou na
    primeira publicação só por TIMEOUT de `test_kinematic_reservoir` (180 s padrão, teste de ≈ 270 s, existente desde a
    R27.2). Com o orçamento de 600 s (7366ee8), o CI passa: 49/49 com verificações de execução.
33. **PR:** #7 (https://github.com/alegrettiLeonardo/PRIMS-F/pull/7) foi aberto como Draft e **mergeado pelo dono do
    repositório** (0824aa3, head 756d259), não pelo agente. Os commits posteriores estão no Draft #8
    (https://github.com/alegrettiLeonardo/PRIMS-F/pull/8), sem merge.

## Matriz de hipóteses

| ID | HIPÓTESE | CAUSA | IMPLEMENTAÇÃO | TESTE | EVIDÊNCIA | STATUS | COMMIT |
|---|---|---|---|---|---|---|---|
| H1 | perda em estados aceitos/iterados | — | ferramenta 40 dígitos | todas as células, 4 estados | `CRITICAL_STATES` | REFUTED | 38abd24 |
| H2 | perda na curva da onda 1 = faixa 2000–2200 de u_i | ∂u_i/∂u_l < 0 | — | varredura Re_l, curvas, eventos | `HYPERBOLICITY_DOMAIN_MAP` | PROVEN | 38abd24 |
| H3 | perda = limite físico do estratificado (R27.5) | — | margens KH/T&D | T3C05 IKH > 0 na perda | `INTERFACIAL_STABILITY_AUDIT` | REFUTED (parcial: T3C11 sai do domínio antes) | 485ac47 |
| H4 | Hugoniot resolve | — | locus RH + Lax/Liu | 460 pontos | `ACOUSTIC_HUGONIOT_COMPARISON` | REFUTED | 38abd24 |
| H5 | atrito de parede C⁰ 2000–2300 causa perda | — | — | Re_l 2201–2290 | `HYPERBOLICITY_DOMAIN_MAP` | REFUTED | — |
| H6 | lei monótona de u_i restaura hiperbolicidade | — | `interfacial_velocity_transition='MONOTONE'` | 406 verificações; varredura 0/936; 4 curvas | `FLOW_REGIME_TRANSITION_CRITERION` §2 | PROVEN | 485ac47 |
| H7 | MONOTONE desbloqueia as janelas críticas | — | idem | 5 janelas | `CRITICAL_WINDOWS_BE_BDF2.csv` | REFUTED (desfechos inalterados) | 485ac47 |
| H8 | T3C11 trava em 102,404 s (R27.5) | corridas interrompidas, binários intermediários | — | réplica exata f6309fa | `R_T3C11_A2_i` | REFUTED | — |
| H9 | T3C05 exige estado intermitente na junção | junção H4 explora IKH ≪ 0 | diagnóstico `BARNEA1991` | eventos M2/M_H2M | `FLOW_REGIME_TRANSITION_CRITERION` §4 | SUPPORTED | 485ac47 |
| H10 | estratégia C necessária | — | — | estrutura de U | §3 | REFUTED (NOT_NEEDED) | — |
| H11 | referência GFH_T3C05 de binário intermediário | — | — | r274_d × i | `R275_REGRESSION_CONFIRMATION` | PROVEN | — |
| H12 | λ₂ = C_V (B&T) | — | `stratified_kh_margins` | duas vias | `INTERFACIAL_STABILITY_AUDIT` | PROVEN | 485ac47 |
| H13 | T3C11 reproduz o regime SS3 experimental | — | — | `D_T3C11_330` + `r276_cycle_phases.py` | `P3_P6_STATUS` (dois ciclos SS1) | REFUTED (fechamento padrão; a partir do reinício R27.4) | — |
| H14 | parada de `D_T3C11_330` = perda de hiperbolicidade | refluxo na junção na reabertura da base (família A, R26) | — | eventos de domínio + classes dos candidatos | `P3_P6_STATUS` | REFUTED (0 candidatos na faixa de u_i) | — |

## Vereditos

```
WINDOWS_RESTART                      = DONE (pelo usuário)
DISK_CLEANUP                         = PASS (seguro; ganho no C: = 0)
DISK_TARGET_20GIB                    = NOT_MET
BACKUP_RESTORE                       = PASS
BINARY_IDENTITY                      = PROVEN (f6309fa e 485ac47)
LEGACY_REGRESSION_GATE               = PASS (8/8, binários R27.5 e R27.6)
STRATIFIED_HYPERBOLICITY_DERIVATION  = PASS
FIRST_NON_HYPERBOLIC_STATE           = PROVEN (curva integral da onda 1, faixa de u_i)
HUGONIOT_RESOLVES                    = NO
INTERFACIAL_STABILITY_CRITERION      = IMPLEMENTED (diagnóstico)
INTERFACIAL_VELOCITY_MONOTONE        = IMPLEMENTED (opt-in, EXPERIMENTAL, não promovida)
INTERMITTENT_JUNCTION_CLOSURE        = NOT_IMPLEMENTED (necessidade demonstrada em T3C05)
STRATEGY_C                           = NOT_NEEDED
CONSERVATIVE_TRANSITIONS             = PASS
T3C11_102404                         = PASSES (código final, LINEAR e MONOTONE)
T3C11_FULL_TRANSIENT                 = NOT_RUN (desde t = 0)
T3C11_EXTENDED_WINDOW                = 2 CICLOS SS1 (intervalo 78,21 s); parada 9621 em 258,570 s (refluxo na junção)
T3C11_REGIME_VS_EXPERIMENT           = DISAGREES (SS1 simulado × SS3 experimental)
T3C05_WINDOW                         = FAIL (41,084 s BE; 44,703 s BDF2)
SS1                                  = PASS (T3C02, herdado; bit a bit)
SS2                                  = NOT_DEMONSTRATED
SS3                                  = NOT_DEMONSTRATED (T3C11 simulado = SS1)
UNIT_TESTS                           = PASS (49/49; Python 150/150 + 22/22)
CI_GITHUB                            = PASS (7366ee8: 49/49 com verificações de execução; 756d259 falhou só por TIMEOUT de 180 s)
CAMPAIGN_41_CASES                    = NOT_READY (não iniciada)
PUSH                                 = DONE (sem force; local = remoto)
PULL_REQUEST                         = #7 mergeado pelo dono do repositório (0824aa3); #8 Draft (acompanhamento)
MERGE                                = NOT_PERFORMED pelo agente (#7 mergeado pelo dono; #8 sem merge)
CATENARY_V1_RC                       = NO_GO
```

Documentos consolidados: `INTERFACIAL_STABILITY_AUDIT.md` (+ KH), `FLOW_REGIME_TRANSITION_CRITERION.md`
(+ fechamento intermitente, estratégia C, transições conservativas), `BACKUP_RESTORE_QUALIFICATION.md`
(+ segurança operacional), `P3_P6_STATUS.md` (quad, MIXTURE, 9624, MUSCL, junção, N401, convergência, domínio,
campanha).
