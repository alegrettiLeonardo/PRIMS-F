# R27.5 — Domínio de aplicação (interseção demonstrada) e prontidão

(Consolida `DOMAIN_OF_APPLICATION` e `CAMPAIGN_READINESS`.)

## 1. Domínio

| dimensão | demonstrado | observação nova desta rodada |
|---|---|---|
| geometria / fluidos | uma bancada (BBN 2010), ar–água, decks da R26 | — |
| fechamento do oleoduto | estratificado (`closure_pipe=1`, Fanning + Chen, transição linear 2000–2300) | **domínio hiperbólico limitado**: ondas de compressão fortes junto à junção, com gás escoando para montante, levam a espectro complexo (T3C11 102,404 s: +12 % de p; T3C05 41,084 s: +4 %) |
| curvas acústicas da junção | `PIECEWISE` robusta nas janelas, mas imprecisa para ondas fortes (erro 1,6 %, sinal de `u_g` trocado) e descontínua quando o caminho reto cruza um comutador duas vezes | `INTEGRAL` correta e contínua, mas expõe a falta de ondas admissíveis acima |
| configurações de junção | H4, H7, selo com célula líquida, H4R, H7R | custo por configuração medido (H4 domina) |
| integração temporal | BE; BDF2 com H7R: 3/4 janelas (T3C05 falha em +9,9 s) | H7R com escala de mistura: falhas do Newton 167/320 → 4/86 |
| corridas desde t = 0 | T3C02 (SS1) com `PIECEWISE` | com `INTEGRAL`, T3C02 trava em 231,8 s |
| SS2, SS3 | não demonstrados | — |

Nenhum resultado se generaliza a outra geometria, diâmetro, par de fluidos ou fechamento.

## 2. Prontidão

`CAMPAIGN_41_CASES = BLOCKED` (não iniciada). `SS1/SS2/SS3_READINESS = NOT_READY`.

Bloqueio principal identificado: **o fechamento estratificado do oleoduto não admite as ondas que a junção exige em
eventos de refluxo violento** (perda de hiperbolicidade, tipo Kelvin–Helmholtz). Com a quadratura correta isso aparece
como falha; com a antiga, como estado de traço inconsistente que só "funciona" porque não é verificado. A solução exige
uma decisão de modelagem (do usuário): representar a transição estratificado → intermitente no oleoduto junto à junção
(regime local de golfada, p. ex. a estratégia C com um critério físico de transição) ou restringir o domínio dos casos
aos que não visitam esses eventos.

Ordem sugerida: (1) reiniciar o Windows; (2) decidir o tratamento do regime do oleoduto na junção; (3) só então SS2/SS3
desde t = 0 e convergência.
