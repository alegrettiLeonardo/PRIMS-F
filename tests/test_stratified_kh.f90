program test_stratified_kh
  !! Round 27.6: interfacial-stability margins of the stratified closure (stratified_kh_margins).
  !! References: independent mpmath evaluation (40 digits, numerical derivatives of the closure), produced by
  !! validation/diagnostics/ss1_mesh_20261123/r276_kh_fixtures.py from states of the junction 1-wave integral curves of
  !! T3C11 (102.404 s) and T3C05 (41.084 s), and closed-form checks of Barnea & Taitel (1992) eq. [12].
  use mod_kinds, only: wp
  use module_closure_law, only: stratified_kh_margins
  use mod_void_helpers, only: alpha2gamma
  implicit none
  real(wp), parameter :: pi=acos(-1.0_wp), d=5.254e-2_wp, area=pi*d*d/4, eps=4.6e-5_wp, g=9.81_wp
  real(wp), parameter :: mul=8.9e-4_wp, mug=1.85e-5_wp
  character(len=6), parameter :: names(8)=['IKH   ','VKH   ','X_TD  ','hL/D  ','C_V   ','C_IV  ','F_RL  ','Re_l  ']
  real(wp) :: s(6), r(8), res(8), rho, gam, expected, rl, rg
  integer :: code, count, k
  count=0

  ! T3C11 accepted pipe cell 53 (start of the curve): IKH > 0, VKH < 0 (roll waves), X_TD << 1
  s=[7.043306907533e-1_wp,9.9710557042118178e+2_wp,2.688323659585823_wp,1.043881350311232_wp,1.2882593528282399_wp,-3.4906585039886591e-2_wp]
  r=[1.2601795175556157e-1_wp,-3.8872878337661436e-2_wp,2.3811887171704568e-2_wp,3.3655990841090414e-1_wp,1.4502251440043736_wp,1.0441576248733515_wp,3.9521162567011286e+1_wp,4.6110459998181616e+4_wp]
  call compare('T3C11 p=2.2307')
  call check(res(1)>0.0_wp.and.res(2)<0.0_wp.and.res(3)<1.0_wp,'T3C11 cell: inviscid stable, viscous unstable')
  ! T3C11 on the 1-wave integral curve, p = 2.4757: IKH < 0 and X_TD > 1 (outside the stratified domain), F_RL < 0
  s=[7.0195377526598e-1_wp,9.9711663306857457e+2_wp,2.9835854831718008_wp,3.0175626615449759e-1_wp,-1.001553914522832e+1_wp,-3.4906585039886591e-2_wp]
  r=[-8.0336016200600328e-3_wp,-2.6653145757602695e-1_wp,1.6096368140590082_wp,3.3853382755212559e-1_wp,-2.197618574189279e-1_wp,2.8866498683299289e-1_wp,-2.7266468107300968_wp,1.3391359506996646e+4_wp]
  call compare('T3C11 p=2.4757')
  call check(res(1)<0.0_wp.and.res(3)>1.0_wp.and.res(7)<0.0_wp,'T3C11 curve: IKH and Taitel-Dukler unstable')
  ! T3C11, p = 2.5257: laminar liquid film (Re_l ~ 498), u_l < 0
  s=[7.0017905612978e-1_wp,9.9711889075171595e+2_wp,3.0438429981893473_wp,-1.119018323119392e-2_wp,-1.076305098902352e+1_wp,-3.4906585039886591e-2_wp]
  r=[-2.3246498271918909e-2_wp,-2.0652693296382054_wp,1.9070082140281168_wp,3.4000581811493404e-1_wp,-1.4542198618969952_wp,-2.5226219025800872e-2_wp,-8.6824794689244735_wp,4.983094152569694e+2_wp]
  call compare('T3C11 p=2.5257 laminar')
  ! T3C05 on the curve, p = 2.0076 and 2.0456: IKH > 0 and X_TD < 1 (stratified domain) while VKH < 0
  s=[8.7271989126793e-1_wp,9.9709549504265597e+2_wp,2.4293633301419305_wp,3.79550946474882e-1_wp,-8.06376115002081_wp,-3.4906585039886591e-2_wp]
  r=[4.0812287375153477e-2_wp,-2.2159692911517007e-2_wp,4.5888682572578713e-1_wp,1.8495946006091973e-1_wp,6.2749396958971455e-1_wp,3.7655178444207843e-1_wp,3.5161694811221122e+1_wp,1.0047263410367536e+4_wp]
  call compare('T3C05 p=2.0076')
  call check(res(1)>0.0_wp.and.res(3)<1.0_wp,'T3C05 curve: inside the stratified domain')
  s=[8.723541838445e-1_wp,9.9709721088184342e+2_wp,2.4753474043785598_wp,9.97393118132437e-2_wp,-9.7413406261522_wp,-3.4906585039886591e-2_wp]
  r=[3.1106786354860006e-2_wp,-8.3071592352858262e-2_wp,6.8353380689066922e-1_wp,1.853292015058812e-1_wp,4.3406869503790882e-1_wp,9.6165781899063167e-2_wp,1.0586523888883109e+1_wp,2.6450029327476647e+3_wp]
  call compare('T3C05 p=2.0456')
  call check(res(1)>0.0_wp.and.res(3)<1.0_wp.and.res(8)>2200.0_wp,'T3C05 last hyperbolic point: stratified, turbulent film')

  ! closed form: half-full horizontal pipe without slip, IKH = (rho_l - rho_g) g A/(rho S_i), S_i = D, rho = 2(rho_l + rho_g)
  rl=998.0_wp;rg=2.3_wp
  call stratified_kh_margins(0.5_wp,rl,rg,0.3_wp,0.3_wp,0.0_wp,d,area,eps,g,mul,mug,res,code)
  call check(code==0,'half-full horizontal: status')
  gam=alpha2gamma(0.5_wp,1e-13_wp,code)
  rho=2*(rl+rg);expected=(rl-rg)*g*area/(rho*d*sin(pi*gam))
  call near(res(1),expected,1e-12_wp,'half-full horizontal: IKH closed form')
  call near(res(4),0.5_wp,1e-12_wp,'half-full: hL/D')
  call near(res(6),0.3_wp,1e-14_wp,'no slip: C_IV = u')
  ! the relative velocity lowers IKH by rho_l rho_g (ug-ul)^2/(rho^2 RL RG) (B&T 1992 eq. [12])
  call stratified_kh_margins(0.5_wp,rl,rg,0.3_wp,5.3_wp,0.0_wp,d,area,eps,g,mul,mug,res,code)
  call near(res(1),expected-rl*rg*25.0_wp/(rho**2*0.25_wp),1e-12_wp,'half-full horizontal: IKH with slip')
  ! invalid states are refused
  call stratified_kh_margins(1.0_wp,rl,rg,0.3_wp,5.3_wp,0.0_wp,d,area,eps,g,mul,mug,res,code)
  call check(code/=0,'alpha = 1 refused')
  call stratified_kh_margins(0.5_wp,rl,rl,0.3_wp,5.3_wp,0.0_wp,d,area,eps,g,mul,mug,res,code)
  call check(code/=0,'rho_g = rho_l refused')

  write(*,'(a,i0,a)')'PASS ',count,' checks test_stratified_kh'
contains
  subroutine compare(tag)
    character(*),intent(in)::tag
    call stratified_kh_margins(s(1),s(2),s(3),s(4),s(5),s(6),d,area,eps,g,mul,mug,res,code)
    call check(code==0,tag//': status')
    do k=1,8
      call near(res(k),r(k),1e-9_wp,tag//': '//trim(names(k)))
    enddo
  end subroutine
  subroutine near(a,b,tol,msg)
    real(wp),intent(in)::a,b,tol
    character(*),intent(in)::msg
    if(.not.(abs(a-b)<=tol*max(abs(b),1e-3_wp)))then
      write(*,'(a,2es26.17)')'FAIL '//msg,a,b;error stop 1
    endif
    count=count+1
  end subroutine
  subroutine check(ok,msg)
    logical,intent(in)::ok
    character(*),intent(in)::msg
    if(.not.ok)then
      write(*,'(a)')'FAIL '//msg;error stop 1
    endif
    count=count+1
  end subroutine
end program test_stratified_kh
