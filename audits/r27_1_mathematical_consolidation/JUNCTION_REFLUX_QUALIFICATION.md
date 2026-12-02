# R27.1 — Junção oleoduto–riser: refluxo, recessão do selo e limite `λ₂ = 0`

Escopo: a face da junção na configuração de selo com líquido à esquerda (rotina `t1s_liquid_left`), auditada na R27
(`audits/r27_catenary_qualification/JUNCTION_WAVE_CURVES.md`, `FAMILY_B_SEAL_REFLUX.md`). Aqui: (i) as opções `ACOUSTIC`
(junção) e `BRACKET` (recuperação) separadas por ablação; (ii) a junção com as variantes do fechamento; (iii) o limite
`λ₂ = 0` por variante e contra Bendiksen (1984).

`JUNCTION = PARTIAL`: resolve o refluxo de **líquido** pelo selo com os ramos BBN/`BBN_SIN2` e com `B1984/VBHERM`;
**falha** com `B1984/SMOOTH` quando a base do riser está dentro do intervalo de transição; ruptura e recessão só
exercitadas com BBN (R27); sem configuração para `λ₂ ≤ 0` (arraste de gás para o oleoduto).

## 1. Nomenclatura dos códigos

| código | decomposição | significado |
|---|---|---|
| 1621 | face da junção | configuração de ondas violada (`λ₂(U_M) ≤ 0`): limite de admissibilidade |
| 1623 / 1624 | face da junção | Newton interno sem passo amortecido admissível / máximo de iterações |
| 3623 | 2000 + 1623 | a mesma falha numa proposta do Newton global (etapa FACE) |
| 9623 | 8000 + 1623 | a mesma falha ao recalcular a dissipação no estado **já aceito** (`PREPARE_DISSIPATION`): a corrida não pode recuar |
| 9214 | 8000 + … | falha da recuperação de velocidade no estado aceito (família A; teste `RESIDUAL`) |

## 2. Ablação `ACOUSTIC` × `BRACKET` (BBN, rampa LINEAR; `CLOSURE_ABLATION.csv`)

Reinício no último estado aceito da R26; janela de +20 s (família B) ou +30 s (família A).

| fixture | `RESIDUAL`+`FLUX` (R26) | só `ACOUSTIC` | só `BRACKET` | `BRACKET`+`ACOUSTIC` (R27) |
|---|---|---|---|---|
| T3C04 (B) | 9623 em t₀ | **completa** | 9623 em t₀ | completa (idêntica a "só ACOUSTIC") |
| T4C09 (B) | 9623 em t₀ | **completa** | 9623 em t₀ | completa (idêntica) |
| T4C05 (A) | 9623 em t₀ | 8011 em +14,6 s | 9623 em t₀ | 8011 em +14,6 s (idêntica) |
| T4C01 (A) | 9214 em t₀ | 9214 em t₀ | 9623 em +6,5 s | 8011 em +19,1 s |
| T3C11 (A) | 9214 em t₀ | 9214 em t₀ | **completa** | completa (mesma trajetória) |
| T3C05 (A) | 9214 em t₀ | 9214 em t₀ | 6000 em +4,0 s (3132 no topo) | 6000 em +4,0 s (3132 no topo) |
| T3C03 (B) | 9624 em t₀ | **completa** | 9624 em t₀ | completa (idêntica) |
| T3C12 (A) | 9623 em t₀ | **completa** | 9623 em t₀ | completa (idêntica) |
| T3C06 (A) | 9214 em t₀ | 9214 em t₀ | **completa** | completa (mesma trajetória) |
| T3C08 (A) | 9214 em t₀ | 9214 em t₀ | 6000 em +2,2 s (3132 no topo) | 6000 em +2,2 s (3132 no topo) |
| T4C06 (B) | 6000 em t₀ (3132 no topo) | 6000 em t₀ | 6000 em t₀ | 6000 em t₀ (3132 no topo) |

Completam a janela: 0 de 11 (R26), 4 de 11 (só `ACOUSTIC`), 2 de 11 (só `BRACKET`), 6 de 11 (as duas).

Leitura:

