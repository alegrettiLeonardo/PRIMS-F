# R27.3 — Junção oleoduto–riser com λ₂ ≤ 0 no traço do riser

Chave: `junction_gas_reversal='MIRROR_SLUG'` (padrão `'OFF'`; exige `gas_limit_recovery='FACTORED'`, transmissão T1, selo
e frente SUBCELL). Commit `79a4ca6`. Experimental, não promovida.

## 1. Evidência anterior

R27.2: o estado 3621 (junção com λ₂ ≤ 0 na base do riser) "continua sem configuração". Com o topo exposto ao gás e o
esvaziamento resolvido (P1), 4 das 10 janelas passam a parar aqui (T3C05 9621; T4C01, T3C11, T3C08 6000 via 3621 nas
propostas do Newton): sem líquido entrando pelo topo, a coluna aerada cai mais do que na R26.

## 2. Estrutura característica

Estados: `U_L` (oleoduto), `U_R` (riser). Ondas: 1 (acústica, esquerda), 2 (cinemática, velocidade do gás/vazio),
3 (acústica, direita). `U_M` = estado do riser depois da onda 3 a partir de `U_R`.

| configuração | lado do oleoduto | lado do riser | condição de admissibilidade | status antes |
|---|---|---|---|---|
| H4 (gás oleoduto → riser) | onda 1 | ondas 2 e 3 | λ₁ < 0 < λ₂ em `U_L*`; λ₂, λ₃ > 0 no riser | existente |
| selada (H7 ponte, selo móvel, frente no oleoduto) | onda 1 (+ frente) | onda cinemática `0 → α_M`, onda 3 | **legado**: λ₂(`U_M`) > 0 | 1621/3621/9621 quando λ₂(`U_M`) ≤ 0 |
| H4R (gás riser → oleoduto) | onda 1 e onda 2 (para a esquerda) | onda 3 | λ₁, λ₂ ≤ 0 em `U_L*`; λ₃ > 0 em `U_M`; `F_g < 0` | inexistente |

## 3. Derivação

**(a) Face selada.** O traço do riser tem α = 0 e liga-se a `U_M` por uma onda cinemática. Para um fluxo de gás
`f(α) = α u_g(α; j)` côncavo em α, a onda `0 → α_M` é um **choque** de velocidade `f(α_M)/α_M = u_g(U_M)`, não uma
característica de velocidade λ₂(`U_M`) = f′(α_M). A face selada é admissível enquanto `u_g(U_M) ≥ 0`. Para um
fechamento linear em α (Bendiksen puro) as duas condições coincidem; com o limite gasoso (côncavo) existe a faixa
`λ₂(U_M) ≤ 0 < u_g(U_M)` que o teste legado recusava sem motivo físico (`seal_riser_ok`; contador *gap seals*).

**(b) `u_g(U_M) < 0`.** O gás do traço do riser move-se para a junção; fluxo de gás nulo na face acumularia gás num
ponto: bloquear é mal posto. A solução é a transmissão reversa, espelho de H4: traço do riser `U_M` (só a onda 3),
lado do oleoduto com a onda 1 e uma onda cinemática para a esquerda até `α_L* = z²`:

    F(U_L*(p_L*, z)) = F(U_M(p_M))   — três condições, incógnitas (p_L*, z, p_M).

Resolvida como sistema interno `(p_L*, p_M)` a `z` fixo e raiz delimitada de `g(z) = F_g(U_L*) − F_g(U_M)`
(`t1s_reverse`, `rev_solve`; Jacobiano por diferenças centrais da solução completa).

**(c) Três regimes em `j`** (j é contínuo através das ondas cinemáticas; valores para a base do riser da bancada):
`j > +0,38 m/s` gás oleoduto → riser (H4); `−0,355 < j < +0,38 m/s` selada; `j < −0,355 m/s` reversa (H4R). "Ambos os
gases em direção à junção" não ocorre porque `j` é único na junção.

