# Domínio de aplicação demonstrado (P4.2, P4.4, P4.5)

## 1. O que a R27 demonstrou e o que não

| Fronteira | Tipo | Resultado R27 | Grau |
|---|---|---|---|
| Estabilidade linear do estacionário | linear | inalterada da R26 (40/41 em N51; 41/41 com N101 nos marginais) | PROVEN (R26) |
| Regime não linear (SS1/SS2/STABLE) | não linear | dentro da caixa observada da R26 (j_l0 ≥ 0,3 m/s, j_g0 ≤ 0,7 m/s): casos reexecutados com o conjunto R27 dão **os mesmos ciclos bit a bit** (T3C02 em 912 s, T3C21, T4C15) | SUPPORTED (amostra de 3) |
| Admissibilidade da junção (selo com líquido à esquerda) | matemática | admissível enquanto λ₂ = C₀ j + V_gj > 0 no traço do riser: j_traço > −0,376 m/s na base (θ = 2,33°); limite localizado numericamente com 5 algarismos | PROVEN |
| Hiperbolicidade do sistema contínuo | matemática | perdida para **α > α_c = 1/C₀** (0,833 no ramo de alto Froude; 0,837–0,947 no baixo, conforme θ de 75° a 2,3°), par acústico complexo | PROVEN |
| Transição de Bendiksen Fr_j = 3,5 | constitutiva | forma impressa: sem solução na lacuna (PROVEN, R14/R26), artefato da correlação por trechos — o original declara v_B contínuo na transição (Bendiksen 1984, p. 477); forma `LINEAR` (código dos autores) + `BRACKET`: o solver atravessa (fixtures T3C06/T3C11; ciclos de T3C12), mas a largura 0,01 não é medida (transição observada em ~3,2–4,0; troca recomendada em Fr ≈ 2,3 para θ ≤ 30°) e ramo alto/transição só foram medidos em D ≤ 2,42 cm | numericamente atravessável, **não qualificada** |
| Líquido descendo no riser (contracorrente) | constitutiva | extensão \|j\| de BBN: na base (θ ≤ 30°) reproduz o v₀ medido em D = 5 cm, θ = −5°, com C₀ 8 % acima; j* concorda em ~10 % com a parada medida da bolha (0,418 m/s); para inclinação local > 30° a bolha longa se fragmenta (Bendiksen 1984, p. 475) — sem suporte na parte íngreme | SUPPORTED na base; fora do suporte acima de 30° |
| Refluxo no topo do riser | contorno | quando uma fase entra pelo topo, o contorno padrão usa o traço interior; quando as duas entram (3132), não há dado do separador (gás, α → 1, não representável por Bendiksen) | MODEL_LIMITATION |
| Robustez numérica (falhas do solver) | numérica | famílias B e A corrigidas (critérios de parada); nenhuma parada do solver nas corridas R27 | SUPPORTED |

Fronteiras **não confundidas**: a parada computacional não é tratada como instabilidade física (o classificador congelado
nunca chama uma parada de STABLE); a região fora da hiperbolicidade não é tratada como regime físico; a travessia
numérica da faixa LINEAR não é tratada como validação da correlação.

## 2. Domínio declarado para a Catenary V1 (versão R27)

Inalterado em relação à R26 nas grandezas físicas — a R27 não acumulou casos completos suficientes fora da caixa para
ampliá-lo (mapa interrompido por recurso):

- **Aparato**: geometria e fluidos do BBN 2010 (D = 52,54 mm, catenária X = 6,435 m, Z = 9,886 m, oleoduto 57,4 m a −2°;
  ar–água, 16–22 °C).
- **Pressão do separador**: 1,94–2,76 bar abs.
- **Vazões**: j_l0 ≥ 0,3 m/s e j_g0 ≤ 0,7 m/s (caixa observada da R26; 15/15 completos na R26; 3/3 idênticos na R27).
- **Numérica**: N51 ou N101, Δt ≤ 0,0625 s, conjunto de opções do mapa (T1 + LIQUID_BRIDGE + SUBCELL + HEAD + LIMITED/WAVE,
  gás isotérmico, Bendiksen `closure_riser=2`).
- **Opções R27 admitidas no domínio**: `junction_seal_flux_scale` FLUX|ACOUSTIC, `recovery_root_test` RESIDUAL|BRACKET,
  `bendiksen_transition` STEP|LINEAR (idênticas dentro da caixa); `domain_monitor` recomendado em `STOP`.
- **Exclusões em execução (guarda `domain_monitor='STOP'`)**: célula Bendiksen com |Fr_j − 3,5| < 0,05; refluxo de fase no
  topo; α > α_c − 0,02. Avisos: traço da junção abaixo de ½ do limite de admissibilidade; contracorrente no riser.

Arquivo de domínio para a guarda prévia: `validation/domain/CATENARY_V1_DOMAIN.json` (versão 1.0-R27).

## 3. Guardas

| Guarda | Implementação | Verificação |
|---|---|---|
| Prévia (P4.4) | `scripts/domain_guard.py`: INVALID_INPUT / OUTSIDE_QUALIFIED_DOMAIN / ACCEPT, achados com parâmetro, valor, conjunto admissível, motivo e referência; modo `enforce` recusa | 15 testes PASS; aplicada aos 41 decks da R26: os casos válidos da caixa são aceitos, as famílias A/B ficam fora |
| Em execução (P4.5) | `domain_monitor` (WARN/STOP) só sobre estados **aceitos**; eventos com tempo, célula, variável, valor, limite e categoria | OFF = saídas byte-idênticas; WARN = solução idêntica a OFF no SS1 de referência (60 s, 0 eventos); STOP = T3C05 parado com 9951 em 34,764 s no primeiro estado aceito com Fr_j = 3,4973 (célula 86); WARN registrou os eventos 1, 2, 4 e 5 nas fixtures |

Categorias de término usadas no relatório: INVALID_INPUT (guarda prévia), OUTSIDE_QUALIFIED_DOMAIN (guarda prévia ou
monitor STOP), PHYSICALLY_INADMISSIBLE_STATE (recusas do solver por estado fora do domínio físico, ex. α ∉ (0,1)),
NUMERICAL_FAILURE (paradas do solver sem causa constitutiva), MODEL_LIMITATION (3132 refluxo no topo, 8011 perda de
hiperbolicidade, 1621 junção não admissível), RESOURCE_LIMIT (interrupção pela guarda de disco/memória).
