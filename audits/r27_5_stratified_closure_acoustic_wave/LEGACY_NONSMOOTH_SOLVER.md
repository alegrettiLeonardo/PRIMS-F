# R27.5 — Tratamento numérico com o fechamento original (`FRICTION_LEGACY` preservado)

## Opção `junction_t1_acoustic_curve='INTEGRAL'` (`scr/module_simulate_pipe_riser.f90`, `t1s_curve_int`, `t1s_rk4p`)

Problema resolvido: o estado `U(p)` da onda acústica do oleoduto (família 1 na junção; família 3 não muda — o riser
continua com a linearização) é a **curva integral** de `dU/dp = r_fam(U)/(∇p·r_fam(U))`.

| item | `PIECEWISE` (R11–R27.4) | `INTEGRAL` (R27.5) |
|---|---|---|
| aproximação | uma reta na direção `r(U₀)`; se o **fim** da reta estiver do outro lado de um comutador, bissecção do cruzamento e campo do outro lado no resto | RK4 em M passos fixos de pressão (M = `junction_t1_acoustic_substeps` se > 1, senão 2; a primeira versão usava 4) |
| cruzamentos | só os de número **ímpar** entre início e fim são vistos | testados no fim e no meio de cada subpasso; cada cruzamento localizado por Illinois na fração do passo (critério: algum indicador mudou de sinal; componente re-escolhida a cada iteração; tolerância 8 ε da fração) |
| campo usado | `r(U₀)` em todo o caminho (e um segundo campo depois do cruzamento) | o campo local de cada lado em cada estágio |
| continuidade em p₁ | **não** (salto de 2,4e-3 em `U₃` em T3C11) | sim (M fixo; o ponto de cruzamento move-se continuamente; verificado em 161 pontos: razão máx/média de |ΔU| = 1,000) |
| erro no estado de T3C11 (Δp/p = 2 %) | 1,6e-2 e sinal errado de `u_g` | 3,4e-5 (M = 2, padrão); 2,5e-6 (M = 4) |
| custo por curva | ~3–4 avaliações do fechamento | 4 M avaliações de campo + indicadores; medido 0,42 ms por curva (M = 4); com M = 2 o fator global em T3C02 é 2,27× (`JUNCTION_PROFILING.md`) |

O fechamento constitutivo não muda (`FRICTION_LEGACY`): mesmas funções de atrito e as mesmas raízes; só a quadratura
da curva de ondas. Não há mudança de tolerância.

## Robustez adicional (necessária com a curva correta)

`face_fd_col`/`face_fd_ev`: o Jacobiano das faces reversas (H4R, H7R) por diferenças da solução completa passou a ter os
mesmos estênceis de recurso de `t1s_col` (unilateral de segunda ordem do lado resolúvel; h/4 e 4h). Motivo: com a curva
integral, em 102,169 s a amostra `U₁ − h` da face H4R não tinha solução e o passo parava com status 73 (Jacobiano
implícito ausente). Contador `reverse_face_jacobian_onesided_columns`.

**Correção de regressão (fim da rodada):** a primeira versão aplicava o recurso também à configuração da R27.4 e, por
avaliar a amostra `U − h` mesmo quando `U + h` já falhava, mudava uma proposta recusada da janela T3C05 (t = 41,454 s:
antes recusada pela face com 3623, depois aceita pela face e recusada por outro critério) e alguns contadores; os dados
da trajetória aceita ficaram idênticos. O recurso passou a ser ligado só pelas opções da R27.5
(`face_fd_fallback = INTEGRAL .or. MIXTURE`); sem elas, `face_fd_col` executa exatamente as chamadas da R27.4, na mesma
ordem. Ver `REGRESSION_REPORT.md`.

## Status

`LEGACY_NONSMOOTH_SOLVER = PARTIAL`: resolve o mecanismo de 102,165 s com a correlação original; a obstrução seguinte
(102,404 s) não é do comutador. "Newton semissuave" não foi implementado: não foi necessário (o problema não estava na
não diferenciabilidade da raiz, e sim na curva).
