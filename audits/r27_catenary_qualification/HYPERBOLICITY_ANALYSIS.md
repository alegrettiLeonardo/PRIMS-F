# Hiperbolicidade e velocidades características (P2.4)

## Sistema

Mistura com deriva (riser, Bendiksen) nas variáveis conservativas (U₁, U₂, U₃), EOS do líquido linear (c_l = 1498 m/s),
gás isotérmico; jacobiano do fluxo A = ∂F/∂U. Oleoduto estratificado (Burr). Fonte: análise R26 (`p1/hyperbolicity.json`,
40 dígitos, diferenças centrais de 4ª ordem), reaproveitada; a R27 não mudou o fechamento nem os fluxos.

## Resultados (R26, mantidos)

| Item | STEP (impresso) | LINEAR (código dos autores) |
|---|---|---|
| estados com recuperação (θ ∈ {10, 45, 75}°, α ∈ {0,05…0,8}, Fr ∈ {3,30; 3,497; 3,500; 3,503; 3,70}) | 60 / 75 | 75 / 75 |
| autovalores reais e distintos | 60 / 60 | 75 / 75 |
| Fr = 3,500 | sem recuperação (15/15) | única |
| velocidades acústicas na faixa | — | reduzidas até ~15× (α = 0,8, θ = 75°: ±5–6 contra ±82–85 m/s fora) |
| onda de vazio | ≈ u_g | ≈ u_g |

- **Sistema contínuo**: hiperbólico em todos os estados recuperáveis testados; com STEP, a perda não é de
  hiperbolicidade e sim de **existência** da recuperação (lacuna de U₃ sem raiz em Fr = 3,5).
- **Coalescência / complexos**: nenhum autovalor complexo nem coalescência nos 135 estados; a redução das velocidades
  acústicas dentro da faixa LINEAR é o efeito mais próximo (a derivada íngreme de C₀ e U_d em j), local e sem dado físico.
- **α → α_c** (forma de bolha longa, α_c = 1/C₀): a recuperação fica quase singular (determinante 1 − C₀α → 0). Nos
  estados de falha da família A com α = 0,833–0,836 ≥ 1/1,2, a inclinação do resíduo fora da faixa cai a ~4·10⁻⁵ (R27,
  `FAMILY_A_BENDIKSEN.md` § 2). A análise espectral abaixo mostra que **acima de α_c o sistema deixa de ser hiperbólico**.
- **Discretização × contínuo**: as falhas das famílias A e B da R26 não vêm de perda de hiperbolicidade do contínuo:
  A = critério de parada da recuperação (R27, PROVEN); B = critério de parada da face da junção (R27, PROVEN). A
  admissibilidade da junção (λ₂ > 0 no traço do riser) é uma condição de contagem de características da configuração,
  não de hiperbolicidade (`JUNCTION_WAVE_CURVES.md` § 4).

## Regiões de perda de hiperbolicidade — NOVO (R27): α > α_c = 1/C₀

Mesma formulação e aritmética da R26 (40 dígitos, `r27_hyperbolicity_ac.py`, evidência `p2/hyperbolicity_alpha_c.json`),
estendida através do vazio crítico da forma de bolha longa: θ ∈ {10, 45, 75}°, Fr_j ∈ {3,3 (ramo baixo); 3,7; 4,5 (ramo
alto)}, α de 0,70 a 0,95 (13 valores), 117 estados, todos com recuperação conservativa:

| α/α_c | autovalores |
|---|---|
| ≤ 0,96 | reais e distintos: λ ≈ u − c_m, u_g, u + c_m com c_m ≈ 45–85 m/s |
| 0,98–1,000 | reais, mas c_m cresce sem limite: ±127, ±207, ±312 m/s (α_c exato) |
| ≥ 1,003 (primeiro ponto acima) | **par complexo**: \|Im λ\| = 1190 m/s logo acima de α_c, 44–60 m/s em α = 0,90–0,95; a parte real cai para ≈ u_l < 0 |

Primeiro α/α_c não hiperbólico por (θ, Fr): 1,0032 em todos os pares do ramo alto; 1,0037–1,0222 no ramo baixo (onde o
ponto amostrado acima de α_c está mais longe). **64 de 117 hiperbólicos, exatamente os com α < α_c.**

Mecanismo: a recuperação H(j) = ρ_l j − α(ρ_l − ρ_g)(C₀ j + V_gj) − U₃ tem H'(j) = ρ_l − α(ρ_l − ρ_g)C₀, que se anula em
α ≈ 1/C₀; ∂j/∂U₃ = 1/H' diverge (velocidades acústicas → ∞) e muda de sinal acima de α_c, e o par acústico torna-se
complexo — o sistema deixa de ser hiperbólico (problema de Cauchy mal posto). Acima de α_c a forma de bolha longa dá
u_l < 0 com u_g > 0 (filme descendente obrigatório), fora da validade da correlação de golfadas.

Consequência numérica observada (R27): T4C01 e T4C05 com `BRACKET` param com **8011** = `prepare_dissipation` →
`roe_eigenstructure` status 11 (**autovalores complexos da matriz de Roe**) logo depois do evento de domínio
α > α_c − 0,02. É **LOSS_OF_HYPERBOLICITY do sistema contínuo**, não um defeito da discretização: nenhum esquema
hiperbólico pode avançar o estado ali. Classificação: **MODEL_LIMITATION** (fechamento de bolha longa fora da validade);
o monitor de domínio (evento 3, STOP) recusa o estado antes.

Não verificado: oleoduto estratificado com número de Froude densimétrico próximo do limite de Kelvin–Helmholtz (o PRIMS-F
usa o fechamento estratificado de Burr sem o termo de nível; a R27 não reabriu esta questão).
