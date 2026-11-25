Resumo gerado por `regr19.sh` com o binário final (`prims_f_r19_final` = r19c) — **execução ainda incompleta na emissão deste relatório; as linhas ausentes são NOT_VERIFIED**:

```
release rc=0
check_all rc=0
5d7cefbd5ff529b659655e87d2c3c19f299b2c55e11542ed06862393e9e26946  bin/prims_f
9db0aacde2d116177c0221006e170a08b9e918e6aae2492eeecb53b6b60a65da  bin/prims_f_check_all
make test rc=2
FAIL: 33/34 tests; summary: /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/tmp/unit_tests/summary.json
python rc=0
Ran 123 tests in 0.483s

OK
deck tests rc=0
OK
preflight tests rc=0
Ran 16 tests in 1.618s  OK 
CLI total=8 failed=0
DEFAULT IDENTICAL monitor.csv
DEFAULT IDENTICAL conservation.csv
DEFAULT IDENTICAL fields.csv
DEFAULT IDENTICAL boundary_conditions.csv
DEFAULT IDENTICAL junction_transmission.csv
DEFAULT IDENTICAL momentum_ledger.csv
DEFAULT IDENTICAL checkpoint.dat
DEFAULT IDENTICAL rejected_proposals.csv
DEFAULT IDENTICAL run_status.txt (except timings)
DEFAULT IDENTICAL steps 1-12
DEFAULT IDENTICAL closure_contract (except input_file)
ASM: r19 final == round-13 option run (monitor, checkpoint, junction bitwise)
CS: r19 final == round-13 option run (monitor, checkpoint, junction bitwise)
PW: r19 final == round-13 option run (monitor, checkpoint, junction bitwise)
```
