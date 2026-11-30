program void_wave_ef104
  !! Round 19 (P0.6): the void wave of the riser on the REAL system of the solver (Bendiksen
  !! closure, compressible liquid, ideal gas) against Evje & Flatten (2007), SIAM J. Appl. Math. 67,
  !! Eq. (104): for the Zuber-Findlay slip v_g = K j + S with a COMPRESSIBLE liquid,
  !!     lambda_m = v_g - K alpha_g alpha_l (d rho_l/dp) (v_g - v_l)^3 + O(eps^5),
  !! and lambda_m = v_g exactly only for an incompressible liquid (Eqs. 65-66: the material field is
  !! then linearly degenerate). Here:
  !!   * lambda_2 - u_g from the eigenvalues of the flux Jacobian of the solver (point_state);
  !!   * the prediction of Eq. (104) with K = C_d of the Bendiksen branch and d rho_l/dp = 1/c_l^2;
  !!   * the genuine-nonlinearity measure  grad_U(lambda_2) . r_2  (r_2 normalised so that
  !!     d alpha = 1 along it) and N_2 = d ln|lambda_2| / d ln alpha along the integral curve;
  !!   * the same with the liquid sound speed multiplied by 10 and by 100 (the deviation must fall
  !!     as 1/c_l^2 if Eq. (104) is the mechanism): linear degeneracy is recovered only in the limit.
  !! Output: CSV on stdout.
  use, intrinsic :: ieee_arithmetic
  use mod_kinds, only: wp
  use module_config, only: sim_config_t
  use module_simulate_pipe_riser, only: pipeline_riser_simulator_t
  use module_lapack_small, only: dgeev_3x3
  implicit none
  real(wp), parameter :: PI=acos(-1.0_wp), D=0.05254_wp, G=9.81_wp
  type(sim_config_t) :: cfg
  type(pipeline_riser_simulator_t) :: sim
  real(wp), parameter :: thetas(3)=[0.0407_wp,0.6_wp,1.3_wp], alphas(5)=[0.02_wp,0.1_wp,0.3_wp,0.5_wp,0.7_wp]
  real(wp), parameter :: uls(3)=[0.4_wp,1.2_wp,-0.5_wp], pbar(2)=[1.5_wp,3.0_wp], clf(3)=[1.0_wp,10.0_wp,100.0_wp]
  real(wp) :: th,u(3),v(6),lam(3),r(3,3),cl,kk,ef,dlam,n2,gl,jj,fr
  integer :: ic,it,ia,iu,ip,code,i2
  write(*,'(a)')'cl_factor,theta_rad,p_bar,alpha,ul_m_s,ug_m_s,froude_j,K,lambda2_minus_ug_m_s,ef104_m_s,ratio,'// &
    'grad_lambda2_dot_r2_m_s,N2,status'
  do ic=1,3
    cl=1498.0_wp*clf(ic)
    cfg%omega_u=.53_wp;cfg%omega_rho=997.05_wp;cfg%omega_P=101325.0_wp
    cfg%nCl=cl*sqrt(cfg%omega_rho/cfg%omega_P)
    cfg%nCg=343.0_wp*sqrt(cfg%omega_rho/cfg%omega_P)
    cfg%nrho_l0=1;cfg%nP_l0=1
    cfg%D_H=D;cfg%AREA=PI*D*D/4;cfg%eps=4.6e-5_wp;cfg%G=G;cfg%Lr=12.546253993197080_wp
    cfg%mu_l=.00089_wp;cfg%mu_g=.0000185_wp;cfg%sigma=.0728_wp
    cfg%tol=1e-13_wp;cfg%tola=1e-13_wp;cfg%maxit=100
    cfg%N_pipe=2;cfg%num_dummy_cells=1;cfg%nCells=6
    cfg%closure_pipe=1;cfg%closure_riser=2;cfg%junction_model='MATCHED'
    call sim%init(cfg)
    do it=1,3
      th=thetas(it)
      do ip=1,2
        do ia=1,5
          do iu=1,3
            call make_state(th,alphas(ia),pbar(ip)*1e5_wp/cfg%omega_P,uls(iu)/cfg%omega_u,u,code)
            if(code==0)call eig(th,u,v,lam,r,i2,code)
            if(code/=0)then
              write(*,'(f6.1,",",f7.4,",",f4.1,",",f5.2,",",f6.2,",,,,,,,,,",i0)')clf(ic),th,pbar(ip),alphas(ia),uls(iu),code
              cycle
            endif
            dlam=(lam(i2)-v(6))*cfg%omega_u
            jj=((1-v(1))*v(5)+v(1)*v(6))*cfg%omega_u;fr=abs(jj)/sqrt(G*D)
            kk=1.05_wp+0.15_wp*sin(th);if(fr>=3.5_wp)kk=1.2_wp
            ef=-kk*v(1)*(1-v(1))/cl**2*((v(6)-v(5))*cfg%omega_u)**3
            call nonlin(th,u,gl,n2)
            write(*,'(f6.1,",",f7.4,",",f4.1,",",f5.2,",",f6.2,",",f10.6,",",f8.4,",",f7.4,5(",",es14.6),",",i0)') &
              clf(ic),th,pbar(ip),alphas(ia),uls(iu),v(6)*cfg%omega_u,fr,kk,dlam,ef,dlam/ef,gl*cfg%omega_u,n2,code
          enddo
        enddo
      enddo
    enddo
  enddo
