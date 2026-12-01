# R27.3 — Recuperação primitiva e Jacobiano na forma fatorada (limite gasoso)

Escopo: célula do riser com fechamento drift-flux que possui limite gasoso (`SHI_PROFILE` sobre Bendiksen 1984, ou
`SHI2005`). Chave `gas_limit_recovery='FACTORED'` (padrão `'DIRECT'` = caminho da R27.2, bit a bit). Código:
`drift_q_si`, `shi_q_eval`, `shi2005_q` (`scr/module_closure_law.f90`); `factored_recovery` (`scr/module_find.f90`);
`factored_jacobian` em `DFduj` (`scr/module_jacobian.f90`). As equações de conservação e o termo de inércia não mudam:
só muda o conjunto de variáveis em que a MESMA relação de deslizamento é escrita.

## 1. Variáveis

Conservadas `U = (U₁, U₂, U₃) = (ρ_l e, ρ_g α, ρ_l e u_l + ρ_g α u_g)`, com `e = 1 − α` o holdup líquido. A pressão sai
da restrição de volume `U₁/ρ_l(p) + U₂/ρ_g(p) = 1` (inalterado). O ponto novo é que **`e = U₁/ρ_l` é calculado
diretamente da massa líquida**, com erro relativo de arredondamento, e nunca como `1 − α` (que carrega erro absoluto
~1e-16 e, portanto, erro relativo ilimitado quando `e → 0`).

## 2. Relação de deslizamento fatorada

A relação `u_g = C₀ j + U_d` com `j = e u_l + α u_g` equivale a

    u_g = j + e Q ,   u_l = j − α Q ,   Q ≡ u_g − u_l = [(C₀ − 1) j + U_d] / e .

Para um fechamento com limite gasoso, `(C₀ − 1)` e `U_d` têm o fator `e` (é o que define o limite `u_g → j`). Esse fator
é dividido **analiticamente**; `Q(j, e, ρ_l, ρ_g)` é finito e diferenciável em `e = 0`.

`SHI_PROFILE` (perfil de Shi 2005 sobre os parâmetros `C_d`, `U_d` de Bendiksen; `B = gas_limit_b`), com
`s = √(ρ_g/ρ_l)`:

| faixa | definição |
|---|---|
| `e < 1 − B` | `γ = 1 − e/(1 − B)`; `K_c = (C_d − 1)(1 + γ)/[(1 − B)(1 + (C_d − 1)γ²)]`; `K_t` idem com `C_0L`; `N = 1 − α K_t`; `q_t = α(1 + e K_t)`; `Φ = N/(q_t s + e N)` |
| `e ≥ 1 − B` | `K_c = (C_d − 1)/e`; `K_t = (C_l − 1)/e` |
| ambas | `Q = K_c j + U_d Φ` |

`SHI2005` fiel: `β = max(α, F_v α |j|/V_sgf)`; a janela `α < β_f < 1` em que `C₀` cai a 1 tem largura `e` — é
genuinamente íngreme, e as derivadas são obtidas por passo complexo (`shi_q_eval`).

Identidade verificada pelo teste: `e Q = g(j, α) − j`, com `g` a relação direta (erro ≤ 1e-13).

## 3. Recuperação: uma equação escalar em j

    H(j) = (U₁ + U₂) j − W Q(j) − U₃ = 0 ,   W = α e (ρ_l − ρ_g) ,
    dH/dj = ρ_m − W Q_j = ρ_l − α (ρ_l − ρ_g) g_j .

`dH/dj = ∂U₃/∂j` é a grandeza cuja positividade a R27.2 já usava como condição de unicidade e de hiperbolicidade: a
recuperação tem raiz única onde o modelo é hiperbólico. Newton salvaguardado por intervalo; parada em
`|H| ≤ 8 ε·escala` ou quando o passo de Newton cai abaixo da resolução de `j`. Em `e = 0`: `W = 0`, `j = U₃/U₂`,
`u_g = j`, `u_l = j − Q(j, 0)` (finito: é a velocidade do filme evanescente, o λ₂ do limite gasoso).

## 4. Jacobiano sem divisão por massa de fase

    de = dU₁/ρ_l − e dρ_l/ρ_l ,   dα = dU₂/ρ_g − α dρ_g/ρ_g ,
    dj = [ e₃ − j (e₁ + e₂) + Q dW + W (Q_e de + Q_ρl dρ_l + Q_ρg dρ_g) ] / (ρ_m − W Q_j) ,
    du_l = dj − Q dα − α dQ ,   du_g = dj + Q de + e dQ .

Nenhum termo divide por `U₁` ou por `U₂`; o único denominador é `ρ_m − W Q_j`, positivo no domínio hiperbólico
(status 2 se não for; status 14 num vinco declarado do fechamento). `e = 0` é um ponto ordinário: a primeira linha de
`∂F/∂U` é `(u_l, 0, 0)`.

## 5. Evidência

`tests/test_factored_gas_limit.f90` (38 705 verificações, 3 configurações): identidade `eQ = g − j`; derivadas contra
diferenças; `e = 0,9 … 1e-14` e `e = 0`; recuperação até `U₁ = 1e-300`, subnormal e 0; FACTORED = DIRECT com
`e|Δu_l|/escala ≤ 1,6e-14 / 2,8e-14 / 5,1e-16`; Jacobiano contra diferenças; espectro real e distinto nos estados do
teste. **Ressalva**: o teste usa uma adimensionalização consistente porém arbitrária (acústica lenta); as afirmações de
hiperbolicidade com as escalas físicas estão em `QUAD_JACOBIAN_QUALIFICATION.md` §3 (mapa de 3,24 milhões de estados).

## 6. Limitações

* Forma fatorada só para fechamentos com limite gasoso; BBN + `ABS` + limite gasoso segue bloqueado (raízes múltiplas).
* A janela íngreme de `SHI2005` não é suavizada (seria alteração constitutiva); o Newton da recuperação a atravessa
  por bissecção.
* O limite oposto (gás evanescente, `α → 0`) continua com os mecanismos da R18; não foi refatorado nesta rodada.
