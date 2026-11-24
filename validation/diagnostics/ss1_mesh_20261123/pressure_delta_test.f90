program pressure_delta_test
  !! Round 12 P0.4: pressure recovery with and without the low-order word of U1.
  !! Input lines: u1_hi u1_lo u2 Cg Cl rho_l0 P_l0 ; output: p(hi only), p(hi, lo)
  use mod_kinds, only: wp
  use module_find, only: pressure_fun_uj
  implicit none
  real(wp)::hi,lo,u2,cg,cl,r0,p0
  integer::ios
  do
    read(*,*,iostat=ios)hi,lo,u2,cg,cl,r0,p0
    if(ios/=0)exit
    write(*,'(2(es25.17,1x))')pressure_fun_uj(hi,u2,cg,cl,r0,p0),pressure_fun_uj(hi,u2,cg,cl,r0,p0,lo)
  enddo
end program
