# R27.8 — Aptidão para as campanhas de 41 e 54 casos (P6.8)

READY significa aptidão para **iniciar** a campanha definitiva, não validação experimental concluída. Nenhuma campanha
foi iniciada nesta rodada.

## 1. Composição das campanhas

Fonte: [EXPERIMENTAL_UNIVERSE_41_54.csv](EXPERIMENTAL_UNIVERSE_41_54.csv).

| regime experimental | 41 prioritários | 54 do universo | resultado K_R nesta rodada |
|---|---|---|---|
| OSC | 13 | 20 | T3C17: MODEL_DOMAIN_LIMIT em 260–285 s (3 níveis); T4C18: SS2 (errado) |
| SS3 | 9 | 13 | T3C11: MODEL_DOMAIN_LIMIT em 97 s; T3C12: INDETERMINATE (2 ciclos em 600 s, T ≈ 118 s) |
| SS1 | 9 | 9 | T3C02: SS1 (certo) |
| SS2 | 5 | 5 | T4C03: SS2 (certo); T4C07: SS1 (errado, r ≈ 1,08, r^BBN ≈ 1,6) |
| STABLE | 5 | 7 | T4C20: STABLE (certo) |

## 2. Aptidão por regime

| regime | aptidão | motivo |
|---|---|---|
| STABLE | **NOT_READY** | 1/1 representativo correto e espectro coerente, mas nenhum STABLE independente foi rodado com K_R. Um caso só não basta |
| OSC | **NOT_READY** | o representativo sai do domínio do modelo antes de 5 ciclos, e o independente dá SS2 |
| SS1 | **NOT_READY** | o representativo está certo, mas o modelo também prevê SS1 para T4C07, que é SS2 experimental. A previsão é numericamente resolvida (GCI de r 0,38 %, faixa 1,087–1,095), e por isso o erro é de modelo: a golfada sai longa demais |
| SS2 | **NOT_READY** | 1/2 (T4C03 certo, T4C07 errado) |
| SS3 | **NOT_READY** | o representativo sai do domínio em 97 s, e o independente fica indeterminado em 600 s |

## 3. Veredito

`CAMPAIGN_41_CASES = BLOCKED` e `CAMPAIGN_54_CASES = BLOCKED`.

Bloqueios:

1. **Decisão de modelagem do usuário.** O MODEL_DOMAIN_LIMIT da junção (CRITICAL_FAILURES §3.6, §3.9) atinge os dois
   regimes mais numerosos: 22 de 41 e 33 de 54 casos são OSC ou SS3. Uma campanha agora produziria majoritariamente
   paradas conhecidas.
2. **9623 numérico de T4C07 com Δt/4** (§3.10): a causa está provada (localização do evento sem contração) e a correção opt-in `junction_t1_event_locate='CONTRACT'` foi verificada no reprodutor e na corrida completa: KS_T4C07_N51_DT4 completa 900 s (q23b), e os três níveis de Δt da K_S dão SS1. Enquanto CONTRACT não fizer parte da configuração final, a falha pode reaparecer em casos SS1/SS2
   com Δt pequeno.
3. **Fronteira SS1–SS2** (T4C07): a classe está errada nos quatro níveis de malha e passo que completam, e o erro é
   numericamente resolvido (`SS1_SS2_BOUNDARY_RESOLUTION = RESOLVED`). Corrigi-lo exige revisar o modelo do comprimento
   de golfada, e não refinar mais.
4. **Custo.** 1,7–12 s de parede por s simulado nas corridas que completam
   ([OPERATIONAL_RESOURCE_REPORT](OPERATIONAL_RESOURCE_REPORT.md)), e ~1 h de guard por parada de domínio. A campanha
   de 41 casos × 900 s custaria de 1 a 5 dias de parede (41 × 900 s × 2–12 s/s), sem otimização da H4.

## 4. Plano, para quando os bloqueios forem levantados

1. Decisão do usuário sobre o limite do fechamento estratificado na junção. Implementar como opt-in, com regressão
   LEGACY 8/8.
2. Decidir se a correção CONTRACT de §3.10 entra na configuração final. Causa provada, reprodutor verificado, corridas
   completas KS_T4C07 3/3 COMPLETED (q23b).
3. Repetir os cinco representativos e os três independentes com a configuração resultante, de uma só vez
   (frente F, sem combinar configurações).
4. Otimização da H4 (cache de curva e filtro NATURAL, [H4_OPTIMIZATION_N401](H4_OPTIMIZATION_N401.md) §1), com
   igualdade bit a bit.
5. Campanha de 41 casos, em ordem STABLE → SS1 → SS2 → SS3 → OSC:
   - 900 s por caso;
   - uma corrida por vez;
   - classificador congelado `49f92667…`;
   - guard de estagnação;
   - horizontes fixados antes.
   Depois, os 13 casos restantes dos 54.
