# R27.6 — Mapa do domínio de hiperbolicidade do fechamento estratificado

Ferramenta: `r276_stratified_hyperbolicity.py map` e `r276_band_scan.py` (diagnóstico independente, 40/30 dígitos).
Dados: `evidence/p1/map_*.tsv.gz`, `band_*.tsv.gz`, `band11.txt`, `band05.txt`. Figuras: `plots/hyperbolicity_map_T3C11.png`,
`plots/hyperbolicity_map_T3C05.png`.

## 1. Mapa (α, u_g) a pressão fixa

Grade α = 0,05…0,95 (46 valores) × u_g = −50…10 (adim., 49 valores); u_l obtido de R = 0 por varredura em [−200, 200] com
todas as raízes. Pressão = a da célula 53 aceita (os nomes de arquivo `p245`/`p200` são históricos; a pressão real está no
cabeçalho):

| caso | p (adim.) | estados | hiperbólicos | estratificado (IKH > 0, VKH > 0) | ondas de rolo (VKH < 0, h_L/D < 0,5) | golfada VKH (VKH < 0, h_L/D > 0,5) | não estratificado (IKH ≤ 0) |
|---|---|---|---|---|---|---|---|
| T3C11 (A2, célula 53) | 2,2307 | 2254 | **2254** | 456 | 403 | 165 | 1230 |
| T3C05 (X_IM, célula 53) | 1,9096 | 2254 | **2254** | 697 | 484 | 177 | 896 |

Classificação física pelo critério combinado de Barnea (1991a), conforme resumido em Barnea & Taitel (1992), p. 828 (ver
`INTERFACIAL_STABILITY_AUDIT.md`). **Nenhum** ponto do mapa é não hiperbólico: a perda de hiperbolicidade não é uma
propriedade de regiões extensas de (α, u_g) a pressão fixa, nem coincide com a fronteira IKH.

## 2. Varredura em Re_l (onde está a perda)

Para 18 valores de α, ambos os sinais de u_l, todas as raízes u_g de R = 0, nas pressões das células:

| Re_l | 1000 | 1900 | 1990 | 2001 | 2050 | 2100 | 2150 | 2199 | 2201 | 2250 | 2290 | 2310 | 3000 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| não hiperbólicos / 18 (T3C11, cada sinal) | 0 | 0 | 0 | 16 | 17 | 17 | 17 | 17 | 0 | 0 | 0 | 0 | 0 |
| não hiperbólicos / 18 (T3C05, cada sinal) | 0 | 0 | 0 | 17 | 17 | 17 | 17 | 16–17 | 0 | 0 | 0 | 0 | 0 |
| dos quais IKH > 0 e X_TD < 1 (fisicamente estratificados) | 0 | 0 | 0 | 2 | 2 | 2 | 2 | 1–2 | 0 | 0 | 0 | 0 | 0 |

Conclusões (PROVEN, dentro da grade):

1. O domínio não hiperbólico do fechamento é, nos estados examinados, **exatamente** a faixa 2000 < Re_l < 2200 da
   velocidade interfacial (u_i = f(Re_l)·u_l, f linear de 1,8 a 1,0), onde ∂u_i/∂u_l = f − 0,004 Re_l ≈ −6,2…−7,0.
2. A faixa de atrito de parede 2000–2300 (C⁰ em Re_l e Re_g) **não** produz perda (Re_l = 2201…2290 hiperbólicos).
3. Dentro da faixa, a perda atinge também estados **fisicamente estratificados** (IKH > 0, X_TD < 1): não é, portanto,
   um indicador de transição de regime — é uma propriedade da interpolação constitutiva.
4. Fora da faixa, inclusive em estados com u_l < 0 (contracorrente) e IKH < 0, o sistema é hiperbólico.

## 3. Ao longo das curvas da onda 1 (junção)

| ponto de partida | primeira perda | Re_l | classe física no ponto | com ramos de Re congelados |
|---|---|---|---|---|
| T3C11 aceito | p = 2,5302 | 2000,000 | não estratificado (IKH −0,023, X_TD 1,91) | hiperbólico até p = 3,03 |
| T3C11 iterado | p = 2,4717 | 2200,000 | não estratificado (IKH −0,034, X_TD 2,03) | hiperbólico até p = 3,03 |
| T3C05 aceito | p = 2,0473 | 2200,000 | estratificado (IKH +0,031, X_TD 0,68) | hiperbólico em Δp = 0,3 |
| T3C05 iterado | p = 2,0354 | 1950 → 2607 (estágio na faixa) | estratificado (IKH +0,027, X_TD 0,89) | hiperbólico em Δp = 0,3 |
| T3C05/BDF2 aceito | p = 2,0427 | 2200,000 | — | — |

Status: `HYPERBOLICITY_DOMAIN_MAP = PASS` (mapa, varredura e curvas concordam; domínio não hiperbólico = faixa de
transição da velocidade interfacial).