- **`ACOUSTIC` é necessária e suficiente para as paradas 9623 da junção** (T3C04, T4C09, T4C05, e T4C01 depois de
  passar a recuperação). `BRACKET` não tem efeito sobre elas.
- **`BRACKET` é necessária para as paradas 9214 da recuperação com a rampa LINEAR** (T4C01, T3C11, T3C05). `ACOUSTIC`
  não tem efeito sobre elas.
- As duas opções são independentes: onde só uma atua, a trajetória com as duas é idêntica à da que atua.
- Nenhuma das duas remove o que vem depois: 8011 (`α > α_c`, T4C01, T4C05) e 3132 no topo (T3C05, T4C06).
- T3C05, classificado como família A na R27, **para no contorno do topo** 4 s depois de passar a recuperação
  (reversão na saída iniciada 1,3 s antes; 141 propostas 3132 na face 104 no último instante).

## 3. Junção com as variantes do fechamento (`BRACKET`+`ACOUSTIC`)

| fixture | BBN SMOOTH | BBN_SIN2 SMOOTH | B1984 SMOOTH | B1984 SMOOTH + descendente | B1984 VBHERM |
|---|---|---|---|---|---|
| T3C04 | completa | completa | completa | completa | completa |
| T4C09 | completa | completa | completa | completa | completa |
| T4C01 | 8011 em +17,6 s | 6000 em +18,1 s (Newton, α a 2 % de α_c) | **3623 na junção em +0,07 s** | **3623 na junção em +0,07 s** | completa |
| T3C05 | 6000 em +4,1 s (3132 no topo) | 6000 em +4,2 s (3132 no topo) | **3623 na junção em +0,2 s** | **3623 na junção em +0,2 s** | 6000 em +4,3 s (3132 no topo) |
| T3C08 | 6000 em +2,2 s (3132 no topo) | 6000 em +2,2 s (3132 no topo) | **3623 na junção em +0,07 s** | **3623 na junção em +0,07 s** | 6000 em +2,2 s (3132 no topo) |
| T3C03, T3C12, T3C06, T3C11 | completa | completa | completa | completa | completa |

Causa de cada parada (propostas rejeitadas no último instante): `evidence/ablation_stop_causes.csv`.

Décima primeira configuração, acrescentada depois de ler as dez primeiras: **V6 = `B1984` + `VBHERM` + regra
descendente**. Completa a janela nos 11 fixtures, inclusive os três em que `B1984/SMOOTH` falha na junção e os três que
param no topo. Isso **não** a qualifica: em todas as janelas o contorno do topo está fornecendo líquido ao domínio
(132,9 kg contra 116,9 kg da entrada do oleoduto, somando as 11 janelas — `TOP_BOUNDARY_QUALIFICATION.md` § 2.1), e a
junção trabalha 123 passos (T3C05) e 125 passos (T4C06) dentro da margem `½ j*` com `|G_l*|/ρ_l` até 0,30 m/s, isto é
84 % de `j*` = 0,355 m/s.

Refluxo de líquido pela junção nas janelas (coluna `configuration` = 7 — ponte líquida/selo — em todos os registros
da família B; conservação de massa ≤ 10⁻¹¹ kg em todas):

| fixture | variante | registros da junção com `G_l* < 0` | menor `G_l*` (kg m⁻² s⁻¹) | passos no evento 4 (margem ½ j*) |
|---|---|---|---|---|
| T3C04 | BBN (R27, SMOOTH) | 152 de 165 | −182,8 | 0 |
| T3C04 | B1984 SMOOTH / VBHERM | 146 de 159 | −177,1 | 6 |
| T3C04 | B1984 + descendente | 151 de 163 | −176,7 | 0 |
| T4C09 | BBN (R27, SMOOTH) | 131 de 164 | −211,2 | 12 |
| T4C09 | B1984 SMOOTH / VBHERM | 122 de 163 | −207,1 | 15 |
| T4C09 | B1984 + descendente | 119 de 161 | −202,4 | 22 |
| T3C03 | BBN (R27, SMOOTH) | 23 de 161 | −16,3 | 0 |
| T3C03 | B1984 SMOOTH / VBHERM | 22 de 160 | −22,3 | 0 |
| T4C06 | B1984 + descendente (única que avança) | 118 de 161 | −263,5 (`j` ≈ −0,264 m/s) | 125 |

