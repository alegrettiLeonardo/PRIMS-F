# Referência executável independente — Nemoto (2008)

Auditoria executável dos Apêndices A, B e C de

> R. H. Nemoto, *Dinâmica de escoamentos multifásicos em sistemas oleoduto-riser*, trabalho PMR08,
> Escola Politécnica da USP, 2008 (arquivo `RAFAEL HORSCHUTZ NEMOTO PMR08.pdf`; a página do PDF é a
> página do documento + 13).

Nenhuma função constitutiva do PRIMS-F é usada do lado "Nemoto". O lado "PRIMS-F" da comparação
compila os módulos de fechamento diretamente de `scr/` (`module_closure_law`, `module_chexal_1992`).

**Estado: reprodução PARCIAL.** As rotinas dos Apêndices B e C foram compiladas e executadas; as
Figuras 6–11 foram reproduzidas dentro da incerteza de leitura *somente* com a variante "como
impresso" da rotina de Chexal (ver §3). O programa de teste (Apêndice A) está incompleto no impresso
e a pressão e a tensão superficial usadas nas figuras não constam da tese (ver §2).

## 1. Conteúdo

| Caminho | Conteúdo |
|---|---|
| `transcription/apendice_A_p50.f.txt` | transcrição fiel do programa de teste (p. 50); **não compilar** |
| `transcription/apendice_B_p52.f.txt` | transcrição fiel de `CDUD_DRIFT` de Bendiksen (p. 52) |
| `transcription/apendice_C_p54-56.f.txt` | transcrição fiel de `CDUD_DRIFT` de Chexal (pp. 54–56); **não compilar** |
| `compilable/nemoto_closures.f` | versão compilável (`CDUD_BEND`, `CDUD_CHEX`), correções marcadas `CORR-n` |
| `drivers/nemoto_figs.f90` | Figuras 6–11: j_g e j_l contra j, horizontal/vertical, α = 0,25/0,50/0,75 |
| `drivers/compare_primsf.f90` | Nemoto × PRIMS-F nos mesmos pontos (C0, Vgj, j_g, raízes, recusas) |
| `drivers/h_of_j.f90` | recuperação de velocidades H(j) no estado da recusa 1071 (multiplicidade de raízes) |
| `digitized/figures_6_11_points.csv` | pontos lidos das Figuras 6–11 da tese, com incerteza de leitura |
| `tests/test_nemoto_reference.py` | verificações (biblioteca padrão) |
| `tools/plot_nemoto.py` | gráficos (matplotlib) |
| `results/` | CSV gerados, relatório do teste, `SHA256SUMS` |
| `figures/` | figuras geradas |
| `SHA256SUMS` | hashes das fontes desta referência |

Uso (gfortran ≥ 9, Python 3):

```
make                 # referência + comparação + testes   (PRIMSF=../../.. por omissão)
make reference       # somente Nemoto (não depende do PRIMS-F)
make compare PRESS=2.0e5
make test
make plots
make hashes
```

## 2. Dependências ausentes e hipóteses declaradas

| Item | Situação no impresso | Aqui |
|---|---|---|
| Cabeçalho do programa, `IMPLICIT`, `PI`, valor inicial de `AJGAS`, `ICOND_AJG` (Ap. A) | ausentes | o driver `nemoto_figs.f90` substitui o programa de teste; a transcrição é mantida à parte |
| Laços do Ap. A (α < 0,5 passo 0,2; θ < 1,570796 passo 0,2; `AJTOTAL_AD` < 1000 passo 5; j inicial 0,6 m/s) | não geram as Figuras 6–11 (α = 0,25/0,50/0,75; j de −30 a +30 m/s) | grade das figuras: θ ∈ {0; 1,570796}, α ∈ {0,25; 0,50; 0,75}, j = −30…30 passo 0,5 |
| Chamada da rotina de Chexal no programa de teste | não impressa (o Ap. A só chama Bendiksen) | ponto fixo em u_g com sub-relaxação 0,5 e `EPSCONV` = 6·10⁻⁶ (fluxograma da Fig. 4 e Tabela 2) |
| Pressão usada nas figuras | **não informada** | **hipótese: 2,0·10⁵ Pa** (argumento `PRESS`); ρ_g = p/(R T), R = 287, T = 293 K (Tabela 2) |
| Tensão superficial | **não informada** | **hipótese: 0,0728 N/m** |
| Demais constantes | Ap. A e Tabela 2 | `QL0` = 6,49471·10⁻⁵ m³/s, D = 5,25018·10⁻² m, g = 9,8, ρ_l = 10³, μ_l = 10⁻³, μ_g = 1,8·10⁻⁵ |
| "Vertical" | `TETA` = 1,570796 (comentário "Graus=90") | idem; `ORT` = 1,9·10⁻⁵ ≠ 0, logo a rotina de Chexal segue o caminho inclinado com peso `FR` ≈ 1 |

