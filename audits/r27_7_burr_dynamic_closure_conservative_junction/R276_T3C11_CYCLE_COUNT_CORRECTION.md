# Correção: janela estendida T3C11 da R27.6 (`D_T3C11_330`) — um ciclo SS1 completo e um interrompido

A R27.6 (EXECUTIVE_SUMMARY, P3_P6_STATUS, FLOW_REGIME_TRANSITION_CRITERION e STATUS) registrou "dois ciclos SS1
completos". Os eventos de bloqueio da base do riser (vazão mássica de gás na base ≤ 1e-4 × média da entrada, o
mesmo critério do classificador R26/R27.7), recalculados do `monitor.csv` de `r276/runs/D_T3C11_330`, mostram:

| Evento | t (s) | p_rb (bar) | Fase |
|---|---:|---:|---|
| bloqueio | 102,602 | 2,266 | início do ciclo 1 (formação do slug) |
| abertura | 164,349 | 2,984 | penetração de gás / produção do slug |
| bloqueio | 179,071 | 2,253 | queda do líquido (*fallback*) |
| reabertura breve | 180,404 | 2,017 | reabertura durante o *fallback* (+1,33 s) |
| bloqueio | 182,252 | 2,279 | **fim do ciclo 1** / início do ciclo 2 |
| abertura | 242,567 | 2,984 | penetração de gás do ciclo 2 |
| bloqueio | 257,303 | 2,251 | queda do líquido do ciclo 2 |
| **parada 9621** | 258,570 | — | +1,27 s após o bloqueio, na reabertura correspondente à de 180,404 s |

O ciclo 1 (102,60 → 182,25 s, 79,65 s) passou por todas as fases. O ciclo 2 formou o slug, produziu-o, sofreu a
penetração e iniciou o *fallback*. A execução parou exatamente na reabertura transitória do *fallback*, que no ciclo 1
ocorreu 1,33 s após o primeiro bloqueio. O bloqueio definitivo que fecharia o ciclo 2 (equivalente ao de 182,25 s)
nunca ocorreu.

**Correção:** a R27.6 demonstrou **um ciclo SS1 completo e um segundo ciclo interrompido** na fase de *fallback*. O
intervalo de 78,21 s é o intervalo entre as duas penetrações (164,35 → 242,57 s pelo critério acima, 78,22 s), não o
período de dois ciclos completos. A pressão máxima foi de 2,996 bar. O regime experimental é SS3. As conclusões
qualitativas da R27.6 (base bloqueada a cada ciclo, regime simulado do tipo SS1 contra SS3 experimental) não mudam.
O que muda é a contagem de ciclos, e com ela a evidência de periodicidade: um único ciclo completo não estabelece um
ciclo-limite.

Ferramenta: `evidence/r277` (cálculo reproduzível descrito acima; mesmo critério de bloqueio de
`tools/r277_classify5.py`).
