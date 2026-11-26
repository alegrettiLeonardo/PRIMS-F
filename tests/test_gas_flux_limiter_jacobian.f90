program test_gas_flux_limiter_jacobian
  !! Round 23 (P1.1): derivative of the LIMITED gas flux, gas_flux_jacobian = PSI (legacy) and EXACT.
  !!
  !! Faces of riser states (Bendiksen) from gas contents 1e-30 to 0.5 (non-dimensional), co- and counter-current
  !! velocities and pressure steps, the same adversarial set as test_gas_flux_limiter. For every face where the
  !! bound is active (psi < 1), with the dissipation frozen at the base pair (as in the LAGGED Newton matrix):
  !!  1. the flux is identically the bound: F2 = beta U2_L (upper) or -beta U2_R (lower);
  !!  2. each column k of the gas row of dF/dUL and dF/dUR is compared with central differences of the SAME
  !!     limited flux at steps h and h/2 (relative to the component); the column is used only when both
  !!     difference quotients agree (no change of branch of the bound or of the argument of beta inside the
  !!     stencil); error = |J - D(h/2)| / max(|D|, scale of the row);
  !!  3. EXACT agrees with the differences to 1e-6 (double) on every resolved column; PSI is reported (it is
  !!     not required to agree: d(psi)/dU is missing);
  !!  4. liquid and momentum rows are identical in both modes; faces without an active bound are identical.
  !! Compiled with wp = real128 (r21_quad_build), the same program is the high-precision reference: steps 1e-12
  !! and errors of the differences ~1e-20.
  use mod_kinds, only: wp
  use module_closure_law, only: STRATIFIED, BENDIKSEN
  use module_config, only: sim_config_t
  use module_simulate_pipe_riser, only: pipeline_riser_simulator_t, gaspos_mode, gaspos_count, gaspos_min_psi, gaspos_info
  implicit none
  real(wp), parameter :: PI=acos(-1.0_wp), D=0.05254_wp, G=9.81_wp, TH=0.8_wp
  real(wp), parameter :: lev(8)=[1e-30_wp,1e-23_wp,1e-18_wp,1e-13_wp,1e-9_wp,1e-5_wp,1e-2_wp,0.5_wp]
  real(wp), parameter :: vel(2,7)=reshape([1.0_wp,1.0_wp, -1.0_wp,-1.0_wp, 0.0_wp,0.0_wp, 1.0_wp,-1.0_wp, &
       -1.0_wp,1.0_wp, 2.0_wp,0.2_wp, -0.2_wp,-2.0_wp],[2,7])
  real(wp), parameter :: prs(2,3)=reshape([2.0_wp,2.0_wp, 2.0_wp,1.98_wp, 1.98_wp,2.0_wp],[2,3])
  type(sim_config_t) :: cfg
  type(pipeline_riser_simulator_t) :: sp_, se_
  real(wp) :: ul(3),ur(3),fm(3),fp(3),dm(3,3),jlp(3,3),jrp(3,3),jle(3,3),jre(3,3),kl(3,3),kr(3,3),fme(3),fpe(3)
  real(wp) :: d1(3),d2(3),h,err_e,err_p,scl,bnd,psi,maxe,maxp,rel
  integer :: i,j,k,m,c0,c1,fails,nchk,nact,ncol,nskip,side,unit
  character(len=256) :: outp
  logical :: dump
  fails=0;nchk=0;nact=0;ncol=0;nskip=0;maxe=0;maxp=0
  rel=merge(1e-12_wp,1e-6_wp,precision(1.0_wp)>20)
  cfg%omega_u=.53_wp;cfg%omega_rho=997.05_wp;cfg%omega_P=101325.0_wp
  cfg%nCl=1498.0_wp*sqrt(cfg%omega_rho/cfg%omega_P)
  cfg%nCg=343.0_wp*sqrt(cfg%omega_rho/cfg%omega_P)
  cfg%nrho_l0=1;cfg%nP_l0=1
  cfg%D_H=D;cfg%AREA=PI*D*D/4;cfg%eps=4.6e-5_wp;cfg%G=G;cfg%Lr=12.546253993197080_wp
  cfg%mu_l=.00089_wp;cfg%mu_g=.0000185_wp;cfg%sigma=.0728_wp
  cfg%tol=1e-13_wp;cfg%tola=1e-13_wp;cfg%maxit=100
  cfg%N_pipe=2;cfg%num_dummy_cells=1;cfg%nCells=6
  cfg%closure_pipe=STRATIFIED;cfg%closure_riser=BENDIKSEN;cfg%junction_model='MATCHED'
  cfg%gas_flux_jacobian='PSI'; call sp_%init(cfg)
  cfg%gas_flux_jacobian='EXACT'; call se_%init(cfg)
  call get_environment_variable('PRIMS_GFJ_DUMP',outp);dump=len_trim(outp)>0
  if(dump)then
    open(newunit=unit,file=trim(outp),status='replace')
    write(unit,'(a)')'face,side,column,J_exact,J_psi,D_h,D_h2,err_exact,err_psi'
  endif
  do m=1,3
    do k=1,7
      do i=1,8
        do j=1,8
          ul=state(prs(1,m),lev(i),vel(1,k));ur=state(prs(2,m),lev(j),vel(2,k))
          ! frozen dissipation of the base pair (the LAGGED Newton matrix uses the same frozen matrix)
          gaspos_mode=0
          call sp_%face_pair(ul,ur,TH,TH,fm,fp,c0,used_dissipation=dm)
          if(c0/=0)cycle
          gaspos_mode=2;gaspos_count=0;gaspos_min_psi=1.0_wp
          call sp_%face_pair(ul,ur,TH,TH,fm,fp,c0,JL=jlp,JR=jrp,KL=kl,KR=kr,dissipation_matrix=dm)
          if(c0/=0)cycle
          psi=1.0_wp;bnd=0.0_wp
          if(gaspos_count>0)then
            psi=gaspos_min_psi;bnd=gaspos_info(5)
          endif
          gaspos_count=0;gaspos_min_psi=1.0_wp
          call se_%face_pair(ul,ur,TH,TH,fme,fpe,c1,JL=jle,JR=jre,KL=kl,KR=kr,dissipation_matrix=dm)
          call check(c1==0.and.all(fme==fm),'EXACT gives the same flux')
          call check(all(jle(1,:)==jlp(1,:)).and.all(jle(3,:)==jlp(3,:)).and.all(jre(1,:)==jrp(1,:)).and.all(jre(3,:)==jrp(3,:)), &
            'liquid and momentum rows identical')
          if(psi>=1.0_wp)then
            call check(all(jle==jlp).and.all(jre==jrp),'inactive bound: identical Jacobians')
            cycle
          endif
          nact=nact+1
          ! the convex combination fpp + psi (G_Roe - fpp) reproduces the bound up to round-off
          call check(abs(fm(2)-bnd)<=64*epsilon(1.0_wp)*max(abs(bnd),abs(gaspos_info(3)),abs(gaspos_info(4))), &
            'active bound: the limited flux is the bound (to round-off)')
          side=merge(1,-1,bnd>0.0_wp)
          scl=max(abs(jle(2,2)),abs(jre(2,2)),maxval(abs(jlp(2,:))),maxval(abs(jrp(2,:))),tiny(1.0_wp))
          call cols(ul,ur,.true.)
          call cols(ul,ur,.false.)
        enddo
      enddo
    enddo
  enddo
  gaspos_mode=0
  if(dump)close(unit)
  call check(nact>0,'the set is adversarial (bound active somewhere)')
  call check(maxe<=1e-6_wp,'EXACT agrees with the differences of the limited flux on every resolved column')
  print '(a,i0,a,i0,a,i0)','active faces ',nact,'  resolved columns ',ncol,'  columns with a branch change in the stencil ',nskip
  print '(a,es10.3,a,es10.3)','max relative error of the gas row: EXACT ',maxe,'  PSI ',maxp
  if(fails==0)then
    print '(a,i0,a)','PASS ',nchk,' checks'
  else
    print '(a,i0,a,i0)','FAILED ',fails,' of ',nchk
    error stop 1
  endif