Precisão: `REAL*8` em todo o código, como no impresso. Unidades: SI nas rotinas de Chexal; o
Apêndice A adimensionaliza as velocidades com `QL0/AREA` e usa `FRL0 = QL0/AREA/sqrt(g D)`.

## 3. Correções da versão compilável

| Código | Impresso | Versão compilável | Efeito numérico |
|---|---|---|---|
| CORR-1 | as duas rotinas chamam-se `CDUD_DRIFT` | `CDUD_BEND` (Ap. B), `CDUD_CHEX` (Ap. C) | nenhum |
| CORR-2 | Ap. C calcula `JL=JT-JG` e depois usa `JF`, **nunca atribuído** (`XJF=JF`, `R1=RF*JF*DH/MF`, `FJJ=JF+JG`) | `JF=JT-JG` | **grande** (ver abaixo) |
| CORR-3 | `PAUSE` após "IMPOSSIBLE CONDITION FOR AJG AND AJL" | indicador `ISTAT` em `COMMON /NEMST/` | nenhum |
| CORR-4 | `IPAS` sob `IMPLICIT DOUBLE PRECISION(A-Z)` | mantido `DOUBLE PRECISION` | nenhum |
| CORR-5 | `DMIN1(L,1.0)` (tipos diferentes) | `DMIN1(L,1.0D0)` | nenhum |
| VAR-1 | — | `JFMODE=1` desfaz CORR-2 e usa `JF=0` (o que o código impresso faz com memória nula ou alocação estática) | reproduz as figuras |

Nenhuma constante, expressão ou desvio das correlações foi alterado. `RR` é atribuído duas vezes
seguidas no impresso (`RR=RF/RG` e `RR=(1./P)`); as duas expressões coincidem porque `RG=P*RF`.

### O defeito de `JF` afeta as figuras publicadas (achado da auditoria)

Com CORR-2 (`JF=JT-JG`), as curvas horizontais de Chexal são **exatamente ímpares** em j (para as
duas velocidades negativas a rotina toma valores absolutos e inverte Vgj): |j_g(j) + j_g(−j)| ≤
4,8·10⁻⁷ m/s. As Figuras 6–8 da tese **não** são ímpares: |j_g(−30)| − j_g(+30) = 4,5; 5,8 e
2,1 m/s para α = 0,25; 0,50; 0,75.

| Variante | rms contra os 23 pontos digitalizados de Chexal | maior desvio |
|---|---|---|
| como impresso (`JF = 0`), p = 2·10⁵ Pa | **0,20 m/s** | 0,39 m/s (incerteza de leitura 0,4–0,5 m/s) |
| CORR-2 (`JF = JT − JG`), p = 2·10⁵ Pa | 2,35 m/s | 5,68 m/s |

As curvas de Bendiksen (Ap. B) reproduzem os 24 pontos digitalizados com desvio máximo de 0,29 m/s.

Conclusão, com o grau de certeza que os dados permitem: as curvas de Chexal das Figuras 6–11 são
**consistentes com a rotina executada como impressa, isto é, com a velocidade superficial de
líquido vista pela correlação igual a zero**, e **não** com a correlação de Chexal–Lellouche
avaliada no par (j_l, j_g) correto. É uma inferência (a pressão e a tensão superficial são
hipóteses; uma varredura de 1 a 5 bar não altera a conclusão: o ramo horizontal negativo de CORR-2
fica entre −6,6 e −6,7 m/s contra −11,6 m/s lidos). Não se pode concluir daí nada sobre o código de
produção usado em Baliño, Burr & Nemoto (2010): **NOT_VERIFIED**.

