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

Resultados (q22, 2026-12-06 02:41–02:57;
[PROFILE_N51_N401.csv](../../validation/diagnostics/ss1_mesh_20261123/evidence/r278/resources/PROFILE_N51_N401.csv),
gerado por `tools/r278_profile.py`). Todas as corridas completaram os 20 s, com 338 passos aceitos e 0 rejeições. CPU e
parede coincidem (100 % de um núcleo), e o RSS máximo fica entre 7,6 e 9,0 MB em todos os níveis.

| corrida | binário | parede (s) | s / passo | Newton | CPU da face da junção (s) | fração da face | curvas INTEGRAL / comutações localizadas |
|---|---|---|---|---|---|---|---|
| PFR_N51_a / _b | `r278_k` (K_R) | 60,33 / 63,09 | 0,179 / 0,187 | 958 | 52,7 / 55,1 | 0,874 / 0,873 | 212 629 / 26 351 |
| PFR_N101_a | `r278_k` | 64,67 | 0,191 | 956 | 49,2 | 0,761 | 206 578 / 17 461 |
| PFR_N101_b ¹ | `r278_k` | 74,75 | 0,221 | 956 | 56,7 | 0,759 | 206 578 / 17 461 |
| PFR_N201 | `r278_k` | 91,83 | 0,272 | 952 | 54,3 | 0,591 | 199 714 / 13 321 |
| **PFR_N401** | `r278_k` | **111,19** | 0,329 | 971 | 47,8 | **0,430** | 193 141 / 14 369 |
| PFK_N51_a / _b | `r278_a` (K, "antes") | 87,89 / 84,52 | 0,260 / 0,250 | 957 | 79,7 / 76,7 | 0,907 | 212 253 / 26 204 |
| PFK_N101_a / _b | `r278_a` | 77,94 / 74,34 | 0,231 / 0,220 | 956 | 62,8 / 59,7 | 0,806 / 0,803 | 207 235 / 17 107 |

¹ PFR_N101_b rodou junto com `r278_cls_sens.py` (nice 19, 45 s): 1 087 trocas de contexto involuntárias, contra
135 em _a. Fica fora das médias. A variação entre repetições limpas é de 4–5 % (N51: 60,3 contra 63,1 s; PFK_N51:
87,9 contra 84,5 s).

Leitura:

- **Escalonamento N51 → N401 (8× células): parede × 1,80** (61,7 → 111,2 s). A face da junção custa quase o mesmo em
  todos os níveis (48–55 s em 20 s simulados), porque depende do número de curvas avaliadas e não de N. O restante
  (malha, Jacobiano, Newton) cresce de 7,8 s em N51 para 63,4 s em N401, × 8,1, isto é, **linear em N**. Em N401, a
  face deixa de dominar (43 %).
- Isso vale para **custo por passo** numa janela de 20 s com Δt fixo pelo controle (338 passos em todas as malhas). Nas
  corridas longas, o Δt efetivo cai com Δx (SS2_T4C07_CONVERGENCE §2.2), e a parede por segundo simulado cresce mais:
  N101 → N201, × 2,8 em T4C07 (OPERATIONAL_RESOURCE_REPORT).
- **K_R contra K** (mesmo deck, mesmos 338 passos, Newton 958 contra 957): **1,40×** em N51 (61,7 contra 86,2 s) e
  **1,18×** em N101 (64,7 contra 76,1 s). O ganho está todo na face da junção (53,9 contra 78,2 s em N51). Ele vem
  da curva FROZEN, que avalia as peças congeladas, e não de otimização: é efeito colateral de uma correção de
  corretude, com praticamente o mesmo número de curvas (212 629 contra 212 253).
- N401 não foi substituído por extrapolação: a corrida PFR_N401 foi medida.

Veredito P6.6:

- `MEASURED_SPEEDUP = 1,40× (N51) / 1,18× (N101)`, K_R contra K, efeito da curva FROZEN; nenhuma otimização H4
  foi implementada;
- `N401_PERFORMANCE = PARTIAL`: medido em 20 s, com 0,33 s por passo e 9 MB. Não há corrida N401 de ciclo completo,
  porque a P6.6 pede perfilamento, não campanha.

A H4 (§1) continua NOT_RUN. Com a face em 43–87 %, o cache de curva (§1, linha 1) é a otimização de maior retorno em
N51–N101. Em N401, o restante linear em N passa a pesar tanto quanto a face.
