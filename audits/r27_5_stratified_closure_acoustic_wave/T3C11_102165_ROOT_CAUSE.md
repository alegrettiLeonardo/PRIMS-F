# R27.5 — Causa da falha de T3C11 em t = 102,165 s

## 1. Replay

Estado: `restart.dat` do último passo aceito de `r274/runs/Z_T3C11_H` (t = 102,16496 s, passo 1704). Reprodução exata da
parada (9623, junção H4, problema interno `(p_L*, p_M)` sem passo amortecido admissível) com as fontes atuais. Todos os
números em unidades adimensionais do solver (escalas ω_P = 101 325 Pa, ω_ρ = 997,05 kg/m³; velocidades em ω_u).

Esclarecimento dos números da R27.4: "Δestado = 2,4e-3" é a variação de `U₃(U_L*)` (componente de quantidade de
movimento do estado do traço do oleoduto, adim.) quando `p_L*` muda de 2,2e-7 (adim.) — perturbação de diferenças finitas
do Newton completo de H4.

## 2. Teste discriminante (PROVEN)

Para o estado da célula 51 (`U = (0,30067, 1,8939e-3, 0,58499)`, `p₀ = 2,24047`, α = 0,699, `u_g` = −7,65) e
`p₁` na vizinhança da raiz, comparei o estado da curva da onda 1 calculado de três formas
(`dbg11`/`dbg14`/`dbg15`, depuração em cópias das fontes):

| método | `U₃(p₁ = 2,1965147)` | `u_g` | contínuo em p₁? |
|---|---|---|---|
| `PIECEWISE` (uma linearização em `r₁(U₀)` + troca de campo no primeiro comutador detectado) — o caminho da R27.4 | 0,65682 → **salto** para 0,65442 em Δp = 2,5e-7 | +0,825 → **+0,169** | **não** |
| integral RK4, 4000 passos (referência) | 0,646366 | **−1,5046** | sim |
| integral RK4, 1 / 2 / 4 / 8 / 16 / 64 passos | erro relativo 3,8e-4 / 3,4e-5 / 2,5e-6 / 1,7e-7 / 1,1e-8 / 4e-11 | — | sim |

Mecanismo:
1. **A linearização é grosseiramente imprecisa** para esta onda (Δp/p = 2 %, fechamento fortemente não linear): erro de
   1,6 % em `U₃` e **sinal errado** de `u_g` em relação à curva integral.
2. **A descontinuidade é do algoritmo**: no caminho reto, `u_g` passa por zero, `Re_g` tem um "V" e o indicador
   `Re_g − 2000` muda de sinal **duas vezes**. `PIECEWISE` só testa o sinal no início e no fim do caminho: com o fim
   ainda acima de 2000 (dois cruzamentos) nada é detectado; um pouco adiante o fim fica abaixo (um cruzamento) e o resto
   do caminho passa a usar o campo do outro lado — o resultado salta.
3. A curva integral verdadeira **não atravessa nenhum comutador** nessa faixa (`u_g` de −7,65 a −1,50) e é contínua:
   variação sucessiva |ΔU| constante = 2,717e-7 por passo de 2,5e-7 em p₁ ao longo de 161 pontos (razão máx/média 1,000).

Classificação das hipóteses da P1.2: **G (integração inadequada da curva acústica) — PROVEN**, com A (C⁰ do atrito) como
condição necessária do artefato mas não causa; B, C, D, E, F, H — **REFUTED** para este estado (raiz única do
fechamento em `u_g`, campo regular, solução existe na curva integral).

## 3. Correção (mantém a correlação original)

`junction_t1_acoustic_curve='INTEGRAL'` (opt-in): curva integral do campo acústico por RK4 em M passos fixos de pressão
(M = 2 por padrão — erro 3,4e-5 no estado de T3C11; a verificação de continuidade do §2 usou M = 4; as janelas e as
corridas finais usam o padrão; contínua em p₁ para M fixo), com localização de cada cruzamento de comutador (Illinois na fração do passo) e o
campo de cada lado na sua parte. Só no fechamento estratificado (onde `PIECEWISE` atuava). Ver
`LEGACY_NONSMOOTH_SOLVER.md`.

Resultado no replay: a parada de **102,165 s é atravessada** (passos aceitos até 102,404 s).

## 4. A obstrução seguinte (102,404 s)

Com a curva correta, a junção encontra um estado violento: gás do oleoduto escoando para montante (`u_g` = −6,49) e o
riser despejando mistura para baixo (`u_l` = −8,15, `u_g` = −7,05 adim.). `g₀ = F_g(U_L*) < 0` em todo z (nenhuma raiz
H4; ramo H7) e o problema interno exige uma onda 1 de **compressão forte** no oleoduto (`p_L*` ≈ 2,89 contra `p` = 2,22,
+30 %). Ao longo dessa onda o fechamento estratificado devolve código −7 (espectro complexo — perda de hiperbolicidade do
modelo estratificado; ver o resultado da varredura em `ACOUSTIC_WAVE_QUAD_AUDIT.md`). O Newton do passo fica em
propostas recusadas pela face (3623) e o passo não avança.

## 5. Status

`T3C11_ROOT_CAUSE = PROVEN` (102,165 s). `T3C11_102165_FAILURE = RESOLVED`. `T3C11_FULL_TRANSIENT = FAIL` (nova
obstrução em 102,404 s, de outra natureza: limite de validade/hiperbolicidade do fechamento estratificado sob
compressão forte).
