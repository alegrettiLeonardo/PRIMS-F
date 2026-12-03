import cmath, math
for name, lam in [("T3C17 N51", complex(1.17038e-2, 2.63190e-1)), ("T4C20 N51", complex(-4.0946e-3, 2.559633e-1))]:
    for dt in (0.0625, 0.03125, 0.015625):
        z = 1/(1 - lam*dt)          # BE amplification
        s = math.log(abs(z))/dt; w = cmath.phase(z)/dt
        b = 1  # BDF2: root of (3/2 - 2/xi + 1/(2 xi^2)) = lam dt  -> 1.5 xi^2 - 2 xi + 0.5 = lam dt xi^2
        a = 1.5 - lam*dt; r = (2 + cmath.sqrt(4 - 4*a*0.5))/(2*a)
        s2 = math.log(abs(r))/dt; w2 = cmath.phase(r)/dt
        print(f"{name} dt={dt}: BE sigma={s:+.4e} T={2*math.pi/w:.3f}  BDF2 sigma={s2:+.4e} T={2*math.pi/w2:.3f}")