## 4. Nemoto × PRIMS-F

Resultados em `results/compare_figs.csv`, `results/compare_low.csv` (|j| ≤ 3 m/s, θ de 0 a 90°,
α de 0,05 a 0,95), `results/bendiksen_blend.csv` e `results/test_report.json`.

**Bendiksen.** Coeficientes idênticos fora da faixa 3,495 ≤ Fr_j ≤ 3,505. Dentro da faixa o Apêndice
B interpola linearmente entre os dois ramos e o PRIMS-F comuta em Fr_j = 3,5. O salto de u_g do
PRIMS-F na comutação é ΔC_d·j + ΔU_d = 0,15·(1 − sen θ)·j − 0,54·√(gD)·cos θ, com j = 3,5·√(gD):
−0,011 m/s no duto horizontal, −0,164 m/s a 45° e **zero no vertical** (os dois ramos coincidem em
θ = 90°); a maior diferença entre a interpolação de Nemoto e a comutação do PRIMS-F dentro da
faixa é metade desse salto (0,082 m/s a 45°, `bendiksen_blend.csv`). No ciclo SS1 da Rodada 19 o
maior número de Froude da mistura no riser é ≈ 1,4: a faixa nunca é visitada.

**Chexal.** Nos 2495 pares (j_l, j_g) que as duas implementações avaliam e em que o ponto fixo da
rotina de Nemoto converge (cocorrente ascendente em qualquer inclinação e cocorrente descendente
inclinado/vertical), C0 e Vgj coincidem: maior |ΔC0| = 2,9·10⁻⁶ e maior |ΔVgj| = 1,2·10⁻⁵ m/s
(tolerância do ponto fixo 6·10⁻⁶). É uma verificação cruzada independente de `module_chexal_1992`,
escrito a partir de Chexal et al. (1992), contra um código de outra origem.
Diferenças de contrato (o PRIMS-F recusa; a rotina de Nemoto calcula sem restrição):

| Par de escoamento | PRIMS-F | Rotina de Nemoto |
|---|---|---|
| horizontal com alguma velocidade negativa | recusa 61 (domínio) | valores absolutos e Vgj invertido |
| contracorrente vertical (j_l < 0 < j_g) | exige ramo explícito (62); ramos HIGH/LOW dão a mesma raiz nos pontos testados | calcula |
| contracorrente **inclinada** | recusa 61 (Chexal et al. 1992 restringem a contracorrente ao duto vertical) → guarda 1071 do solver | pondera os dois passes por `FR = 1 − ORT/90` sem restrição |
| vizinhança de j_l = 0 e pares com velocidade negativa | — | o ponto fixo em u_g não converge em 183 de 2700 pontos de baixa velocidade (oscila entre os ramos de `C3` para j_l > 0 e j_l < 0); a varredura de raízes encontra de 0 a 4 raízes em j_g |

**Recuperação de velocidades H(j)** (P1.6), no estado da recusa 1071 (θ = 73,1°, α = 0,4296,
p = 2,2 bar; `results/h_of_j_fixture1071.csv`, `figures/h_of_j_fixture1071.png`): com a rotina de
Nemoto o fechamento tem de 2 a 4 raízes em j_g para j entre −0,29 e −0,005 m/s, **nenhuma raiz**
para j entre 0,325 e 0,365 m/s, um patamar de quantidade de movimento quase nula (j_l ≈ 0) para j
entre ≈ 0,18 e 0,32 m/s e três ou mais pares de velocidade para a mesma quantidade de movimento em
parte da faixa. O PRIMS-F tem raiz única onde avalia e nenhuma entre j = −0,025 e 0,37 m/s (recusa
61). A ponderação angular irrestrita **não** fornece um fechamento unívoco para a contracorrente
inclinada; ver o relatório da Rodada 19.

## 5. O que esta referência não cobre

- o modelo de escoamento da tese (equações de conservação, condições de contorno, integração);
- as Tabelas 1–2 como casos de simulação (casos A–E);
- a correlação de Chexal–Lellouche original (1992/1997) como fonte primária: o Apêndice C é uma
  implementação de terceiros, com o defeito descrito acima.
