program test_dynamic_burr
  !! Round 16: stratified_stability_margin (closure_selection='DYNAMIC_BURR') against 40-digit
  !! references of validation/diagnostics/ss1_mesh_20261123/burr_criterion_geometry.py.
  !! margin = ug**2 - ucrit**2 [m2/s2]; the three documented variants of the criterion:
  !!   1 TAITEL_DUKLER (rho_g, interface width), 2 BURR53 (rho_g, wetted perimeter),
  !!   3 PRINTED (rho_l, wetted perimeter).
  !! Checks: ucrit of every variant at three void fractions; the exact ratios between variants
  !! (sqrt(rho_l/rho_g) and sqrt(S_l/S_i)); evenness in ug; sign of the margin on both sides of
  !! ucrit; status codes (phase absent, cos(theta) <= 0, invalid form/input); no clipping.
  use mod_kinds, only: wp
  use module_flow_regime, only: stratified_stability_margin
  use mod_void_helpers, only: alpha2gamma
  implicit none
  real(wp), parameter :: PI=acos(-1.0_wp), RL=997.1_wp, RG=2.2e5_wp/343.0_wp**2, D=0.05254_wp, G=9.81_wp
  real(wp), parameter :: TH=-2.0_wp*PI/180
  real(wp) :: al(3), ref(3,3), m, m2, uc(3), gam
  integer :: i, f, st, fails, nchk, code
  al=[0.0746_wp,0.2431_wp,0.559_wp]
  ! columns: TD, BURR53, PRINTED (m/s)
  ref(:,1)=[0.6271894759667829_wp,0.33018027738379896_wp,0.014298780200769084_wp]
  ref(:,2)=[2.2158206775361893_wp,1.4943048091447377_wp,0.06471233287528037_wp]
  ref(:,3)=[6.007540119775735_wp,4.931078357181917_wp,0.21354517641329418_wp]
  fails=0;nchk=0
  do i=1,3
    do f=1,3
      m=stratified_stability_margin(al(i),0.0_wp,RL,RG,TH,D,G,f,st)
      call check(st==0.and.m<0.0_wp,'status/sign at ug=0',i,f)
      uc(f)=sqrt(-m)
      call check(abs(uc(f)-ref(f,i))<=1e-10_wp*ref(f,i),'ucrit against the 40-digit reference',i,f)
      m=stratified_stability_margin(al(i),1.5_wp*uc(f),RL,RG,TH,D,G,f,st)
      m2=stratified_stability_margin(al(i),-1.5_wp*uc(f),RL,RG,TH,D,G,f,code)
      call check(st==0.and.code==0.and.m>0.0_wp.and.m==m2,'unstable above ucrit, even in ug',i,f)
      m=stratified_stability_margin(al(i),0.5_wp*uc(f),RL,RG,TH,D,G,f,st)
      call check(st==0.and.m<0.0_wp,'stable below ucrit',i,f)
    enddo
    gam=alpha2gamma(al(i),1e-14_wp,code)
    call check(code==0,'alpha2gamma',i,0)
    call check(abs(uc(2)/uc(3)-sqrt(RL/RG))<=1e-12_wp*sqrt(RL/RG),'BURR53/PRINTED = sqrt(rho_l/rho_g)',i,0)
    call check(abs(uc(1)/uc(2)-sqrt(PI*gam/sin(PI*gam)))<=1e-9_wp*uc(1)/uc(2),'TD/BURR53 = sqrt(S_l/S_i)',i,0)
  enddo
  m=stratified_stability_margin(0.0_wp,1.0_wp,RL,RG,TH,D,G,1,st);call check(st==2,'alpha=0 -> phase absent',0,0)
  m=stratified_stability_margin(1.0_wp,1.0_wp,RL,RG,TH,D,G,1,st);call check(st==2,'alpha=1 -> phase absent',0,0)
  m=stratified_stability_margin(0.3_wp,1.0_wp,RL,RG,100.0_wp*PI/180,D,G,1,st);call check(st==4,'cos(theta) < 0 is refused',0,0)
  ! exactly vertical in double precision: cos(pi/2) = 6e-17 > 0, ucrit ~ 0, any moving gas is unstable
  m=stratified_stability_margin(0.3_wp,1e-3_wp,RL,RG,PI/2,D,G,1,st);call check(st==4.or.(st==0.and.m>0.0_wp),'vertical: never stratified',0,0)
  m=stratified_stability_margin(0.3_wp,1.0_wp,RL,RG,TH,D,G,4,st);call check(st==1,'unknown form',0,0)
  m=stratified_stability_margin(0.3_wp,1.0_wp,RG,RL,TH,D,G,1,st);call check(st==1,'rho_l <= rho_g',0,0)
  m=stratified_stability_margin(1.2_wp,1.0_wp,RL,RG,TH,D,G,1,st);call check(st==1,'alpha > 1 is refused, not clipped',0,0)
  ! thin gas layer: finite, positive critical velocity down to alpha = 1e-9
  m=stratified_stability_margin(1e-9_wp,0.0_wp,RL,RG,TH,D,G,1,st);call check(st==0.and.m<0.0_wp,'alpha=1e-9',0,0)
  if(fails/=0)then
    write(*,'(a,i0,a,i0)') 'FAIL: test_dynamic_burr ',fails,' of ',nchk
    error stop 1
  endif
  write(*,'(a,i0,a)') 'PASS: test_dynamic_burr (',nchk,' checks)'
contains
  subroutine check(ok,label,i,k)
    logical,intent(in)::ok
    character(*),intent(in)::label
    integer,intent(in)::i,k
    nchk=nchk+1
    if(.not.ok)then
      fails=fails+1;write(*,'(a,1x,a,2i4)') 'FAIL:',label,i,k
    endif
  end subroutine
end program
