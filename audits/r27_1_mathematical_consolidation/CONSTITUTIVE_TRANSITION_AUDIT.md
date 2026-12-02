# R27.1 — Auditoria da transição constitutiva entre os ramos de Bendiksen

Pergunta: a transição contínua tem base experimental, e é matematicamente admissível?
Regra seguida: os intervalos vêm **só** de evidência constitutiva (Bendiksen 1984); nenhum número foi escolhido olhando
períodos ou convergência dos 41 casos.

## 1. O que o original fixa

| item | Bendiksen (1984) | consequência |
|---|---|---|
| θ > 30° | valores baixos de `C0`, `v0` até `Fr ≈ 3,5` (p. 476) | limite superior `Fb = 3,5` |
| 0° ≤ θ ≤ 30° | "intervalo intermediário" `Fr ∈ [2,3; 3,3]`; valores altos recomendados a partir de `Fr ≈ 2,3` | `Fa = 2,3` |
| largura para θ > 30° | não é dada; a mudança ocorre "perto de 3,5" | `Fa = 3,3` em θ ≥ 45° é **uma escolha** (0,2 de largura), não um dado |
| forma de `v_B` dentro do intervalo | não é dada | qualquer interpolação é hipótese |
| θ < 0 | `C0 = 0,98`, `v0` da Fig. 7, até a velocidade de virada | regra `bendiksen_downflow='B1984'` |

O intervalo `Fr = 3,2–4,0` sugerido como candidato **não tem base no original**: o limite 4,0 não aparece no texto nem
na Tabela 1, e a comparação com a tabela piora (RMS 1,66 % contra 1,43 %). Não foi adotado. A rampa `[3,495; 3,505]`
da R26 também não tem base constitutiva (é uma regularização numérica estreita; RMS 1,70 %).

Entre 30° e 45° o código interpola `Fa` linearmente (2,3 → 3,3) para não criar uma descontinuidade em θ; o original não
diz como a mudança de regra ocorre nesse trecho.

## 2. Sinal e tamanho do salto de `v_B` na troca abrupta

`J = [v_H − v_L]/√(gD)` no meio do intervalo (`evidence/mono/transition_alpha_c.csv`, p = 2 bar):

| forma | θ = 15° | 30° | 45° | 75° | 90° |
|---|---|---|---|---|---|
| BBN | −0,199 | −0,250 | −0,232 | −0,122 | 0 |
| BBN_SIN2 | −0,116 | −0,141 | −0,127 | −0,106 | 0 |
| B1984 | +0,086 | +0,027 | +0,007 | −0,076 | 0 |

Na forma BBN o salto é **para baixo** em todo θ < 90° (a perda de `0,54 cos θ` supera o ganho de `C0`). Em `B1984` é
pequeno e para cima até 45°. Como `U₃ = ρ_l j − α(ρ_l − ρ_g) u_g`, um salto de `u_g` para baixo abre uma **lacuna** em
`U₃(j)` (estados conservativos sem raiz); um salto para cima cria **sobreposição** (três raízes). As duas situações
aparecem nas falhas de recuperação da família A (R27) e, no replay desta rodada, como 2–3 raízes nas células 95–104
dos estados 8011 (rampa LINEAR, α ≈ 0,84).

## 3. Critério de admissibilidade dentro do intervalo

Dentro do intervalo `dg/dj = C̄ + J_loc/ΔFr` (termo de mistura). A recuperação é monótona e o sistema hiperbólico se
`ε = ρ_l − α(ρ_l − ρ_g) dg/dj > 0` (ver `HYPERBOLICITY_DERIVATION.md`), isto é

`α < α_c = 1 / [(1 − ρ_g/ρ_l) · dg/dj]`.

Para peso linear e salto para cima, a largura mínima que mantém `ε > 0` até uma fração de vazio `α` é

`ΔFr > α(1−r) J / [1 − α(1−r) C_max]`, `r = ρ_g/ρ_l`.

Para salto para baixo `dg/dj` diminui no intervalo, `ε` cresce e não há restrição de largura por este critério
(mas `dg/dj` pode ficar negativo: `u_g` decresce com `j` no intervalo — hiperbólico, velocidade acústica mínima cai de
~28 m/s para 13–25 m/s; não há dado que confirme esse comportamento).

`α_c` mínimo dentro do intervalo (escoamento ascendente, p = 2 bar):

| forma | θ | WLINEAR | SMOOTH | VBHERM | ramos (fora do intervalo) |
|---|---|---|---|---|---|
| BBN, BBN_SIN2 | qualquer | ≥ 0,835 | ≥ 0,835 | ≥ 0,835 | 0,835 |
| B1984 | 15° | 0,734 | 0,768 | 0,812 | 0,835 |
| B1984 | 30° | 0,773 | 0,802 | 0,835 | 0,835 |
| B1984 | 45° | 0,780 | 0,800 | 0,826 | 0,835 |
| B1984 | 75°–90° | ≥ 0,835 | ≥ 0,835 | ≥ 0,835 | 0,835 |

