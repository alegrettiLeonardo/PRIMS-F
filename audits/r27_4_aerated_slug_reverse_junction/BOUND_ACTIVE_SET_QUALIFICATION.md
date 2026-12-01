# R27.4 — `BOUND` e `ACTIVE_SET`: equações discretas preservadas?

## 1. `liquid_flux_positivity='BOUND'`

**Fluxo único.** O limite é aplicado dentro de `face_pair`, que devolve um único fluxo `F₁` por face; a mesma face
entra com `+F₁` no resíduo da célula esquerda e `−F₁` no da direita (montagem inalterada). Conservação discreta exata
(os balanços globais das janelas fecham em ≤ 1e-10 kg, `run_status.txt`).

**Positividade da célula, não da face isolada.** Cada face tem um só sinal de fluxo; para a célula `i`, as faces de
saída (no máximo duas) têm `0 ≤ F_out ≤ β Ū₁,ᵢ` (média da célula; nas faces MUSCL desde `5cd1396`), portanto
`F_out = θ β Ū₁,ᵢ` com `θ ∈ [0, 1]`, e as de entrada contribuem com `|F_in| ≥ 0`. Com Euler implícito:

    Ū₁,ᵢⁿ⁺¹ [1 + (Δt/Δs) Σ_out θ β] = Ū₁,ᵢⁿ + (Δt/Δs) Σ_in |F_in| ≥ 0 ,

para qualquer Δt e qualquer número de faces de saída — a soma das saídas é proporcional à própria massa da célula no
nível n+1. A fonte não tem termo de massa. Vale para o **estado convergido**; durante o Newton, ver §2.

**Equilíbrio hidrostático.** Em repouso `F₁ = 0` em todas as faces: o limite não atua (só substitui o fluxo de Roe
quando este excede o limite) — o estado hidrostático do esquema não muda.

**Consistência.** Com `U₁` longe de zero o limite é inativo (fluxo de Roe intacto): consistência espacial e temporal do
esquema original. Ativo, o fluxo é o da célula doadora (primeira ordem local), como qualquer limitador de positividade.

**Jacobiano.** Inativo: o de Roe. Ativo: `∂F₁/∂U₁,doadora = ±β`, nada mais (`β` congelado na dissipação defasada). Nos
pontos de ativação o Jacobiano é o de um ramo (derivada lateral, elemento do Jacobiano generalizado); o Newton com busca
de linha tolera a troca de ramo. Diferenças centrais **através** da ativação não são usadas como referência (P3.6).

## 2. `newton_liquid_update='ACTIVE_SET'`

O conjunto ativo atua **só na atualização do iterado** (`liquid_exp_update`): massa líquida decrescente atualizada na
forma exponencial (positiva para qualquer passo, mesma variação de primeira ordem); célula com `U₁ = 0` exato e direção
negativa permanece em 0 nessa iteração. O resíduo usado na busca de linha e no teste de convergência é o **resíduo
completo de todas as células** (montagem sem alteração, nenhuma equação substituída). Consequências:

* não cria nem remove massa — a massa só muda pelos fluxos das equações discretas no estado aceito;
* não aceita estado com resíduo da célula restrita acima da tolerância (1e-10 inalterada): se a célula precisasse de
  `U₁ < 0` para fechar o balanço, o passo seria rejeitado (Δt reduzido), não aceito;
* permite `U₁ = 0` exato (observado em 14–21 células do riser por janela) e o reaparecimento (o iterado sai de 0 assim
  que a direção é positiva; células reenchidas observadas, R27.3).

Contador: `newton_liquid_zero_bound_holds` = 0 em todas as janelas da R27.3 e desta rodada: a restrição em zero não
chega a atuar com o limite de fluxo de Jacobiano exato — a atualização exponencial é a parte ativa.

**Overflow corrigido na R27.3** (`5cd1396`): o quociente `λ dU₁/U₁` com `U₁` evanescente estourava antes do `max`;
a forma protegida dá o mesmo valor bit a bit onde o quociente é representável (janela T4C06 idêntica) e concluiu a
janela no build de depuração.

## 3. Status

`BOUND_QUALIFICATION = PASS` (demonstração + janelas). `ACTIVE_SET_QUALIFICATION = PASS` (resíduo completo preservado;
restrição em zero sem ocorrência nas corridas — cobertura da ativação real só por construção).
