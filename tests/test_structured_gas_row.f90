program test_structured_gas_row
  !! Round 22 (P1.4/P1.5): eigen_gas_row='STRUCTURED'.
  !!
  !! The gas row of A = dF/dU is A(2,:) = u_g e2 + U2 grad(u_g). For an eigenpair (lambda, r) with
  !! lambda /= A22 the gas row of (A - lambda I) r = 0 gives r2 = (A21 r1 + A23 r3)/(lambda - A22) = O(U2).
  !! LAPACK returns r2 of the acoustic vectors with an absolute error eps |r|; with an evanescent gas mass
  !! that error is larger than r2, the gas row of |A| is round-off and the acoustic curves of the junction
  !! can produce a negative gas mass. Checked here, for gas contents from 1e-36 to 0.5 (non-dimensional):
  !!  1. STRUCTURED changes only the gas component of the two acoustic eigenvectors (eigenvalues, the
  !!     other components and the void-wave vector are bitwise those of LAPACK);
  !!  2. the eigenpairs still satisfy A r = lambda r to the tolerance of roe_eigenstructure;
  !!  3. the gas row of (A - lambda I) r is zero RELATIVE to its own terms (component-wise), and the test
  !!     is adversarial: LAPACK violates it for dilute states;
  !!  4. |r2| <= (|A21| + |A23|)/|lambda - A22| for unit vectors: proportional to the gas mass;
  !!  5. the off-diagonal entries of the gas row of |A| divided by the gas mass have a limit: their values
  !!     at two gas levels 1e10 apart agree to 1e-8 (LAPACK: reported, not required);
  !!  6. the Roe gas flux of a face between two dilute states is homogeneous of degree one in the gas scale
  !!     (same test), i.e. its round-off is proportional to the gas mass;
  !!  7. liquid and momentum fluxes change by round-off only (reported, bounded by 1e-11 relative).
  !! With PRIMS_SGR_DUMP=<file> the matrices and both sets of eigenvectors are written for the independent
  !! 60-digit reference of r22_eigen_reference.py.
  use mod_kinds, only: wp
  use module_closure_law, only: STRATIFIED, BENDIKSEN
  use module_config, only: sim_config_t
  use module_simulate_pipe_riser, only: pipeline_riser_simulator_t
  use module_lapack_small, only: dgeev_3x3, structured_gas_row
  use module_roe_solver, only: roe_absA_from_A
  implicit none
  real(wp), parameter :: PI=acos(-1.0_wp), D=0.05254_wp, G=9.81_wp, TH=0.8_wp
  integer, parameter :: NL=10
  real(wp), parameter :: lev(NL)=[1e-36_wp,1e-30_wp,1e-26_wp,1e-20_wp,1e-16_wp,1e-12_wp,1e-8_wp,1e-4_wp,5e-4_wp,1e-3_wp]
  real(wp), parameter :: vel(4)=[1.0_wp,-1.0_wp,0.05_wp,2.5_wp]
  real(wp), parameter :: prs(3)=[2.0_wp,2.9_wp,1.1_wp]
  type(sim_config_t) :: cfg
  type(pipeline_riser_simulator_t) :: sim
  real(wp) :: u(3),v(6),f(3),s(3),a(3,3),ds(3,3),wr0(3),wi0(3),r0(3,3),wr1(3),wi1(3),r1(3,3)
  real(wp) :: ab0(3,3),ab1(3,3),am0,am1,res(3,3),scl,t(3),den,ul(3),ur(3),fm0(3),fp0(3),fm1(3),fp1(3)
  real(wp) :: rat(2,NL),maxlap,maxstr,maxoth,g2a,g2b,fa0,fb0,fa1,fb1,devs,devl,sc
  integer :: i,k,m,j,kv,code,c0,c1,fails,nchk,nviol,ndump,udump,ist,nst,nface
  character(len=512) :: dump
  fails=0;nchk=0;nviol=0;ndump=0;nst=0;nface=0;maxlap=0;maxstr=0;maxoth=0
  cfg%omega_u=.53_wp;cfg%omega_rho=997.05_wp;cfg%omega_P=101325.0_wp
  cfg%nCl=1498.0_wp*sqrt(cfg%omega_rho/cfg%omega_P)
  cfg%nCg=343.0_wp*sqrt(cfg%omega_rho/cfg%omega_P)
  cfg%nrho_l0=1;cfg%nP_l0=1
  cfg%D_H=D;cfg%AREA=PI*D*D/4;cfg%eps=4.6e-5_wp;cfg%G=G;cfg%Lr=12.546253993197080_wp
  cfg%mu_l=.00089_wp;cfg%mu_g=.0000185_wp;cfg%sigma=.0728_wp
  cfg%tol=1e-13_wp;cfg%tola=1e-13_wp;cfg%maxit=100
  cfg%N_pipe=2;cfg%num_dummy_cells=1;cfg%nCells=6
  cfg%closure_pipe=STRATIFIED;cfg%closure_riser=BENDIKSEN;cfg%junction_model='MATCHED'
  call sim%init(cfg)
  call get_environment_variable('PRIMS_SGR_DUMP',dump,status=ist)
  if(ist==0.and.len_trim(dump)>0)then
    open(newunit=udump,file=trim(dump),status='replace');ndump=1
    write(udump,'(a)')'# level pressure velocity | A(9, row-major) | lambda(3) | R_lapack(9) | R_structured(9) | absA_lapack(9) | absA_structured(9)'
  endif
  do m=1,3
    do k=1,4
      rat=0
      do i=1,NL
        u=state(prs(m),lev(i),vel(k))
        call sim%point_state(u,TH,v,f,s,a,ds,code,.true.,BENDIKSEN)
        if(code/=0)cycle
        nst=nst+1
        structured_gas_row=.false.
        call dgeev_3x3(a,wr0,wi0,r0,c0)
        call roe_absA_from_A(a,ab0,am0,c0)
        structured_gas_row=.true.
        call dgeev_3x3(a,wr1,wi1,r1,c1)
        call roe_absA_from_A(a,ab1,am1,c1)
        structured_gas_row=.false.
        call check(c0==0.and.c1==0,'eigen-decomposition evaluates in both modes')
        if(c0/=0.or.c1/=0)cycle
        call check(all(wi0==0.0_wp),'real spectrum')
        call check(all(wr1==wr0).and.all(wi1==wi0),'eigenvalues are those of LAPACK, bitwise')
        call check(all(r1(1,:)==r0(1,:)).and.all(r1(3,:)==r0(3,:)),'liquid and momentum components untouched')
        kv=minloc(abs(wr0-a(2,2)),1)
        call check(r1(2,kv)==r0(2,kv),'void-wave eigenvector untouched')
        res=matmul(a,r1)
        do j=1,3
          res(:,j)=res(:,j)-wr1(j)*r1(:,j)
        enddo
        scl=max(1.0_wp,maxval(abs(a)))*max(1.0_wp,maxval(abs(r1)))
        call check(maxval(abs(res))<=1024*epsilon(1.0_wp)*scl,'A r = lambda r (tolerance of roe_eigenstructure)')
        do j=1,3
          if(j==kv)cycle
          den=wr1(j)-a(2,2)
          t=[a(2,1)*r1(1,j),den*r1(2,j),a(2,3)*r1(3,j)]
          call check(abs(t(1)-t(2)+t(3))<=16*epsilon(1.0_wp)*sum(abs(t)),'gas row of (A - lambda I) r, component-wise (STRUCTURED)')
          call check(abs(r1(2,j))<=(abs(a(2,1))+abs(a(2,3)))/abs(den)*(1+1e-12_wp),'|r2| <= (|A21|+|A23|)/|lambda-A22|')
          t=[a(2,1)*r0(1,j),den*r0(2,j),a(2,3)*r0(3,j)]
          if(abs(t(1)-t(2)+t(3))>16*epsilon(1.0_wp)*sum(abs(t)))nviol=nviol+1
          if(u(2)<1e-6_wp)then
            maxlap=max(maxlap,abs(r0(2,j))/u(2));maxstr=max(maxstr,abs(r1(2,j))/u(2))
          endif
        enddo
        rat(:,i)=[ab1(2,1),ab1(2,3)]/u(2)
        if(ndump==1)write(udump,'(3es12.4,48es26.17e3)')lev(i),prs(m),vel(k),transpose(a),wr0,transpose(r0),transpose(r1),transpose(ab0),transpose(ab1)
      enddo
      ! 5. limit of the scaled gas row of |A|: levels 2 (1e-30) and 4 (1e-20)
      if(all(rat(:,2)/=0.0_wp).and.all(rat(:,4)/=0.0_wp))then
        call check(all(abs(rat(:,2)-rat(:,4))<=1e-8_wp*abs(rat(:,4))),'gas row of |A| proportional to the gas mass (1e-30 vs 1e-20)')
      endif
    enddo
  enddo
  call check(nviol>0,'the set is adversarial (LAPACK violates the component-wise gas row somewhere)')
  ! 6./7. Roe gas flux between two dilute states: homogeneity in the gas scale
  devs=0;devl=0
  do m=1,3
    do k=1,4
      do i=1,2
        sc=merge(1e-30_wp,1e-22_wp,i==1)
        ul=state(prs(m),3.0_wp*sc,vel(k));ur=state(prs(m)*0.985_wp,sc,vel(k)*0.9_wp)
        structured_gas_row=.false.
        call sim%face_pair(ul,ur,TH,TH,fm0,fp0,c0)
        structured_gas_row=.true.
        call sim%face_pair(ul,ur,TH,TH,fm1,fp1,c1)
        structured_gas_row=.false.
        call check(c0==0.and.c1==0,'face evaluates in both modes')
        if(c0/=0.or.c1/=0)cycle
        nface=nface+1
        maxoth=max(maxoth,abs(fm1(1)-fm0(1))/max(abs(fm0(1)),1e-300_wp),abs(fm1(3)-fm0(3))/max(abs(fm0(3)),1e-300_wp))
        if(i==1)then
          fa0=fm0(2)/sc;fa1=fm1(2)/sc
        else
          fb0=fm0(2)/sc;fb1=fm1(2)/sc
          call check(abs(fa1-fb1)<=1e-8_wp*max(abs(fb1),abs(vel(k))),'Roe gas flux homogeneous in the gas scale (STRUCTURED)')
          devs=max(devs,abs(fa1-fb1)/max(abs(fb1),abs(vel(k))));devl=max(devl,abs(fa0-fb0)/max(abs(fb0),abs(vel(k))))
        endif
      enddo
    enddo
  enddo
  call check(maxoth<=1e-11_wp,'liquid and momentum fluxes change by round-off only')
  if(ndump==1)close(udump)
  print '(a,i0,a,i0,a,i0)','states ',nst,'  faces ',nface,'  LAPACK component-wise violations of the gas row ',nviol
  print '(a,es10.3,a,es10.3)','max |r2|/U2 of the acoustic vectors, dilute states: LAPACK ',maxlap,'  STRUCTURED ',maxstr
  print '(a,es10.3,a,es10.3)','scaled Roe gas flux, relative change between gas scales 1e-30 and 1e-22: LAPACK ',devl,'  STRUCTURED ',devs
  print '(a,es10.3)','largest relative change of the liquid/momentum flux between the modes ',maxoth
  if(fails==0)then
    print '(a,i0,a)','PASS ',nchk,' checks'
  else
    print '(a,i0,a,i0)','FAILED ',fails,' of ',nchk
    error stop 1
  endif
contains
  function state(p,m2,uu) result(w)
    !! conservative state at pressure p (non-dimensional) with gas mass m2 and mixture velocity uu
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
end program test_structured_gas_row
