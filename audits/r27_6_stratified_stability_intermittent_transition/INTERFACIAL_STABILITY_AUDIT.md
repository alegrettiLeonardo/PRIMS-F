# R27.6 — Estabilidade interfacial, aplicabilidade de Kelvin–Helmholtz e relação com a hiperbolicidade

(Consolida `INTERFACIAL_STABILITY_AUDIT.md` e `KELVIN_HELMHOLTZ_APPLICABILITY.md`.)

Implementações: diagnóstico independente `r276_stratified_hyperbolicity.py` (`stability`) e, no solver, a função
`stratified_kh_margins` (`scr/module_closure_law.f90`, derivadas analíticas do próprio fechamento), verificada por
`tests/test_stratified_kh.f90` (56 verificações, tolerância relativa 1e-9, contra mpmath e forma fechada).

## 1. Critérios (referências conferidas nas páginas indicadas; ver `REFERENCES.md`)

| critério | expressão | fonte |
|---|---|---|
| equilíbrio do estratificado (= fechamento R do PRIMS-F × A/(πD)) | balanço de quantidade de movimento combinado | Barnea & Taitel 1992, eq. [4], p. 822 |
| IKH (inviscido, ondas longas) | IKH = (ρ_L − ρ_G) g cos β A/(ρ A′_L) − ρ_Lρ_G(U_G − U_L)²/(ρ² R_L R_G), ρ = ρ_L/R_L + ρ_G/R_G | B&T 1992, eq. [12] sem o termo (C_V − C_IV)², p. 823 |
| VKH (viscoso) | VKH = IKH − (C_V − C_IV)²; C_V = F_RL/(F_UGS − F_ULS) (onda cinemática); C_IV | B&T 1992, eqs. [12]–[13] p. 823, [14] p. 825 |
| estabilidade estrutural | ∂F/∂R_L > 0; C_K = C_V | B&T 1992, eqs. [17]–[18], p. 825 |
| combinado (Barnea 1991a) | dentro de VKH: estratificado liso; entre VKH e IKH: ondas de rolo (h_L/D < 0,5) ou golfada (h_L/D > 0,5); fora de IKH: não estratificado | B&T 1992, p. 828 |
| Taitel & Dukler | X_TD = F²/(1 − h_L/D)² · (A/A_G) · (S_i/D)/(A_G/D²) ≥ 1 → instável | Taitel & Dukler 1976, eqs. (24)–(26), p. 50 |
| velocidade negativa do líquido | destrói a estrutura cocorrente → golfada | B&T 1992, p. 826 |

## 2. Verificação de consistência com o PRIMS-F

* **λ₂ do PRIMS-F = C_V de Barnea & Taitel.** Na célula 53 aceita de T3C11: λ₂ ω_u = 3,0213 × 0,48 = 1,4502 m/s;
  `stratified_kh_margins` dá C_V = 1,4502 m/s. O modelo de deriva com fechamento algébrico é a redução de equilíbrio
  (onda cinemática) do modelo de dois fluidos.
* B&T 1992, p. 825, mostram que a velocidade da onda cinemática C_K é igual a C_V. Consequência (critério [12] reescrito): a redução é estável no sentido do modelo completo só se C_V estiver entre
  as velocidades das ondas dinâmicas C_IV ± √IKH, isto é, VKH > 0. Na célula aceita: C_IV ± √IKH = [0,689; 1,399] m/s,
  C_V = 1,450 m/s → VKH = −0,039 m²/s² (**ondas de rolo**), IKH = +0,126 m²/s² (estratificado ondulado).
* A **hiperbolicidade** do sistema PRIMS-F **não** é equivalente a IKH > 0: o mapa (`HYPERBOLICITY_DOMAIN_MAP.md`) tem
  1230 (T3C11) e 896 (T3C05) estados hiperbólicos com IKH ≤ 0, e a faixa de transição de u_i produz estados não
  hiperbólicos com IKH > 0. Tratar autovalores complexos como critério de transição seria fisicamente errado
  (proibido pelo enunciado e refutado pelos dados).

## 3. Margens ao longo da onda 1 da junção (ramos congelados; figura `plots/stability_margins_along_1wave.png`)

| caso | célula (p₀) | IKH < 0 a partir de | X_TD ≥ 1 a partir de | u_l < 0 a partir de | perda matemática (ramos do solver) | p_L* pedido pela junção |
|---|---|---|---|---|---|---|
| T3C11 aceito | 2,231: IKH 0,126, VKH −0,039, X_TD 0,024 | p = 2,4607 | p ≈ 2,40 | p ≈ 2,52 | 2,5302 | ≈ 2,89 (R27.5) |
| T3C11 iterado | 2,231 | p = 2,3969 | p ≈ 2,35 | — | 2,4717 | — |
| T3C05 aceito | 1,910 | não atingido em Δp 0,3 | não (X_TD 0,68 na perda) | p ≈ 2,04 (iterado) | 2,0473 | — |

Exemplo (fixture do teste): T3C11 em p = 2,4757: IKH = −0,0080, VKH = −0,267, X_TD = 1,61, F_RL = −2,73 < 0
(estrutural instável).

## 4. Conclusões

* **T3C11 (estados de 102,404 s): PROVEN** que a compressão pedida pela junção leva o líquido do oleoduto para fora do domínio
  estratificado por três critérios independentes (IKH, Taitel–Dukler, estrutural), **antes** da perda matemática de
  hiperbolicidade. A transição física para escoamento intermitente (golfada) na base do riser é o comportamento
  esperado, e é exatamente o fenômeno de golfada severa que SS1 deve reproduzir. Com o código final, a junção recusa esses candidatos
  e a janela T3C11 prossegue até 130 s com bloqueio da base do riser.
* **T3C05 (41,084 s): PROVEN** que a perda ocorre com o estado ainda fisicamente estratificado (IKH > 0, X_TD < 1): é
  artefato da faixa de mistura da velocidade interfacial, não limite físico.
* **KH é aplicável** ao PRIMS-F como critério de validade do fechamento (o fechamento é o equilíbrio de B&T eq. [4],
  mesma geometria e mesmas tensões); **não** é aplicável como substituto de hiperbolicidade, nem como critério de
  troca de regime baseado em autovalores.

Status: `INTERFACIAL_STABILITY_AUDIT = PASS`; `KH_APPLICABILITY = APPLICABLE_AS_VALIDITY_CRITERION`.
