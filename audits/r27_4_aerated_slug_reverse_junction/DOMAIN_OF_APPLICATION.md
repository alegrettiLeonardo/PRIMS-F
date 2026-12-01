# R27.4 — Domínio de aplicação demonstrado (interseção)

| dimensão | domínio demonstrado | fonte |
|---|---|---|
| geometria | **uma**: bancada de Baliño, Burr & Nemoto (2010) com a geometria dos decks da R26 (não reexaminada nesta rodada): oleoduto a −2°, riser em catenária (inclinações das células 2,33°–76,3°), s_t = 12,5463 m | decks R26 |
| fluido | ar–água, gás isotérmico | idem |
| pressão | separador 2–4 bar a (casos executados: T3, T4); base do riser até ~5 bar a; hiperbolicidade amostrada 1–5,5 bar a | R27.3 mapa |
| vazões | as dos casos T3C03–T3C12, T4C01–T4C09 executados (janelas de 20–30 s a partir de estados da R26) | `CRITICAL_WINDOWS_COMPARISON.csv` |
| fechamento do riser | B1984 + VBHERM + regra descendente + `SHI_PROFILE` (côncavo, hiperbólico na amostra); `SHI2005` fora da configuração candidata (não côncavo, falha na junção) | `SEALED_FACE_CRITERION.md` |
| fechamento do oleoduto | estratificado (`closure_pipe=1`); **limite conhecido**: comutadores C⁰ de Reynolds tornam a curva acústica quase descontínua (falha de T3C11 a 102,165 s) | `H7R_ROOT_CAUSE.md` §3 |
| ponte aerada no oleoduto | Bendiksen espelhado em θ′ = +2°; aplicação a α ~ 0,4 não validada | `H4R_PHYSICAL_ADMISSIBILITY.md` |
| contorno do topo | reservatório gasoso (hipótese física principal, não confirmada para a bancada); reservatório líquido como controle | R27.2 |
| configurações de junção | H4, H7, selada (λ₂ ≤ 0 < u_g com `SHI_PROFILE`: 2 ocorrências em T3C05), H4R, H7R | contadores |
| limites monofásicos | gás exato (`e = 0`) no riser; líquido exato atrás da frente | R27.3, `FACTORED_QUAD_AUDIT.md` |
| malha / tempo | N51, Δt_max 0,0625 s (BE); MUSCL e BDF2 em 4 janelas; convergência não demonstrada nesta rodada | `CONVERGENCE_STUDY.md` |
| corridas desde t = 0 | T3C02 (SS1); T3C11 até 102,165 s | `SS1_SS2_SS3_COMPARISON.csv` |

Nenhum resultado desta rodada se generaliza a outra geometria, outro diâmetro, outro par de fluidos ou outro fechamento.
