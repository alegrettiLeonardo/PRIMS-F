# R27.5 — Curvas acústicas: continuidade, convergência e admissibilidade

## 1. Continuidade (T3C11, célula 51 em 102,165 s; `dbg11`, `dbg15`)

| método | 161 valores de p₁ em [2,1964947; 2,1965347] | conclusão |
|---|---|---|
| `PIECEWISE` | salto de 2,4e-3 em `U₃` entre dois pontos vizinhos (2,5e-7 em p) | descontínua |
| `INTEGRAL` (M = 4) | |ΔU| sucessivo constante = 2,717e-7 (máx/média = 1,000); `u_g` varia linearmente −1,5012 … −1,5085 | contínua |

## 2. Convergência da quadratura (dupla; referência RK4 com 4000 passos)

| M (RK4) | 1 | 2 | 4 | 8 | 16 | 64 |
|---|---|---|---|---|---|---|
| erro relativo máx. em U | 3,8e-4 | 3,4e-5 | 2,5e-6 | 1,7e-7 | 1,05e-8 | 4,1e-11 |

Razão ≈ 13–16 por duplicação: quarta ordem, como esperado com o campo suave nesse trecho (nenhum comutador
atravessado pela curva verdadeira). `PIECEWISE`: erro 1,6e-2 e `u_g` com sinal trocado. Padrão adotado: M = 2.

## 3. Admissibilidade ao longo de ondas fortes (`dbg17`, 102,404 s)

A curva integral da onda de compressão do oleoduto perde hiperbolicidade em p ≈ 2,48 (espectro complexo,
`STRATIFIED_CLOSURE_DERIVATION.md` §3), antes da pressão que a junção exigiria (≈ 2,89). A curva é **contínua** até lá;
o que falta é a existência da onda no domínio hiperbólico.

## 4. Precisão quádrupla

**NOT_RUN** nesta rodada: o build real128 do simulador e o restart em texto (`r273_text_restart.py`) estão disponíveis,
mas a referência de alta precisão usada foi a convergência RK4 em dupla (4000 passos; diferenças ≤ 4e-11 até M = 64),
suficiente para separar um erro de 1,6e-2 de um de 1e-6.

`ACOUSTIC_WAVE_CONTINUITY = PASS` (INTEGRAL); quádrupla `NOT_RUN`.
