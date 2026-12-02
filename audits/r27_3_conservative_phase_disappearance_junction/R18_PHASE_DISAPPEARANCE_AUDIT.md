# R27.3 — Auditoria dos mecanismos de desaparecimento de fase da R18 e da R27.2

A R18 resolveu o desaparecimento do **gás** (células de líquido do oleoduto selado e do riser abaixo da frente de
penetração). A R27.2 copiou parte desses mecanismos para o **líquido**. Esta auditoria separa o que é estruturalmente
correto do que apenas adiava a falha.

## Mecanismos da R18 (gás evanescente) — fonte: comentários de `scr/module_config.f90`

| chave | mecanismo | natureza | avaliação R27.3 |
|---|---|---|---|
| `gas_flux_positivity='LIMITED'` | fluxo de gás limitado à célula doadora `−βU₂ᴿ ≤ F₂ ≤ βU₂ᴸ` (combinação convexa Roe/upwind) | conservativo (fluxo único por face) | correto; é o análogo exato do `BOUND` do líquido |
| `newton_gas_update='EXPONENTIAL'` | `U₂ ← U₂ exp(λ dU₂/U₂)` | globalização (não altera a solução convergida) | correto enquanto o Jacobiano for regular em `U₂ → 0`; **não trata `U₂ = 0` exato** |
| `boundary_jacobian_u2='FORWARD'` | diferença unilateral do Jacobiano de contorno para `U₂ < 1e-12` | Jacobiano numérico | paliativo aceitável (derivada correta, passo admissível) |
| `gas_residual_scale` | escala do resíduo do gás | critério de parada | não altera o estado |
| `riser_front='HEAD'` | frente de penetração rastreada no riser | arquitetura | mantém a célula mista fora do esquema de Roe |
| `junction_h4_start='EXPAND'` | início da busca da raiz H4 com gás evanescente | busca de raiz | mesmas equações |

Por que a R18 funciona para o gás: no limite `α → 0` o fechamento de Bendiksen dá `u_g = C₀ j + U_d` finito e o
Jacobiano em `(α, u_l, u_g)` é regular (o denominador `1 − C₀α → 1`). O gás evanescente é um escalar passivo
transportado; nada divide por `U₂` de forma amplificadora, exceto nas diferenças do contorno (tratadas).

## Mecanismos da R27.2 (líquido evanescente) — commit `3b9d23d`, todos experimentais

| # | nome | equação | avaliação R27.3 |
|---|---|---|---|
| 1 | `newton_liquid_update='EXPONENTIAL'` | `U₁ ← U₁ exp(λ dU₁/U₁)` | **insuficiente**: divide `U₁` por e³⁰ por iteração em direção a subnormais enquanto o Jacobiano é singular; não trata `U₁ = 0` |
| 2 | `liquid_flux_positivity='LIMITED'` | `F₁` limitado à célula doadora, sem derivada do limitador | conceito correto, Jacobiano ausente |
| 3 | derivada unilateral do contorno em `U₁ → 0` (sem chave; bit 1 de `evanescent_liquid_ablation`) | diferença para MAIS líquido | paliativo; desnecessário na forma fatorada |
| 4 | recuperação de gás puro `α = 1 − U₁/ρ_l`, e `α = 1` quando arredonda (sem chave; bit 2) | forma reduzida | correto como caso limite, mas descontínuo em relação ao ramo bifásico |

Diferença essencial em relação ao gás: no limite `α → 1` o fechamento com limite gasoso tem `1 − C₀α → 0`
**por construção** (é o que faz `u_g → j`); o mesmo Jacobiano em `(α, u_l, u_g)` que é regular em `α → 0` é singular em
`α → 1`. Copiar os mecanismos da R18 não podia bastar: o defeito está na parametrização, não na globalização.

## Substituição na R27.3

| R27.2 | R27.3 | relação |
|---|---|---|
| 3 + 4 | `gas_limit_recovery='FACTORED'` | elimina a singularidade na origem; `e = 0` é ponto ordinário |
| 2 | `liquid_flux_positivity='BOUND'` | mesmo limite, com Jacobiano exato |
| 1 | `newton_liquid_update='ACTIVE_SET'` | Newton restrito ao domínio admissível `U₁ ≥ 0` |

Ablação individual e combinada: `CRITICAL_WINDOWS_ABLATION.csv` (G0 = quatro peças da R27.2; G1, G2, G3 = máscaras;
GE, GL, GEL = chaves isoladas; GF, GFE, GFA, GFB = forma fatorada com cada combinação). Janelas concluídas:

| rótulo | peças | concluídas |
|---|---|---|
| G0 | as quatro peças da R27.2 (caminho DIRECT) | 0/11 (todas 6000) |
| G1, G2, G3, GE, GL, GEL | subconjuntos da R27.2 (só T4C06) | 0/1 (6000, 3090 ou estagnação) |
| GF | forma fatorada sozinha | 0/11 (todas 6000: `U₁ = 0` com direção negativa) |
| GFE, GFA | fatorada + limitador `LIMITED` sem Jacobiano (± restrição ativa) | 0/1, 0/11 (estagnação do Newton ou 9621) |
| **GFB** | fatorada + `BOUND` (Jacobiano exato) + `ACTIVE_SET` | **6/11** |
| **GFR** | GFB + junção reversa | **10/11** |
| HFB | GFB com `SHI2005` | 0/1 (9625 em T4C06) |

Conclusão: nenhuma das quatro peças da R27.2 é suficiente, isoladamente ou em conjunto; a forma fatorada é necessária
mas não suficiente; o elemento decisivo adicional é o **Jacobiano exato do limite de célula doadora**. Mantidas: o
conceito das peças 1 e 2 (atualização exponencial, limite de fluxo) na forma `ACTIVE_SET`/`BOUND`; as peças 3 e 4
ficam inativas no caminho FACTORED (permanecem no caminho DIRECT para não alterar a R27.2).

## Pendência herdada

O lado do gás (R18) permanece com atualização exponencial e sem restrição ativa em `U₂ = 0`. Não houve falha atribuída
a isso nas janelas desta rodada; a simetrização (`ACTIVE_SET` para o gás) fica como item `NOT_RUN`.
