# R27.2 — Divergência depuração × release: mecanismo e critério de equivalência

`DEBUG_RELEASE_EQUIVALENCE = PARTIAL` (mecanismo demonstrado; equivalência dentro do erro de discretização em 2 de 3
casos).

Dados: pares release (`prims_f_r271b`, `-O2`) × depuração (`prims_f_r271_final_check_all`, `-O0 -fcheck=all`) da R27.1
(`r271/runs/VQ_*_C` × `VQ_*_DBG`), mesmo deck, mesma janela de 30 s a partir do fixture; mais três corridas release com
`dt_max_s` pela metade (`r272/runs/H_*`). Scripts: `evidence/scripts/dr1.py` (primeira diferença), `dr3.py` (primeira
decisão discreta), `dr2.py` (crescimento em pressões e inventários).

## 1. Primeira diferença: no primeiro passo, no arredondamento

Em todos os pares — inclusive o controle sem variante (T3C11, conjunto R27) — `steps.csv` difere já no primeiro passo
depois do reinício, só na norma do resíduo convergido (ex.: 1,18·10⁻¹² × 1,99·10⁻¹³). `-O0` e `-O2` avaliam as mesmas
expressões em ordens diferentes (o compilador escolhe; sem `-ffast-math`, mas com rotinas intrínsecas e laços de produto
diferentes): diferenças de arredondamento desde a primeira avaliação do resíduo. A variável de primeira diferença não é
de uma célula: é o resíduo global no teste de parada do Newton.

## 2. Primeira decisão de ramo diferente

| par | passos com nº de iterações de Newton diferente antes da 1ª decisão de passo diferente | 1ª decisão de passo diferente |
|---|---|---|
| controle (T3C11, BBN LINEAR) | 83 | **nenhuma** na janela |
| T3C11, BBN SMOOTH | 15 | t₀ + 7,99 s: release aceita (Δt 0,0625), depuração rejeita e reduz a 0,03125 |
| T4C01, B1984 VBHERM | 46 | t₀ + 17,77 s: release rejeita, depuração aceita |
| T4C05, B1984 SMOOTH + descendente | 47 | t₀ + 6,64 s: release rejeita, depuração aceita |

Cadeia: arredondamento → o teste de parada do Newton (tolerância do resíduo) passa em iterações diferentes → estados
aceitos diferem no nível da tolerância → num passo em que a aceitação está à beira do critério (rejeição por falha de
Newton ou de recuperação), um build aceita e o outro rejeita → a partir daí as malhas temporais diferem (Δt 0,0625 ×
0,03125).

## 3. Tamanho da diferença (pressões de entrada e da base, inventários; máximo relativo)

| par | até a decisão | depois (t₀ + 29,5 s) | release × release com Δt/2 (t₀ + 29,5 s) |
|---|---|---|---|
| controle | 10⁻¹⁵–10⁻¹³ | 4,4·10⁻¹³ | — |
| T3C11 SMOOTH | 10⁻¹⁶–10⁻¹³ | 3,1·10⁻² | 4,2·10⁻² |
| T4C01 VBHERM | 10⁻¹⁶–10⁻¹⁴ | 7,5·10⁻³ | 1,5·10⁻² |
| T4C05 SMOOTH + descendente | 10⁻¹⁵–10⁻¹⁴ | 8,7·10⁻² | 8,5·10⁻³ |

O salto (10⁻¹³ → 10⁻³ em um ou dois segundos) acontece na decisão discreta, não por crescimento exponencial suave. Depois
dela, a diferença é do tamanho do erro de discretização temporal estimado por Δt/2 em T3C11 e T4C01; em T4C05 (SS2, com
inversão do topo e selo em formação na janela) fica 4–10 vezes acima no fim da janela.

## 4. O que fica excluído e o que não

- Memória não inicializada: excluída (binários `-finit-*` A/B idênticos bit a bit nas três variantes, R27.1).
- Defeito das variantes: não há evidência; o controle também diverge no arredondamento desde o primeiro passo — só não
  cruza uma decisão discreta dentro desta janela.
- Derivadas incorretas: não explicariam a igualdade até o arredondamento durante 6–18 s.
- **Não demonstrado**: qual operação concreta difere entre `-O0` e `-O2` (não foi isolada), e por que T4C05 amplifica
  acima do erro de Δt/2.

Critério adotado: dois builds são equivalentes quando a diferença é limitada pelo erro de discretização da própria malha
temporal (estimado por Δt/2). Atendido em 2 de 3 casos com variante; o terceiro fica registrado.
