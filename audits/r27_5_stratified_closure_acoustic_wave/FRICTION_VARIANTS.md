# R27.5 — Variantes de atrito: C¹ e Churchill (1977)

(Consolida `FRICTION_C1_IMPLEMENTATION` e `CHURCHILL1977_APPLICABILITY`.)

## Decisão

**Nenhuma das duas foi implementada.** O teste discriminante de `T3C11_102165_ROOT_CAUSE.md` mostra que a falha de
102,165 s vinha da quadratura da curva acústica (linearização + detecção de cruzamentos de número ímpar), e que a curva
integral do mesmo campo **não atravessa** nenhum comutador de Reynolds naquele estado. Uma transição C¹ não mudaria
esse resultado; implementá-la seria uma alteração constitutiva sem necessidade demonstrada (regra da rodada: "selecionar
a solução mínima que trate o mecanismo causal"; "se o fechamento original puder ser preservado com uma correção
numérica fundamentada, priorizar essa alternativa").

A obstrução seguinte (102,404 s) é a perda de hiperbolicidade do fechamento estratificado sob compressão forte
(`STRATIFIED_CLOSURE_DERIVATION.md` §3), em regime turbulento nas duas fases (`Re − 2000` de 1,6e4 a 6,8e4 na
varredura, só `Re_l` chega a ~2000 no fim): também não é tratável por suavização da transição laminar–turbulenta.

## Registro para uso futuro (não verificado nas fontes originais)

* C¹ (Hermite cúbico) em 2000 ≤ Re ≤ 2300 entre `16/Re` e Chen (1979), casando valores e derivadas nos extremos:
  preserva os ramos fora da faixa; largura **fixa** pelos limites já usados (2000/2300), sem calibração.
* Churchill (1977), forma usualmente citada (Darcy): `f_D = 8[(8/Re)¹² + (A + B)^−1,5]^(1/12)`,
  `A = {2,457 ln[1/((7/Re)^0,9 + 0,27 ε/D)]}¹⁶`, `B = (37530/Re)¹⁶`; Fanning = `f_D/4`. **Não conferida** no artigo
  original (o PDF indicado não foi baixado nesta rodada). Correlação de tubo monofásico: aplicável, com ressalvas, às
  tensões de parede de cada fase com os diâmetros hidráulicos do modelo estratificado; **não** ao atrito interfacial.

`FRICTION_LEGACY = PRESERVED`; `FRICTION_C1 = NOT_RUN`; `FRICTION_CHURCHILL1977 = NOT_RUN`.
