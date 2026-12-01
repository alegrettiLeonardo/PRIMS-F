# R27.4 — Causa da falha que exige H7R e a falha seguinte em T3C11

## 1. T3C05 (janela, t = 40,879 s) — causa da H7R (PROVEN)

Reconstrução (R27.3, `r273/runs/X_T3C05_GFR`, varredura de depuração `dbgrev2.py`):

| item | valor |
|---|---|
| último estado aceito | t = 40,8794 s (passo 675); frente do selo chegou à junção em 40,826 s (evento 4) |
| célula 51 (oleoduto, θ = −2°) | α = 0,875, j = +0,64 m/s, estratificado |
| célula 52 (base do riser) | α = 0,26, j = −1,43 m/s: o riser devolve líquido aerado |
| estágio G0 da face | `g₀ = F_g(U_L*) < 0` → ramo H7 (ponte) |
| H7 | resolve: `s = −0,627` adim. (frente entra no oleoduto), `λ₁(U_L1) < 0`, `λ₂(U_L1) > s`, `λ₃(U_M) > 0` |
| recusa (1621 → 9621) | **lado do riser**: `u_g(U_M) = −0,857 < 0` com `α_M = 0,397` |
| H4R (R27.3) | sem raiz: `g(0) = −F_g(U_M) < 0` (o par interno em z = 0 dá gás do riser subindo); para z ≥ 0,6, `F_g(U_L*)` do fechamento estratificado ≈ −0,1 contra `F_g(U_M)` ≈ +0,004; z ≤ 0,55 sem solução interna |

Topologia física: o líquido que cai do riser carrega gás para baixo (`j = −1,43 m/s` supera a deriva das bolhas);
o oleoduto junto à junção enche (ponte), mas o gás do riser chega à face e precisa entrar **na ponte**. A face selada
exige uma onda cinemática para dentro do riser — inexistente com `u_g(U_M) < 0` (`SEALED_FACE_CRITERION.md`); H4R
exige que o estado estratificado receba o gás — sem raiz. Falta a configuração com frente (ponte) **e** gás entrando:
H7R (`H7R_MATHEMATICAL_DERIVATION.md`).

Teste discriminante: com H7R (`junction_gas_reversal='MIRROR_H7R'`), mesma janela a partir do mesmo estado da R26:
**concluída** (34,70 → 64,70 s), 283 soluções H7R em 289 tentativas (6 falhas do Newton de seis incógnitas, absorvidas
por rejeição de passo), 9 selos / 8 rupturas, balanço de líquido 4,6e-12 kg, gás 1,3e-13 kg.

## 2. T3C11 desde t = 0 — a falha dos 102 s não era só H7R

| corrida | parada | configuração |
|---|---|---|
| R27.3 `Z_T3C11_GFR` | 9621 em 102,0595 s | H7 recusada pelo lado do riser (a mesma de T3C05) |
| R27.4 `Z_T3C11_H` (H7R) | **9623 em 102,1650 s** | 339 soluções H7R até lá; a parada passa a ser em **H4** (gás do oleoduto para o riser, `g₀ = +10,2`) |

H7R removeu a primeira causa; 0,1 s depois aparece outra, distinta.

## 3. A nova falha de T3C11 (H4, t = 102,165 s) — causa identificada (SUPPORTED)

Reconstrução a partir do `restart.dat` do último estado aceito, com depuração em cópias das fontes (`dbg4`–`dbg10`):

1. **g(z) = F_g(U_L*) − F_g(U_R*)**, com o problema interno resolvido a partir das pressões das células, é contínuo e
   muda de sinal entre z = 0,4643 (`g = +5,5e-4`) e z = 0,4651 (`g = −6,9e-4`); fora desse intervalo a inclinação é
   ~ −0,25 por unidade de z; dentro, ~ −1,5 (salto de 1,2e-3 em Δz = 8e-4).
2. Dentro do intervalo o Newton interno `(p_L*, p_M)` estaciona (resíduo escalado 2–4e-4; condicionamento da matriz
   interna ~1,6e4 contra ~30 fora). Retentativas em pontos internos do intervalo e o Newton completo de três incógnitas
   `(p_L*, z, p_M)` (implementados nesta rodada) também estacionam.
3. **Origem**: perturbando só `p_L*` em 2,2e-7 (adim.) o estado da curva da onda 1 do oleoduto salta:
   `U₃(U_L*)` 0,656818 → 0,654425 (−0,36 %), `F_g(U_L*)` 1,53e-3 → 3,14e-4, enquanto o incremento regular de `U₃`
   por passo é 3,6e-7 (`dU₃/dp` ≈ 1,6 antes, ≈ 1,1e4 através do comutador: razão ~7×10³).
   O lado do riser é suave. A curva acústica do oleoduto `U_L*(p)` (`t1s_curvep1`, opção `PIECEWISE`) atravessa um
   **comutador de regime do fechamento estratificado** (Fanning laminar/transição/turbulento em Re = 2000/2300 de cada
   fase, fator interfacial em Re_l = 2000/2200: fechamento só C⁰, campo `r₁/(∇p·r₁)` descontínuo); do outro lado o
   campo acústico é ~7×10³ vezes maior (`∇p·r₁` quase nulo): a curva fica praticamente vertical em p, e o sistema H4 não
   tem raiz representável em dupla precisão. O próprio código registra o problema desde a rodada de 24/11
   (comentário de `t1s_curvep1`).
4. O fechamento de recuperação do oleoduto tem **uma única raiz** nos dois lados (varredura de u_g em [−3, 3]): não é
   multiplicidade de raízes.

Hipótese física (não verificada): `∇p·r₁ → 0` indica perda local de caráter acústico do fechamento estratificado —
compatível com a fronteira de estabilidade da estratificação (transição estratificado → intermitente).

## 4. Classificação

| falha | classe | status |
|---|---|---|
| T3C05 / T3C11 a 102,06 s | configuração característica ausente (H7R) | **RESOLVIDA** (H7R) |
| T3C11 a 102,165 s | descontinuidade constitutiva (C⁰) do fechamento estratificado do oleoduto ao longo da curva acústica | **NÃO RESOLVIDA**: exigiria uma variante C¹ da transição de atrito ou do fator interfacial (alteração constitutiva do oleoduto, fora do escopo autorizado desta rodada) |

`H7R_ROOT_CAUSE = PROVEN`. `T3C05 = RESOLVED`. `T3C11_JUNCTION_FAILURE = UNRESOLVED` (deslocada de 102,06 para
102,165 s, com outra causa).