contains
  subroutine make_state(theta,alpha,p,ul,uo,code)
    real(wp),intent(in)::theta,alpha,p,ul
    real(wp),intent(out)::uo(3)
    integer,intent(out)::code
    real(wp)::rl,rg,vv(6),f(3),s(3),a(3,3),ds(3,3),m0,m1,m2,g0,g1
    integer::j
    rl=cfg%nrho_l0+(p-cfg%nP_l0)/cfg%nCl**2;rg=p/cfg%nCg**2
    uo=[(1-alpha)*rl,alpha*rg,(1-alpha)*rl*ul]
    m0=uo(3);call sim%point_state(uo,theta,vv,f,s,a,ds,code,.false.,2);if(code/=0)return
    g0=vv(5)-ul;m1=m0*1.01_wp+1e-6_wp
    do j=1,60
      uo(3)=m1;call sim%point_state(uo,theta,vv,f,s,a,ds,code,.false.,2);if(code/=0)return
      g1=vv(5)-ul
      if(abs(g1)<1e-13_wp.or.g1==g0)exit
      m2=m1-g1*(m1-m0)/(g1-g0);m0=m1;g0=g1;m1=m2
    enddo
  end subroutine
  subroutine eig(theta,uu,vv,lamo,ro,i2o,code)
    real(wp),intent(in)::theta,uu(3)
    real(wp),intent(out)::vv(6),lamo(3),ro(3,3)
    integer,intent(out)::i2o,code
    real(wp)::f(3),s(3),a(3,3),ds(3,3),er(3),ei(3),ev(3,3),t,tv(3)
    integer::i,j
    lamo=0;ro=0;i2o=2
    call sim%point_state(uu,theta,vv,f,s,a,ds,code,.true.,2);if(code/=0)return
    call dgeev_3x3(a,er,ei,ev,code);if(code/=0)return
    if(maxval(abs(ei))>1e-12_wp*maxval(abs(er)))then
      code=-7;return
    endif
    do i=1,2
      do j=i+1,3
        if(er(j)<er(i))then
          t=er(i);er(i)=er(j);er(j)=t;tv=ev(:,i);ev(:,i)=ev(:,j);ev(:,j)=tv
        endif
      enddo
    enddo
    lamo=er;ro=ev
  end subroutine
  function alpha_of(theta,uu) result(al)
    real(wp),intent(in)::theta,uu(3)
    real(wp)::al,vv(6),f(3),s(3),a(3,3),ds(3,3)
    integer::c
    call sim%point_state(uu,theta,vv,f,s,a,ds,c,.false.,2)
    al=vv(1);if(c/=0)al=ieee_value(0.0_wp,ieee_quiet_nan)
  end function
  subroutine nonlin(theta,uu,gdot,nn)
    !! gdot = d lambda_2 / d alpha along r_2 (nondimensional speed per unit void fraction),
    !! nn = d ln|lambda_2| / d ln alpha
    real(wp),intent(in)::theta,uu(3)
    real(wp),intent(out)::gdot,nn
    real(wp)::vv(6),l(3),rr(3,3),lp(3),lm(3),e,dq,sc(3),vp(6),rp(3,3)
    integer::i2l,c
    gdot=ieee_value(0.0_wp,ieee_quiet_nan);nn=gdot
    call eig(theta,uu,vv,l,rr,i2l,c);if(c/=0)return
    sc=[uu(1),uu(2),max(abs(uu(3)),uu(1))]
    e=1e-5_wp*minval(sc/max(abs(rr(:,2)),1e-300_wp))
    call eig(theta,uu+e*rr(:,2),vp,lp,rp,i2l,c);if(c/=0)return
    call eig(theta,uu-e*rr(:,2),vp,lm,rp,i2l,c);if(c/=0)return
    dq=(alpha_of(theta,uu+e*rr(:,2))-alpha_of(theta,uu-e*rr(:,2)))/(2*e)
    gdot=(lp(2)-lm(2))/(2*e)/dq
    nn=gdot*vv(1)/abs(l(2))
  end subroutine
end program void_wave_ef104