`VBHERM` é a que menos reduz `α_c` (a inclinação é limitada pelas dos ramos nos extremos); `SMOOTH` tem inclinação
máxima 1,5× a de `WLINEAR` no centro mas zero nos extremos, e fica entre as duas neste critério porque o máximo de
`dg/dj` de `WLINEAR` ocorre no extremo de maior `C0`.

## 4. Escoamento descendente: `ABS` não é compatível com transição contínua

Com `ABS`, `g(j) = C0(|j|) j + Ud(|j|)`; em `j < 0` o salto de `Ud` muda de sinal relativo a `j` e
`dg/dj = C0 + … − (dUd/d|j|)`: a queda de `Ud` no intervalo vira um **aumento** de `dg/dj`. Resultado dos mapas
(`HYPERBOLICITY_MAPS.md`): com `ABS` + transição contínua aparecem estados não hiperbólicos a partir de α = 0,17–0,26
no intervalo espelhado, e a fração não hiperbólica em escoamento descendente sobe de 13 % para 17 %. Com a regra
`B1984` (`C0 = 0,98`, sem transição) o escoamento descendente é hiperbólico para todo α do mapa: a fração não
hiperbólica em `j < 0` é zero e os 14 167 estados não hiperbólicos restantes estão todos em `j > 0`, com α ≥ 0,76.

## 5. Comparação das transições

| transição | base experimental | `v_B` | recuperação | hiperbolicidade no intervalo | veredito |
|---|---|---|---|---|---|
| STEP | limites do original | descontínua | lacuna ou 3 raízes na troca | só os ramos; conjunto de medida nula | referência; inadmissível para solver implícito sem tratamento da troca |
| LINEAR 3,495–3,505 (R26) | nenhuma | C⁰ | 2–3 raízes para α alto | `|dg/dj|` ~ 10–10² na rampa: não hiperbólico a partir de α = 0,01 onde o salto aumenta `dg/dj` (ramo espelhado em `j < 0` com `ABS`; em ascendente, só quando `J > 0`) | regularização numérica, não constitutiva |
| WLINEAR em [Fa, Fb] | limites do original | C⁰ | única se `α < α_c,min` | tabela do § 3 | admissível com restrição |
| SMOOTH em [Fa, Fb] | limites do original | C¹ | idem | tabela do § 3 | admissível com restrição |
| VBHERM em [Fa, Fb] | limites do original | C¹ em `v_B` | idem | melhor `α_c,min` | admissível com restrição |
| interpolação direta de `v_B` | — | idêntica a WLINEAR/SMOOTH | — | — | não é opção distinta |

O candidato `w(ξ) = 3ξ² − 2ξ³` (SMOOTH) foi verificado, não adotado: monótono em `ξ`; `v_B(Fr)` monótono onde os ramos
o são e `J ≥ 0`; inversível em `j` (recuperação) se e só se `α < α_c,min`; resíduo contra a Tabela 1 igual ao de STEP
dentro da incerteza.

## 6. Conclusão

- A transição contínua nos limites do original é **compatível** com os dados (1,41–1,43 % contra 1,40 % de STEP) e não
  é **exigida** por eles.
- Ela elimina a lacuna/sobreposição da troca abrupta em escoamento ascendente: nos **5 de 5** fixtures em que
  LINEAR + `RESIDUAL` para com 9214 no primeiro passo (T4C01, T3C11, T3C05, T3C06, T3C08), BBN/SMOOTH com o mesmo
  teste `RESIDUAL` passa, e dá a mesma trajetória que com `BRACKET` (`CLOSURE_ABLATION.csv`, V1R × V1 × A10).
  Com a transição contínua, `BRACKET` deixa de ser necessário.
- Passar a recuperação não basta: desses cinco, dois completam a janela (T3C11, T3C06), um chega ao 8011 (T4C01) e
  dois param no contorno do topo 2–4 s depois (T3C05, T3C08).
- Com a forma `B1984` e o peso `SMOOTH`, a **face da junção** falha (3623) quando a base do riser está dentro do
  intervalo `[2,3; 3,5]` (T4C01, T3C05, T3C08); `VBHERM` atravessa os mesmos estados
  (`JUNCTION_REFLUX_QUALIFICATION.md` § 3).
- Ela **não** elimina a perda de hiperbolicidade em `α > α_c ≈ 0,835` (propriedade dos ramos, não da transição) e, com
  `ABS`, **cria** estados não hiperbólicos em escoamento descendente.
- A largura para θ > 30° (0,2) e a forma de `v_B` no intervalo continuam sem dado experimental; são hipóteses declaradas.

`CONTINUOUS_TRANSITION = PARTIAL`.
