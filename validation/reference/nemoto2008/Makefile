# Referencia executavel independente de Nemoto (2008) -- validation/reference/nemoto2008
# Uso:  make            (referencia + comparacao + testes)
#       make reference  (somente Nemoto: nao depende do PRIMS-F)
#       make compare    (Nemoto x PRIMS-F; compila os modulos de fechamento de ../../../scr)
#       make test       (verifica contra os pontos digitalizados das Figuras 6-11 e contratos)
#       make plots      (requer matplotlib)
FC      ?= gfortran
PRESS   ?= 2.0e5
PRIMSF  ?= ../../..
B       := build
OUT     := results
FFLAGS  := -O0 -g -fcheck=all
PFSRC   := mod_kinds.f90 mod_void_helpers.f90 module_chexal_1992.f90 module_closure_law.f90
PFOBJ   := $(patsubst %.f90,$(B)/%.o,$(PFSRC))

all: reference compare test

$(B) $(OUT):
	mkdir -p $@

$(B)/nemoto_closures.o: compilable/nemoto_closures.f | $(B)
	$(FC) -std=legacy $(FFLAGS) -c $< -o $@

$(B)/nemoto_figs: drivers/nemoto_figs.f90 $(B)/nemoto_closures.o
	$(FC) $(FFLAGS) $^ -o $@

$(B)/%.o: $(PRIMSF)/scr/%.f90 | $(B)
	$(FC) -O2 -J$(B) -c $< -o $@

$(B)/module_chexal_1992.o: $(B)/mod_kinds.o
$(B)/mod_void_helpers.o: $(B)/mod_kinds.o
$(B)/module_closure_law.o: $(B)/module_chexal_1992.o $(B)/mod_void_helpers.o

$(B)/compare_primsf: drivers/compare_primsf.f90 $(PFOBJ) $(B)/nemoto_closures.o
	$(FC) -O2 -ffree-line-length-none -I$(B) -J$(B) $^ -o $@

$(B)/h_of_j: drivers/h_of_j.f90 $(PFOBJ) $(B)/nemoto_closures.o
	$(FC) -O2 -ffree-line-length-none -I$(B) -J$(B) $^ -o $@

reference: $(B)/nemoto_figs | $(OUT)
	$(B)/nemoto_figs $(PRESS) 0 > $(OUT)/figs_6_11_corr2.csv
	$(B)/nemoto_figs $(PRESS) 1 > $(OUT)/figs_6_11_as_printed.csv

compare: $(B)/compare_primsf $(B)/h_of_j | $(OUT)
	$(B)/compare_primsf $(OUT) $(PRESS)
	$(B)/h_of_j 1.2758 0.4296 2.2e5 -1.0 1.5 500 > $(OUT)/h_of_j_fixture1071.csv
	$(B)/h_of_j 1.570796326794897 0.4296 2.2e5 -1.0 1.5 500 > $(OUT)/h_of_j_vertical.csv

test: reference compare
	python3 tests/test_nemoto_reference.py $(OUT)

plots: reference compare
	python3 tools/plot_nemoto.py $(OUT) figures

hashes:
	sha256sum transcription/* compilable/* drivers/* tests/* tools/* digitized/* Makefile README.md > SHA256SUMS
	sha256sum $(OUT)/*.csv > $(OUT)/SHA256SUMS

clean:
	rm -rf $(B)

.PHONY: all reference compare test plots hashes clean
