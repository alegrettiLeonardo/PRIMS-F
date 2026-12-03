# R27.8 — Seleção constitutiva pelas vazões do oleoduto: derivação e implementação

Modelo governante inalterado: drift-flux de Burr com duas equações de massa e a quantidade de movimento da mistura com
inércia temporal e convectiva. Nenhuma equação de conservação, tolerância ou padrão foi alterado. As opções novas são
opt-in; os padrões são bit a bit iguais.

## 1. O critério de Taitel–Dukler é um mapa em vazões

Taitel & Dukler (1976) e Barnea & Taitel formulam a transição estratificado → intermitente nas coordenadas do mapa
(u_ls, u_gs) para dado D, θ, ρ_l, ρ_g e μ. O nível de equilíbrio h_L/D é a solução da quantidade de movimento combinada
das duas fases **para essas vazões**. A instabilidade de Kelvin–Helmholtz (com a correção de Wallis–Dobson usada por
Taitel–Dukler) é avaliada nesse nível:

  u_g² ≥ (1 − h_L/D)² (ρ_l − ρ_g) g cos θ A_g / (ρ_g S_i)      (forma TAITEL_DUKLER, R16).

A sonda R16 aplica a mesma desigualdade ao candidato estratificado **do estado conservativo** U = (U1, U2, U3): o
nível vem do holdup de U, e as velocidades vêm do fechamento estratificado com o fluxo de mistura U3. As duas leituras
só coincidem quando o holdup de U é o holdup de equilíbrio estratificado das vazões que ele transporta.

## 2. Identidade para células estratificadas

O fechamento 1 é de equilíbrio local: dado (α, p, U3), ele fixa u_l e u_g pela quantidade de movimento de equilíbrio.
Para uma célula no fechamento 1, as vazões G_l = U1 u_l e G_g = U2 u_g resultam desse equilíbrio. Logo a raiz
α_s de

  G_l(α; p, U3) = G_l,   U(α) = ((1 − α) ρ_l(p), α ρ_g(p), G_l + G_g),   fechamento 1,

é o próprio α(U), quando a raiz é única. As duas bases dão a mesma decisão. Verificação numérica: 0 divergências em
6 423 passos de T3C02 ([BURR_TD_FEEDBACK_ROOT_CAUSE](BURR_TD_FEEDBACK_ROOT_CAUSE.md) §3).

## 3. Células em deriva: a base de estado é viesada

Para uma célula no fechamento de deriva k = 2 (Bendiksen), o holdup de U é o de deriva, u_g = C0 j + v_d. No oleoduto
de T3C02 (θ = −2°, baixas vazões), α_deriva ≈ 0,04–0,25 contra α_estratificado ≈ 0,56–0,63 para as mesmas vazões.
Reinterpretar α_deriva como nível estratificado dá h_L/D alto e área de gás pequena; com o mesmo G_g, u_g fica grande.
A margem passa a ser positiva (instável), com ou sem instabilidade física das vazões. Daí a multiplicidade:

- (U_estratificado, k = 1): estável pela base de estado, autoconsistente;
- (U_deriva, k = 2): instável pela base de estado, autoconsistente.

A seleção k = C(W(U, k)) depende do histórico, e a deriva é absorvente.

## 4. Regra `burr_probe_basis='FLOW_RATES'`

Para cada célula do oleoduto (ou a parte bifásica da célula da frente SUBCELL), com o fechamento k que ela usa:

1. G_l, G_g e p da célula sob k (`point_state` com k): as vazões que ela realmente transporta;
2. α_s: raiz de G_l(α) − G_l com o fechamento 1 à pressão p e fluxo de mistura G_l + G_g, por varredura de 24 pontos
   em (1e-4, 1 − 1e-7) e Illinois (regula falsi) até |Δα| ≤ 1e-14. Com várias raízes, toma-se a de maior α (camada de
   líquido mais fina, convenção de Taitel–Dukler para escoamento ascendente; no oleoduto descendente a raiz física é
   única). `nroots` é registrado;
3. margem de Taitel–Dukler no candidato α_s (mesma forma do critério, `burr_criterion`);
4. decisão: célula em k = 1 → decisão R16 inalterada (identidade do §2); célula em deriva → estratificado se o candidato
   existe e é estável (margem < 0, ou uma fase ausente), deriva caso contrário.

Propriedades:

- **sem histerese, contagem de passos ou tempo de permanência**: a decisão é função do estado aceito e do fechamento em
  uso, como na R16;
- **reversível**: uma célula em deriva volta ao estratificado assim que suas vazões são estratificadas-estáveis;
- **conservativa**: a troca ocorre com U fixo no início do passo (ou na reavaliação do estado convergido,
  `regime_max_updates`). Os fluxos de face são únicos, e a massa e a quantidade de movimento não são tocadas;
- **SUBCELL**: a célula da frente usa a parte bifásica U_S da reconstrução, nunca a média misturada;
- **custo**: só células em deriva resolvem a raiz (24 + ≤ 60 avaliações do fechamento estratificado).

Limitação explícita: as vazões G_l, G_g da célula vêm do fechamento em uso. Uma alternativa sem essa dependência (fluxos
de face do último passo aceito) não foi implementada, porque o diagnóstico não mostrou necessidade (§5).

## 5. Traço da junção

- `junction_trace_regime='ADJACENT_CELL'` (nome explícito de OFF): o traço do lado do oleoduto usa o fechamento da
  última célula do oleoduto (ou da parte bifásica da célula da frente), já decidido pela sonda acima. Não há sonda
  própria do traço, nem nova tentativa com outro fechamento.
- `BURR_TD` + `FLOW_RATES`: a sonda do traço usa as vazões G_l*, G_g* e p* da solução da junção.
- `CHARACTERISTIC`: o padrão de escoamento é transportado pela onda cinemática (de vazio) λ₂ do traço do lado do
  oleoduto, com o fechamento que o traço usa. λ₂ > 0: a onda entra na junção vinda do oleoduto, e o traço toma o regime
  da célula adjacente. λ₂ ≤ 0, ou espectro não real: o padrão é definido na junção, e o traço usa a própria decisão (base
  de vazões). O lado doador não é escolhido pelo sinal de j nem de uma velocidade de fase.

## 6. Contracorrente e refluxo

A margem é par em u_g, e o fechamento estratificado aceita velocidades com sinal; o candidato de vazões existe para G_l
de sinal oposto a G_g quando o equilíbrio estratificado tem raiz. Sem raiz (`nroots = 0`), a célula fica em deriva. A
validade experimental de Taitel–Dukler em contracorrente não está demonstrada (COUNTERCURRENT_APPLICABILITY = PARTIAL).

## 7. Implementação

`scr/module_simulate_pipe_riser.f90`: `stratified_rate_candidate`, ramo `FLOW_RATES` em `dynamic_regime_probe` e
`jt_probe`, modo `CHARACTERISTIC` em `jt_probe`, `write_flow_rate_audit` (`regime_flow_rates.csv`).
`scr/module_config.f90` e `scr/main.f90`: `burr_probe_basis` ('STATE' | 'FLOW_RATES'), `burr_probe_diagnostics`, e
`junction_trace_regime` com 'ADJACENT_CELL' e 'CHARACTERISTIC'.
