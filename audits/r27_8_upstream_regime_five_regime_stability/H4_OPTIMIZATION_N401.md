# R27.8 — P6.5 Otimização H4 e P6.6 perfilamento N401

## 1. Otimização H4 (P6.5): `H4_OPTIMIZATION = NOT_RUN`

Nenhuma otimização de desempenho foi implementada nesta rodada. As 8 alterações de fonte da R27.8 (`66b2a68` …
`883eb37`) são correções e opções de **corretude**:

- seleção de regime;
- curva FROZEN;
- contração;
- ADAPTIVE (reprovada);
- REFINE;
- NATURAL.

O prazo foi gasto nas falhas críticas, pela regra do complemento ("priorizar a correção causal"). Nenhuma das
alternativas de P6.5 (reutilização de primitivas, continuação de raízes, cache de curvas, Jacobianos analíticos) foi
tentada. Por isso, a validação de invalidação de cache também não se aplica.

O que está medido e serve de ponto de partida
([OPERATIONAL_RESOURCE_REPORT](OPERATIONAL_RESOURCE_REPORT.md) §3):

| achado medido | magnitude | otimização candidata (não implementada) | risco para a física |
|---|---|---|---|
| a face da junção domina a parede | 71–94 % nas corridas K_R completas | cache da curva INTEGRAL por estado de partida + continuação da raiz H4 entre iterações de Newton | baixo, se o cache for invalidado em passo rejeitado, mudança de peça, de configuração H4/H7 ou da frente e restart |
| repetições NATURAL recusadas | 1e5–2e6 por corrida, 0 aceitas fora de T4C18 | testar `frz_pieces` do iterado **antes** de repetir a recuperação | nenhum: a decisão de aceitar ou recusar é a mesma, só que antecipada |
| paradas por estagnação depois de MODEL_DOMAIN_LIMIT | ~3600 s de parede por parada (4 no K_R) | parada diagnóstica por Δt mínimo com mapa H4 automático | nenhum sobre corridas que completam; muda só o término de corridas que já falhariam |

Nenhum item acima muda seleção de raiz, tolerância, precisão ou fechamento. Todos exigem regressão LEGACY bit a bit e
igualdade bit a bit das corridas K_R antes e depois.

## 2. Perfilamento N51 → N401 (P6.6)

Pré-registrado na q22 (`evidence/r278/tools/q22.sh`, bloco depois de `q22A.DONE`):

- binário final `prims_f_r278_k`, configuração K_R;
- 20 s simulados a partir de `V5_T3C02_SS1`;
- níveis N51 (×2), N101 (×2), N201 e N401 (prefixo PFR_), com `timebin8.sh` (CPU, parede e RSS máximo por `/usr/bin/time`);
- a mesma janela com o binário da candidata K (`prims_f_r278_a`, PFK_, N51 e N101 ×2), como referência "antes".

Resultados: **pendentes** (a q22 ainda executa os níveis de T4C07). Esta seção será preenchida com os números medidos.
N401 não será substituído por extrapolação.
