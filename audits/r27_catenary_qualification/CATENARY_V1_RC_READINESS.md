# Catenary V1 RC — decisão de prontidão (P4.6)

## Decisão: **NO_GO**

## Critérios (do enunciado da rodada) e situação

| Critério | Exigido | Situação R27 |
|---|---|---|
| Regressão global dos 41 casos com o conjunto proposto | obrigatória antes de recomendar a RC | **INCOMPLETA**: 5 completos (3 idênticos à R26 nos casos válidos; 2 novos fora do domínio), 5 interrompidos por recurso, 31 não executados |
| Nenhum defeito crítico não mitigado no domínio declarado | sim | nenhum defeito do solver demonstrado dentro da caixa; os defeitos encontrados (restart, famílias A e B) estão corrigidos e testados |
| Domínio explicitamente restrito | sim | declarado (`DOMAIN_OF_APPLICABILITY.md`, `CATENARY_V1_DOMAIN.json` v1.0-R27) |
| Guardas verificadas | sim | prévia: 15 testes; em execução: OFF/WARN/STOP verificados |
| Limitações documentadas | sim | sim (refluxo no topo, α > α_c não hiperbólico, transição Fr_j não qualificada, SS2/SS3 não qualificados) |
| Ausência de regressões críticas nos casos incluídos | sim | regressão de código: PASS (padrão e opções R13–R26 bit a bit, 43/43 Fortran, 150 + 22 pytest); regressão do mapa: incompleta |
| Convergência dos regimes declarados | SS1 (caso 2, R26) | SS1 convergido só no caso 2; SS2 sem estudo (P3.4 NOT_RUN) |

`CONDITIONAL_GO` exigiria, no mínimo, a regressão completa do mapa com o conjunto R27 na caixa declarada; ela não foi
executada por limite de recurso (duas paradas preventivas por expansão do pagefile do Windows). Pela regra da rodada,
não se recomenda a RC sem ela: **NO_GO**.

## O que mudou desde a R26

- Os dois mecanismos de parada do solver da R26 (famílias A e B) têm causa raiz demonstrada e correção qualificada por
  testes; nenhuma corrida R27 parou por falha do solver.
- O restart é determinístico em todos os passos, inclusive o passo 0 (contrato D1–D5).
- A guarda prévia e o monitor em execução existem e foram verificados.
- Identificados dois limites de modelo que **não são** falhas numéricas: perda de hiperbolicidade acima de α_c e
  refluxo no topo sem dado do separador.

## O que falta para `CONDITIONAL_GO` (domínio restrito à caixa)

1. Rodar o mapa de 41 casos com o conjunto R27 e `domain_monitor='STOP'` em condições de memória estáveis (sem a pressão
   de commit do Windows, ou com o pagefile em tamanho fixo e espaço reservado), e verificar que os 15 casos da caixa
   continuam válidos e idênticos.
2. Estudo de convergência de um caso SS2 da caixa (ex.: T4C03) e de um caso a ~2,7 bar.
3. Decidir, com dados, o tratamento do refluxo no topo (gás do separador) antes de ampliar o domínio para vazões baixas.
