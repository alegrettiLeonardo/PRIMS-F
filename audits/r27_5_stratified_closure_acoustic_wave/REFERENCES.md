# R27.5 — Referências

| Referência | Página | Equação | Hipóteses | Domínio | Limitações | Correspondência Fortran |
|---|---|---|---|---|---|---|
| Taitel & Dukler (1976), equilíbrio estratificado (via BBN 2010 e a documentação do PRIMS-F) | — | balanço de quantidade de movimento das fases com tensões de parede e interfacial | estratificado plenamente desenvolvido | estratificado liso/ondulado | relação algébrica (sem inércia relativa); perde hiperbolicidade com deslizamento grande (verificado: `STRATIFIED_CLOSURE_DERIVATION.md` §3) | `module_find.f90` (cid 1), `module_closure_law.f90` |
| Fanning laminar 16/Re; Chen (1979) turbulento; interpolação linear 2000–2300 | — | `ffan`, `Dffan` | escoamento monofásico em tubo, D_h por fase | Re > 0 | C⁰ nos comutadores | `mod_void_helpers.f90` |
| Churchill (1977), *Friction-factor equation spans all fluid-flow regimes* | **não conferida** (PDF não baixado) | forma usualmente citada em `FRICTION_VARIANTS.md` | tubo monofásico | todos os Re | não implementada | — |
| Barnea & Taitel (1992), *Non-unique holdup and pressure drop in two-phase stratified inclined pipe flow* | **não consultada** (sem acesso) | — | estratificado inclinado ascendente | — | citada só como hipótese a testar; varreduras locais sem multiplicidade | — |
| Teoria de leis de conservação: curvas integrais dos campos característicos para ondas de rarefação; curvas de Hugoniot para choques | — | `dU/dp = r/(∇p·r)` | campo regular por partes | ondas fracas: as duas curvas coincidem até 2ª ordem | a junção usa a curva integral para as ondas acústicas (fracas/moderadas) | `t1s_curve_int`, `t1s_rk4p` |
| Localização de eventos em EDOs com lado direito descontínuo (integração por trechos, regula falsi/Illinois) | — | — | campo suave em cada lado | — | cruzamentos duplos dentro de um subpasso detectados no ponto de meio-passo | `t1s_curve_int` |

Montgomery (2002), Malekzadeh et al. (2012), Evje & Flåtten (2007), Flåtten & Munkejord (2006), Romate (1998), a
dissertação do PRIMS-F, o texto de Burr e o CALtec CR 6820: não localizados nos diretórios acessíveis (busca das
rodadas anteriores); nenhuma afirmação desta rodada depende deles.