**(d) Fechamento para gás entrando no oleoduto.** A região líquida do oleoduto (atrás da frente) recebe bolhas que
sobem contra o líquido que desce: é o problema de Bendiksen (1984) visto de cabeça para baixo. `BENDIKSEN_MIRROR`:
`u_g = −g(−j; |θ|)`, `Q = −Q(−j, e; |θ|)`, dentro da faixa medida (−30° … 90°, ambos os sentidos). Nenhum parâmetro
novo.

O que **não** foi feito: `j*` não é deslocado, o refluxo não é impedido, nenhum piso. O fluxo transmitido é a solução
de Riemann da configuração declarada e é único por face (conservativo por construção).

## 4. Teste discriminante e resultados

Fixtures com topo gasoso, forma fatorada, com e sem a chave (rótulos GFB e GFR de `CRITICAL_WINDOWS_ABLATION.csv`):

| janela | GFB (só P1) | GFR (P1 + junção) | soluções reversas / *gap seals* |
|---|---|---|---|
| T4C06, T4C05, T3C04, T4C09, T3C12, T3C03 | concluída | concluída (idêntica quando o contador é 0) | ver CSV |
| T4C01 | 6000 em +6,2 s | **concluída** | 70 / 0 |
| T3C11 | 6000 em +6,4 s | **concluída** | 22 / 0 |
| T3C08 | 6000 em +5,9 s | **concluída** | 34 / 0 |
| T3C06 (11ª) | 9621 em +10,3 s | **concluída** | 193 / 0 |
| T3C05 | 9621 em +6,18 s | **9621 no mesmo instante** | 0 / 0 |

`CRITICAL_WINDOWS_GAS_TOP = 9/10` (10/11 contando T3C06).

Desde t = 0: T4C06 usa 169 soluções reversas e conclui 600 s; **T3C11 para em 9621 em t = 102,06 s** (mesma classe
de T3C05, depois de 11 soluções reversas). O contador de *gap seals* (faixa `λ₂(U_M) ≤ 0 < u_g(U_M)`) foi 0 em todas as
corridas: a transição exata λ₂ = 0 não foi exercitada isoladamente.

## 5. T3C05: configuração que falta (causa identificada, não resolvida)

Estado no último passo aceito (t = 40,879 s): a frente do selo acabou de chegar à junção (evento 4 em t = 40,826 s); o
oleoduto está **estratificado** (α = 0,875, j = +0,64 m/s) e o riser devolve líquido (α = 0,26, j = −1,43 m/s).

| tentativa | resultado medido |
|---|---|
| H7 (ponte líquida, frente recuando a `s = u_g` do oleoduto) | resolve, mas `u_g(U_M) = −0,857` (adim.) < 0 com `α_M = 0,397`: o gás do riser desce para a face selada → inadmissível |
| H4R com o fechamento estratificado no traço do oleoduto | sem raiz: para `z ∈ [0,60; 0,95]`, `F_g(U_L*) ∈ [−0,14; −0,08]` enquanto `F_g(U_M) ∈ [+0,003; +0,005]`; para `z ≤ 0,55` o sistema interno não tem solução (1623) |

O que a física pede é a combinação das duas: uma **frente** (choque) entre o estado estratificado e uma região de
golfada com bolhas (fechamento espelhado) que recebe o gás do riser — seis incógnitas (`p_L1`, `s`, `U_L*` (3), `p_M`),
seis equações (três de Rankine–Hugoniot na frente, três de continuidade de fluxo na junção). A arquitetura atual não a
representa porque a região atrás da frente é monofásica por construção (ver
`SINGLE_VS_MULTIPLE_FRONT_ARCHITECTURE.md`). Não implementado nesta rodada: `ERROR_3621 = PARTIAL`.

## 6. Limitações

* Fluxo reverso aceito quando o estado esquerdo é bifásico ou é a parte líquida da célula que contém a frente; células
  de golfada entre a frente e a junção não recebem gás (estratégia C não implementada).
* Jacobiano da face reversa por diferenças da solução completa (custo: 12 soluções por face ativa).
* Sem teste unitário dedicado da configuração 9 (qualificação só nas janelas): `NOT_RUN`.
