program chexal_alpha_scan
  !! Round 9 (P0.1): logarithmic scan in alpha at FIXED (p, U3) of real junction riser
  !! states (the kinematic-curve coordinates of the T1/seal face, U = ((1-a) rho_l(p),
  !! a p/Cg^2, U3)). Per alpha: point_state with and without Jacobian (status, primitives,
  !! flux), eigenvalues of A = dF/dU, the kinematic-curve field
  !! phi = (grad p . r2, r2_3) / (grad alpha . r2)   [dw/dz = 2 z phi, w = (p, U3)],
  !! Chexal C0 and Vgj (public coefficients), and the closure derivative
  !! (Dlei_fechamento_or_ndim_simp -> chexal_derivatives_si) with its status.
  !! Args: fixture folder (offline_api cfg), input file of 'label theta U1 U2 U3' lines,
  !! output csv. Env as seal_jac_check (closure 5, T1, LIQUID_BRIDGE).
  use offline_api
  use module_closure_law, only: Dlei_fechamento_or_ndim_simp
  use module_chexal_1992, only: chexal_coefficients_si
  use module_lapack_small, only: dgeev_3x3
  implicit none
  character(512)::folder,inp,outp,lab
  real(wp)::th,ub(3),u(3),v(6),f(3),s(3),a(3,3),ds(3,3),wr(3),wi(3),vr(3,3),lam(3),r(3,3)
  real(wp)::p,a_,rl,rg,ga(3),gp(3),den,phi(2),c0,vgj,dfda,d2,d3,d4,d5,lgA
  integer(c_int)::st
  integer::iu,io,ii,k,code,code2,ccode,dcode,idx(3),i,j,tmp
  call get_command_argument(1,folder);call get_command_argument(2,inp);call get_command_argument(3,outp)
  ! Round 10: PRIMS_CHEXAL_CS=1 selects the complex-step Chexal derivatives (closure flag)
  block
    use module_closure_law, only: chexal_derivative_complex_step
    character(len=8)::cs_env
    integer::cs_st
    call get_environment_variable('PRIMS_CHEXAL_CS',cs_env,status=cs_st)
    chexal_derivative_complex_step=(cs_st==0.and.trim(cs_env)=='1')
  end block
  call probe_init(trim(folder),len_trim(folder),1_c_int,st)
  if(st/=0)stop 'probe_init'
  cfg%junction_seal_curve_steps=16
  call sim%init(cfg)
  open(newunit=ii,file=trim(inp),status='old');open(newunit=iu,file=trim(outp),status='replace')
  write(iu,'(a)')'label,theta,alpha,status_jac,status_flux,p,ul,ug,Fg_over_U2,lam1,lam2,lam3,imag_max,phi_p,phi_U3,'// &
    'C0,Vgj_m_s,status_coef,dfda,status_deriv,rhol_SI,rhog_SI,jl_SI,jg_SI'
  do
    read(ii,*,iostat=io)lab,th,ub
    if(io/=0)exit
    call sim%point_state(ub,th,v,f,s,a,ds,code,.false.,cfg%closure_riser)
    if(code/=0)then
      write(*,*)'base state failed ',trim(lab),code;cycle
    endif
    p=v(4)
    do k=0,68
      lgA=-18.0_wp+0.25_wp*k
      a_=10.0_wp**lgA
      rl=cfg%nrho_l0+(p-cfg%nP_l0)/cfg%nCl**2;rg=p/cfg%nCg**2
      u=[(1-a_)*rl,a_*rg,ub(3)]
      call sim%point_state(u,th,v,f,s,a,ds,code,.true.,cfg%closure_riser)
      call sim%point_state(u,th,v,f,s,a,ds,code2,.false.,cfg%closure_riser)
      lam=ieee_value(0.0_wp,ieee_quiet_nan);phi=lam(1:2);c0=lam(1);vgj=c0;dfda=c0;wi=0;ccode=-1;dcode=-1
      if(code==0)then
        call sim%point_state(u,th,v,f,s,a,ds,code,.true.,cfg%closure_riser)
        call dgeev_3x3(a,wr,wi,vr,i)
        idx=[1,2,3]
        do i=1,2
          do j=i+1,3
            if(wr(idx(j))<wr(idx(i)))then
              tmp=idx(i);idx(i)=idx(j);idx(j)=tmp
            endif
          enddo
        enddo
        lam=wr(idx);r=vr(:,idx)
        den=v(2)*v(1)/cfg%nCg**2+v(3)*(1-v(1))/cfg%nCl**2
        ga=[-v(1)/cfg%nCg**2,(1-v(1))/cfg%nCl**2,0.0_wp]/den
        gp=[v(3),v(2),0.0_wp]/den
        phi=[dot_product(gp,r(:,2)),r(3,2)]/dot_product(ga,r(:,2))
      endif
      if(code2==0)then
        call chexal_coefficients_si(v(1),v(2)*cfg%omega_rho,v(3)*cfg%omega_rho,(1-v(1))*v(5)*cfg%omega_u, &
          v(1)*v(6)*cfg%omega_u,th,cfg%D_H,cfg%G,cfg%mu_l,cfg%mu_g,cfg%sigma,c0,vgj,ccode)
        call Dlei_fechamento_or_ndim_simp(v(1),v(2),v(3),v(5),v(6),th,cfg%D_H,cfg%AREA,cfg%eps,cfg%G,cfg%mu_l, &
          cfg%mu_g,cfg%sigma,cfg%omega_u,cfg%omega_rho,cfg%tol,dfda,d2,d3,d4,d5,cfg%closure_riser,dcode)
      endif
      write(iu,'(a,",",es24.16,",",es12.5,",",i0,",",i0,12(",",es24.16),",",i0,",",es24.16,",",i0,4(",",es24.16))') &
        trim(lab),th,a_,code,code2, &
        v(4),v(5),v(6),f(2)/max(u(2),tiny(1.0_wp)),lam,maxval(abs(wi)),phi,c0,vgj,ccode,dfda,dcode, &
        v(2)*cfg%omega_rho,v(3)*cfg%omega_rho,(1-v(1))*v(5)*cfg%omega_u,v(1)*v(6)*cfg%omega_u
    enddo
  enddo
  close(ii);close(iu)
end program chexal_alpha_scan