Os contadores `seal_events`/`unseal_events` do `run_status.txt` são **acumulados desde o início da corrida original**
(vêm no arquivo de restart): nas janelas de T3C04 e T4C09 não há selo novo nem desfazimento (o selo já existe e o
líquido reflui por ele); um selo novo se forma nas janelas de T4C01, T3C11 e T3C05. **Nenhuma janela contém ruptura
ou recessão**; essa evidência continua sendo só a das corridas longas da R27.

- Com os ramos (BBN, `BBN_SIN2`) e com `B1984/VBHERM` a face resolve o refluxo de líquido com o selo formado, de
  forma conservativa, com qualquer transição.
- **Defeito novo, `B1984/SMOOTH`:** em T4C01, T3C05 e T3C08 a célula da base do riser (54, θ = 2,3°) está dentro do
  intervalo `[2,3; 3,5]` que o original prescreve para θ ≤ 30° (`Fr_j = 2,91` em T4C01 e `2,42` em T3C05, lidos no
  evento `FR_TRANSITION`). A face da junção falha (3623; 798, 189 e 71 propostas no último instante) logo após o
  reinício, com ou sem a regra descendente. `B1984/VBHERM` atravessa os mesmos estados.
  Causa não diagnosticada (candidatas: a curva integral da 2-onda em `t1s_curvez` com `dg/dj` variável; o salto de
  estado ao trocar o fechamento no reinício — ver limitação abaixo). `BBN/SMOOTH` e `BBN_SIN2/SMOOTH` usam o mesmo
  intervalo `[2,3; 3,5]` em θ ≤ 30° e passam por ele em T4C01 (23 e 22 passos no evento `FR_TRANSITION`) sem falha:
  o defeito é da combinação forma `B1984` (salto de `v_B` **para cima** em ângulo baixo, `J > 0`) com o peso `SMOOTH`.
- Limitação da comparação: os estados de partida foram gerados com BBN; ao reiniciar com `B1984` a velocidade
  recuperada na base muda no primeiro passo. A falha em +0,07 s pode ser um transiente do reinício e não uma
  propriedade da variante em corrida própria. Só uma corrida desde `t = 0` com `B1984/SMOOTH` decide; não foi feita.

## 4. O limite `λ₂ = 0` (estagnação do gás)

Para `g_α = g_p = 0`, `λ₂ = u_g + O(κ_l α (u_g − j)³)` (`HYPERBOLICITY_DERIVATION.md` § 4): na junção
(α ~ 10⁻⁷–10⁻⁵) a correção é nula até o arredondamento, e `λ₂ = 0` ⇔ `u_g = 0` ⇔ `j = j* = −Ud/C0`. Isto é um
**resultado derivado para este fechamento**, não uma identidade geral: (i) `u_g` é a velocidade da bolha longa de
Bendiksen aplicada a gás disperso com α → 0 (hipótese constitutiva); (ii) com fechamento dependente de α
(limite de gás de Shi) `λ₂ = ∂(α g)/∂α ≠ u_g`.

`j*` por variante (`evidence/scripts/jstar.py`, `evidence/junction/jstar_per_variant.csv`):

| local | BBN | BBN_SIN2 | B1984 (`ABS`) | B1984 + descendente |
|---|---|---|---|---|
| base do riser (θ = 2,334°, D = 52,54 mm) | −0,3765 m/s | −0,3786 | −0,3480 | −0,3552 |
| Bendiksen 1984, Tabela 1, D = 5,00 cm, θ = −5° | 0,3745 | 0,3787 | 0,3494 | 0,3571 |
| desvio contra 0,4184 m/s | −10,5 % | −9,5 % | −16,5 % | −14,6 % |

