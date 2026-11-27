## 9. Bloqueios, espaço e próximos passos

**Bloqueios.**

1. **Armazenamento** (P3.4, P3.5, P4.5 e qualquer campanha pesada): o C: não sustentou ≈ 12 GB livres (critério do
   guarda com a pior taxa observada). Regularização possível: compactar o VHDX (≈ 34 GB de folga no ext4 no fechamento, procedimento
   da R23) ou um destino de armazenamento autorizado — ambos exigem autorização específica do usuário (não executados).
2. **Dados da instalação** (P1.4–P1.6, P2.4–P2.6): configuração e volume da alimentação nas campanhas de Wordsworth
   (o mais influente), volume do S101, sintonias dos controladores 452+ e 2700, curvas (C_v) da V126 e do vent, volume
   de gás excedente V_EG do S104. Fontes a obter: tese de Wordsworth (1998), relatório de Das (2001), registros da Three Phase Facility.
3. **Fechamento na reversão do líquido** (P4.1/P4.2): dados de fração de vazio com j_l < 0 e j > 0 em tubo inclinado
   (Ghiaasiaan et al., 1995, 19 mm — só o resumo é acessível) para testar a escala de Froude com correção de Eo.
4. **Lazy-S** (P4.4): geometria por polilinha, rastreamento de várias frentes e fechamento descendente qualificado.
5. **Operação fatal 1625** (P0.4): isolar exige continuar após armadilhas benignas (instrumentação por contagem).

**Espaço** (fim da rodada, 27/11 20:28; `RES/r25/guard/samples.tsv`): C: **8,7 GB livres** (mínimo da rodada 3,3 GB
às 16:37, máximo 12,9 GB); pagefile 21,6 GB; carga comprometida 48,4 de 53,7 GB; VHDX 236 356 MB (inalterado desde a
R24) com ext4 em 202 620 MB → folga ≈ 33,7 GB dentro do VHDX; memória disponível no WSL 12,4 GB. `RES/r25` ocupa
1,6 GB; `evidence/r25` 71 MB (702 arquivos). O guarda terminou em PAUSE (orçamento −3,3 GB para campanhas pesadas):
nenhuma campanha pesada pode começar sem regularização.

**Evidências** (`validation/diagnostics/ss1_mesh_20261123/evidence/r25/`, `SHA256SUMS`): `runs/<id>/` (run_status,
manifesto, contratos, fim do stdout — inclusive os rastros das armadilhas de underflow U2_*/U3_* —, `monitor.csv.gz`
e `cranfield.csv.gz` completos das corridas E3–E7e e S6_*, `equipment.csv.gz` das E7*, últimos 100 s do monitor das
demais),
`manifests/` (decks e manifestos), `analysis/` (`R24_SS1_BASELINE.json`, `q25_summary.txt`, `doe25.json`/`.txt`,
`sens25.json` — `sens25_partial.json` é a versão sem S6_GL50 —, `bg_recovery.json`, `jac_audit/`, `cf_fix/`, `p14/`, `rs_cycle/summary.txt`), `fig/` (ciclos
alinhados, sensibilidades, GIF PyVista e séries temporais), `regression/` (`summary.txt`, `options.txt`, `pytest.log`,
testes unitários), `operations/` (amostras do guarda, teste 5, incidente, logs e `SHA256SUMS` do backup, toolchain,
inventário dos CSV brutos), `logs/` e `tools/` (scripts), `montgomery/pdf_page_map.csv` (mapa de páginas; nenhum
texto da tese). Resultados brutos completos em `RES/r25/runs` (não versionados; reproduzíveis por binário + deck +
restart).

**Próximos passos, em ordem de valor.**

1. Documentar a alimentação de gás da campanha de Wordsworth (regime da V113, posição do T103 e da medição, volume de
   tubulação entre a restrição e o ponto de mistura): é o parâmetro de maior efeito encontrado (§ 4.5, item 5) e a
   série Q_g da Fig. 10 permite testá-lo diretamente. Com esses dados e os do S101/controladores (bloqueio 2), o E7c
   passa de EXPLORATORY a uma comparação com parâmetros documentados — o modelo e a verificação já existem.
2. Atacar o déficit do blowdown (fração de líquido perdida 0,18 contra ≈ 0,47), que domina a lacuna de amplitude: é o
   fechamento perto da reversão do líquido (bloqueio 3), não os equipamentos.
3. Com o armazenamento regularizado: retomada N101 Δt 0,03125, N401, precisão assintótica do `GAS`, mapas.