contains
  subroutine cols(ul_,ur_,left)
    real(wp),intent(in)::ul_(3),ur_(3)
    logical,intent(in)::left
    real(wp)::up(3),um(3),fa(3),fb(3),ga(3),gb(3),je,jp
    integer::q,ca,cb
    do q=1,3
      h=rel*max(abs(merge(ul_(q),ur_(q),left)),merge(1e-30_wp,1e-3_wp,q==2))
      d1=0;d2=0
      up=merge(ul_,ur_,left);um=up;up(q)=up(q)+h;um(q)=um(q)-h
      if(um(2)<0.0_wp)then
        um=merge(ul_,ur_,left);h=0.5_wp*um(2);up=um;up(q)=up(q)+h;um(q)=um(q)-h
      endif
      call flux_at(up,um,left,fa,fb,ca,cb);if(ca/=0.or.cb/=0)then
        nskip=nskip+1;cycle
      endif
      d1(2)=(fa(2)-fb(2))/(2*h)
      up=merge(ul_,ur_,left);um=up;up(q)=up(q)+h/2;um(q)=um(q)-h/2
      call flux_at(up,um,left,ga,gb,ca,cb);if(ca/=0.or.cb/=0)then
        nskip=nskip+1;cycle
      endif
      d2(2)=(ga(2)-gb(2))/h
      je=merge(jle(2,q),jre(2,q),left);jp=merge(jlp(2,q),jrp(2,q),left)
      ! piecewise linear in the bound: the two quotients agree unless the stencil crosses a branch
      if(abs(d1(2)-d2(2))>1e-6_wp*max(abs(d2(2)),scl))then
        nskip=nskip+1;cycle
      endif
      ncol=ncol+1
      err_e=abs(je-d2(2))/max(abs(d2(2)),scl);err_p=abs(jp-d2(2))/max(abs(d2(2)),scl)
      maxe=max(maxe,err_e);maxp=max(maxp,err_p)
      if(dump)write(unit,'(i0,",",i0,",",i0,6(",",es24.15))')nact,side,merge(q,q+3,left),je,jp,d1(2),d2(2),err_e,err_p
    enddo
  end subroutine
  subroutine flux_at(a_,b_,left,fa,fb,ca,cb)
    real(wp),intent(in)::a_(3),b_(3)
    logical,intent(in)::left
    real(wp),intent(out)::fa(3),fb(3)
    integer,intent(out)::ca,cb
    real(wp)::g1(3),g2(3)
    gaspos_count=0
    if(left)then
      call se_%face_pair(a_,ur,TH,TH,fa,g1,ca,dissipation_matrix=dm)
      call se_%face_pair(b_,ur,TH,TH,fb,g2,cb,dissipation_matrix=dm)
    else
      call se_%face_pair(ul,a_,TH,TH,fa,g1,ca,dissipation_matrix=dm)
      call se_%face_pair(ul,b_,TH,TH,fb,g2,cb,dissipation_matrix=dm)
    endif
  end subroutine
  function state(p,m2,uu) result(w)
    real(wp),intent(in)::p,m2,uu
    real(wp)::w(3),rl,rg,al
    rl=cfg%nrho_l0+(p-cfg%nP_l0)/cfg%nCl**2;rg=p/cfg%nCg**2
    al=m2/rg
    w=[(1.0_wp-al)*rl,m2,((1.0_wp-al)*rl+m2)*uu]
  end function
  subroutine check(ok,msg)
    logical,intent(in)::ok
    character(len=*),intent(in)::msg
    nchk=nchk+1
    if(.not.ok)then
      fails=fails+1
      if(fails<=25)print '(a,a)','FAIL: ',msg
    endif
  end subroutine
end program test_gas_flux_limiter_jacobian