Sobre o valor experimental: **0,4184 m/s = 0,41/0,98 é a razão dos coeficientes ajustados** (`v0 = −0,41 ± 0,03 m/s`,
`C0 = 0,98 ± 0,02`) da reta `v_B = C0 v_L + v0`; não é uma medição direta da parada da bolha. A faixa a 1σ dos dois
coeficientes é 0,380–0,458 m/s. Nenhuma variante cai nela; a forma `B1984` fica **mais longe** (−15 a −16 %) que BBN
(−10 %), porque a regra descendente implementada usa a deriva ascendente `Ud` da Eq. 10 (0,350 m/s em 5°), enquanto o
`v0` medido em −5° é 0,41 m/s (a Fig. 7 do original mostra deriva maior em inclinação negativa pequena). A regra
`bendiksen_downflow='B1984'` reproduz `C0 = 0,98` mas **não** a deriva de inclinação negativa: é uma reprodução
parcial, e o limite `j*` que ela dá é 15 % conservador.

Consequência para as corridas: o evento 4 do monitor (margem `½ j*`) dispara mais com `B1984` (tabela do § 3); o
limite em si (`|j| → 0,35–0,38 m/s` na junção) não foi atingido em nenhuma janela (maior `|G_l*|/ρ_l` ≈ 0,21 m/s em
T4C09, 0,26 m/s em T4C06 e 0,30 m/s em T3C05 com a regra descendente — 74 % e 84 % de `j*` = 0,355 m/s).

## 5. Estrutura além do limite

- Banda, Herty & Ngnotchouye (2015): as condições de acoplamento em junção para o modelo de deriva (continuidade dos
  fluxos de massa por fase e do fluxo de quantidade de movimento) são bem postas **localmente, em região subsônica
  com sinal fixo de `λ₂`**; a troca de sinal de `λ₂` muda o número de ondas que saem de cada lado e exige outro
  conjunto de condições.
- Evje & Flåtten (2007), Remark 7: um autovalor que cruza zero numa descontinuidade estacionária (aqui a mudança de
  fechamento e de inclinação na junção) é ressonância — unicidade não garantida.
- A configuração H9 (gás arrastado para o oleoduto) continua **não implementada**: falta o fechamento de bolhas no
  traço descendente do oleoduto (R27 § 5). Bendiksen (1984) dá `C0 = 0,98` e `v0` para bolhas longas isoladas em
  −30° < θ < 0, não para bolhas dispersas.
- O mesmo cruzamento ocorre no **topo** (T4C06, T3C05, T3C08): ver `TOP_BOUNDARY_QUALIFICATION.md`. É um único limite
  estrutural do fechamento (`u_g = 0`), que aparece nas duas extremidades do riser.
- Os dois limites estão ligados: em T4C06 com `B1984/VBHERM` e `RESERVOIR` (α_res = 0,8) o topo passa a admitir a
  entrada, a coluna continua descendo e **0,36 s depois a junção recusa com 3621** (configuração de ondas violada,
  `λ₂(U_M) ≤ 0`; 105 propostas na face 53). É a única ocorrência de 3621 da rodada, e mostra que resolver o topo sem
  a configuração H9 só desloca a parada para a base.

## 6. Formação, ruptura e recessão do selo — estado da qualificação

| processo | evidência | situação |
|---|---|---|
| formação do selo | 1 por janela em T4C01, T3C11, T3C05 (todas as variantes que avançam); R27: 12–14 por corrida longa (só BBN) | resolvida com BBN; observada uma vez por variante |
| refluxo de líquido pela junção (`G_l* < 0`, `λ₂ > 0`) | 119–152 registros por janela; R27: prova de interseção transversal única | resolvida para BBN, `BBN_SIN2`, `B1984/VBHERM` |
| ruptura/desfazimento e recessão com `λ₂ > 0` | nenhuma nas janelas desta rodada; R27: 12–13 por corrida longa (só BBN) | resolvida com BBN; **não exercitada com as variantes** |
| recessão com gás entrando no oleoduto (`λ₂ < 0`) | nenhuma configuração | **limitação de modelo** |
| junção com a base do riser dentro do intervalo de transição | `B1984/SMOOTH`: 3623 | **falha** (não diagnosticada) |
| teste unitário da face com as variantes | `test_junction_seal_flux_scale` usa BBN | **não estendido** às variantes |

## 7. O que não foi feito

- Curvas de onda recalculadas simbolicamente para `dg/dj` variável (transição) — só o comportamento em corrida.
- Diagnóstico do 3623 de `B1984/SMOOTH`.
- Corridas longas por variante (contagem de selos e refluxos por ciclo): dependem da campanha, não iniciada.
