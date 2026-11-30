# Qualificação SS2 e SS3 (P3.4, P4.3)

## Critério de "qualificado" (fixado antes)

Um regime está **qualificado** quando, em pelo menos um caso, (i) o classificador congelado o identifica num ciclo
estabelecido, (ii) a conservação passa (|balanço| ≤ 10⁻⁸ do inventário), (iii) o estado fica dentro do domínio (nenhum
evento de parada do monitor na janela de classificação) e (iv) há estudo de sensibilidade numérica (malha e passo) que
mostre o regime e o período estáveis. Sem (iv), o regime é **reproduzido**, não qualificado.

## SS2 — NOT_QUALIFIED (reproduzido)

- R26: 6 casos estabelecidos como SS2 (T3C15, T3C18, T4C03, T4C16, T4C18, T4C19); o SS2 experimental T4C03 é
  reproduzido como SS2.
- R27: o mapa com o conjunto R27 não completou esses casos (interrupções de recurso, `R27_CASE_MATRIX.csv`); o estudo de
  convergência do SS2 (P3.4) **não foi executado**.
- Conclusão: SS2 **reproduzido** pelo modelo (R26), **não qualificado** (falta o item iv).

## SS3 — NOT_QUALIFIED

- Experimento: 9 casos SS3 (T3C06–T3C12, T4C01, T4C02). Na R26 nenhum completava (famílias A e B).
- R27, com as correções das duas famílias:
  - T3C11 e T3C06 atravessam a transição Fr_j = 3,5 nas fixtures (+30 s), com refluxo momentâneo no topo;
  - T3C12 (SS3 experimental, T_exp 94,6 s; BBN 120 s): ciclos estabelecidos com T = 111,0 s, A = 0,659 bar, **bloqueio
    de 95 s por ciclo** e L_s = 18,9 m ≥ s_t ⇒ o classificador congelado o chama de **SS1**, não SS3 (resultado final na
    matriz);
  - T4C01: perda de hiperbolicidade (α > α_c, 8011) — limite do fechamento;
  - T3C05, T3C08: param no refluxo do topo (3132).
- O BBN 2010 (p. 657) observa que o modelo 1-D não separa SS3 de OSC; no PRIMS-F o critério de SS3 (ciclo sem bloqueio)
  não foi atingido por nenhum caso.
- Conclusão: **SS3 = NOT_QUALIFIED**. O único caso SS3 experimental que estabelece ciclo (T3C12) aparece como SS1 (com
  bloqueio); a diferença de regime fica registrada como discordância modelo–experimento, não como falha numérica.

## Independência (P4.3)

Nenhum caso SS3 foi usado para ajustar as correções: as duas correções (escala da face, critério do localizador) foram
derivadas de fixtures numéricas (despejos), sem parâmetro ajustável e sem referência a resultado experimental.
