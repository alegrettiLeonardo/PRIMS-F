program test_interfacial_transition
  !! Round 27.6: interfacial-velocity transition of the stratified closure (interfacial_velocity_transition).
  !! 'LINEAR' (default, ui_transition_id = 0): f = 1.8 -> 1 linear on 2000 < Re_l < 2200.
  !! 'MONOTONE' (ui_transition_id = 1): f = 3600/Re_l on 2000 < Re_l < 3600, i.e. u_i held at 1.8 u_2000.
  !! Checks: switch end, continuity of the residual at both ends, analytic derivatives (all five partials) against
  !! central differences inside each smooth piece, and d u_i/d u_l = 0 inside the MONOTONE band (the interfacial term of
  !! dR/du_l vanishes: dR/du_l equals the wall-shear part alone).
  use mod_kinds, only: wp
  use module_closure_law
  use mod_void_helpers, only: alpha2gamma
  implicit none
  real(wp), parameter :: pi=acos(-1.0_wp), d=5.254e-2_wp, area=pi*d*d/4, eps=4.6e-5_wp, g=9.81_wp
  real(wp), parameter :: mul=8.9e-4_wp, mug=1.85e-5_wp, th=-3.4906585039886591e-2_wp, rl=997.1_wp, rg=2.3_wp
  real(wp) :: a, ug, dl, gam, ul, r1, r2, re
  integer :: code, count, k, m
  real(wp), parameter :: res_list(6)=[1500.0_wp,2100.0_wp,2500.0_wp,3000.0_wp,3500.0_wp,4500.0_wp]
  count=0
  a=0.7_wp;ug=1.3_wp
  gam=alpha2gamma(a,1e-13_wp,code)
  call check(code==0,'gamma')
  dl=(1.0_wp-a)*d/gam

  call check(ui_transition_id==0,'default is LINEAR')
  call check(ui_re_upper()==2200.0_wp,'LINEAR band ends at Re_l = 2200')
  ui_transition_id=1
  call check(ui_re_upper()==3600.0_wp,'MONOTONE band ends at Re_l = 3600')

  do m=0,1
    ui_transition_id=m
    ! continuity at both ends of the band (C0)
    do k=1,2
      re=merge(2000.0_wp,ui_re_upper(),k==1)
      r1=resid(a,rl,rg,u_of(re*(1.0_wp-1e-10_wp)),ug)
      r2=resid(a,rl,rg,u_of(re*(1.0_wp+1e-10_wp)),ug)
      call near(r1,r2,1e-7_wp,'continuity of R at a band end')
    enddo
    ! analytic derivatives against central differences, inside each smooth piece
    do k=1,size(res_list)
      if(m==0.and.(res_list(k)>2200.0_wp.and.res_list(k)<2300.0_wp))cycle
      call derivative_check(u_of(res_list(k)))
      call derivative_check(-u_of(res_list(k)))
    enddo
  enddo
  ! MONOTONE: inside the band u_i does not depend on u_l -> dR/du_l has no interfacial part. Compare with the wall-shear
  ! part alone, obtained from the derivative at fixed u_i: perturb u_l and the band constant together is not possible
  ! from outside, so use the identity dR/du_l = -gamma/(1-alpha) d tau_l/du_l, with tau_l from fanning_wall_shear.
  ui_transition_id=1
  do k=3,5
    ul=u_of(res_list(k))
    r1=dfdul_of(ul)
    r2=-gam/(1.0_wp-a)*(fanning_wall_shear(rl,ul*(1+1e-7_wp),dl,mul,eps,code)- &
      fanning_wall_shear(rl,ul*(1-1e-7_wp),dl,mul,eps,code))/(2e-7_wp*ul)
    call near(r1,r2,1e-6_wp,'MONOTONE band: d u_i/d u_l = 0')
  enddo
  ui_transition_id=0
  write(*,'(a,i0,a)')'PASS ',count,' checks test_interfacial_transition'
contains
  real(wp) function u_of(re)
    real(wp),intent(in)::re
    u_of=re*mul/(rl*dl)
  end function
  real(wp) function resid(aa,rhol,rhog,uu,gg)
    real(wp),intent(in)::aa,rhol,rhog,uu,gg
    integer::st
    call lei_fechamento_or_ndim_simp(aa,rhol,rhog,uu,gg,th,d,area,eps,g,mul,mug,0.07_wp,1.0_wp,1.0_wp,1e-12_wp, &
      resid,status=st)
    call check(st==0,'residual status')
  end function
  real(wp) function dfdul_of(uu)
    real(wp),intent(in)::uu
    real(wp)::fa,fg,fl,fug,ful
    integer::st
    call Dlei_fechamento_or_ndim_simp(a,rl,rg,uu,ug,th,d,area,eps,g,mul,mug,0.07_wp,1.0_wp,1.0_wp,1e-12_wp, &
      fa,fg,fl,fug,ful,status=st)
    call check(st==0,'derivative status')
    dfdul_of=ful
  end function
  subroutine derivative_check(uu)
    real(wp),intent(in)::uu
    real(wp)::fa,fg,fl,fug,ful,h
    integer::st
    call Dlei_fechamento_or_ndim_simp(a,rl,rg,uu,ug,th,d,area,eps,g,mul,mug,0.07_wp,1.0_wp,1.0_wp,1e-12_wp, &
      fa,fg,fl,fug,ful,status=st)
    call check(st==0,'derivative status')
    h=1e-6_wp
    call near(fa,(resid(a+h,rl,rg,uu,ug)-resid(a-h,rl,rg,uu,ug))/(2*h),2e-5_wp,'dR/dalpha')
    h=1e-6_wp*rl
    call near(fl,(resid(a,rl+h,rg,uu,ug)-resid(a,rl-h,rg,uu,ug))/(2*h),2e-5_wp,'dR/drho_l')
    h=1e-6_wp*rg
    call near(fg,(resid(a,rl,rg+h,uu,ug)-resid(a,rl,rg-h,uu,ug))/(2*h),2e-5_wp,'dR/drho_g')
    h=1e-6_wp*abs(uu)
    call near(ful,(resid(a,rl,rg,uu+h,ug)-resid(a,rl,rg,uu-h,ug))/(2*h),2e-5_wp,'dR/du_l')
    h=1e-6_wp
    call near(fug,(resid(a,rl,rg,uu,ug+h)-resid(a,rl,rg,uu,ug-h))/(2*h),2e-5_wp,'dR/du_g')
  end subroutine
  subroutine near(x,y,tol,msg)
    real(wp),intent(in)::x,y,tol
    character(*),intent(in)::msg
    if(.not.(abs(x-y)<=tol*max(abs(y),1e-3_wp)))then
      write(*,'(a,i2,a,2es26.17)')'FAIL [id=',ui_transition_id,'] '//msg,x,y;error stop 1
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
end program test_interfacial_transition
