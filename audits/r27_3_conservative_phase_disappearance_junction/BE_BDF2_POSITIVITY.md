# R27.3 — Positividade da massa líquida: Euler implícito e BDF2

## 1. Euler implícito com fluxo limitado à célula doadora (derivação)

Balanço de massa líquida da célula `i` (largura `Δs`, sem fonte de massa):

    U₁ᵢⁿ⁺¹ = U₁ᵢⁿ − (Δt/Δs) (F₁,ᵢ₊½ − F₁,ᵢ₋½) ,   fluxos avaliados em n+1 .

`liquid_flux_positivity='BOUND'`: em cada face, `F₁ ∈ [−β U₁ᴿ, β U₁ᴸ]`, com `β ≥ 0` o raio espectral da face
(`liqpos_jac` devolve o fluxo limitado **e** sua derivada exata em relação aos dois estados). Escrevendo o fluxo que
sai de `i` pela direita como `θ⁺ β⁺ U₁ᵢ` com `θ⁺ ∈ [0,1]` e o que sai pela esquerda como `θ⁻ β⁻ U₁ᵢ`, e os que entram
como `G⁺, G⁻ ≥ 0` (proporcionais às massas vizinhas):

    U₁ᵢⁿ⁺¹ [1 + (Δt/Δs)(θ⁺β⁺ + θ⁻β⁻)] = U₁ᵢⁿ + (Δt/Δs)(G⁺ + G⁻) ≥ 0 .

Logo `U₁ᵢⁿ⁺¹ ≥ 0` **para qualquer Δt**, sem piso e sem recorte: é a propriedade de matriz M do *upwind* implícito
(mesmo argumento do Lema B.1 de Gastaldo, Herbin & Latché 2010, aqui aplicado ao fluxo limitado do PRIMS-F). O limite
é um fluxo único por face → conservação de massa preservada bit a bit no balanço.

Condição para o argumento valer no solver: a **solução convergida** do sistema não linear satisfaz o limite; durante as
iterações de Newton o iterado pode sair do domínio. Por isso:

* `newton_liquid_update='ACTIVE_SET'`: massa líquida decrescente é atualizada na forma exponencial (positiva para
  qualquer passo); uma célula em `U₁ = 0` cuja direção pede menos permanece em 0 (restrição ativa), e sai da restrição
  quando a direção volta a ser positiva. O ponto fixo é o mesmo do Newton sem restrição.
* O Jacobiano do limitador é exato: sem ele (R27.2, `LIMITED`), o Newton perdia a convergência quadrática exatamente
  quando o limite ficava ativo.

## 2. Evidência (Euler implícito, janelas com topo gasoso, rótulos GFB/GFR)

`CRITICAL_WINDOWS_ABLATION.csv`: em todas as janelas concluídas, o mínimo do holdup do riser nas saídas é **0 exato**
(10 a 28 células do riser passam abaixo de 1e-10; 1 a 13 delas voltam a encher acima de 1e-3 na mesma janela);
`top_liquid_inflow_kg = 0`; balanço de massa líquida ≤ 1e-10 kg. Avaliações de face com o limite ativo: 2e4 a 2,6e5
por janela. `newton_liquid_zero_bound_holds = 0` nas janelas GFB/GFR: com o limite de fluxo e seu Jacobiano exato, a
direção de Newton em `U₁ = 0` não chegou a ser negativa; a restrição ativa permanece como salvaguarda. Onde ela atua
(se atua) aparece na coluna `newton_liquid_zero_bound_holds` do rótulo GFA (limitador sem Jacobiano). Não há teste
unitário dedicado da restrição ativa: cobertura **PARTIAL**.

## 3. BDF2

`U₁ⁿ⁺¹ = (4/3)U₁ⁿ − (1/3)U₁ⁿ⁻¹ − (2/3)(Δt/Δs) ΔF₁ⁿ⁺¹`. O termo `(4/3)U₁ⁿ − (1/3)U₁ⁿ⁻¹` é negativo quando
`U₁ⁿ < U₁ⁿ⁻¹/4`, isto é, exatamente numa célula que esvazia depressa: **BDF2 não é incondicionalmente positivo**, com
qualquer limitador de fluxo. A redução consistente de ordem durante o evento é o tratamento autorizado e já existe
(R21/R22): reinício em Euler implícito quando a história torna o passo inadmissível
(`bdf2_positivity_restarts`, `bdf2_remap_history='RESTART'`).

Evidência: rótulo `GFR2` de `CRITICAL_WINDOWS_ABLATION.csv` (configuração completa + `time_scheme='BDF2'
bdf2_remap_history='RESTART'`) — ver `MUSCL_POSITIVITY.md` §3 para a tabela conjunta e o status.

## 4. Status

`BE_POSITIVITY = PASS` (demonstração + janelas). `BDF2_POSITIVITY`: ver tabela final (depende das corridas GFR2).
