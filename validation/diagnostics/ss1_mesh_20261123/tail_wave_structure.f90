program tail_wave_structure
  !! Round 18: characteristic structure of the gas tail of the riser (void wave, field 2).
  !! For riser states (alpha_B, p, u_l) at several inclinations and riser closures:
  !!  * eigenvalues of the flux Jacobian of the solver, lambda2 against u_g;
  !!  * nonlinearity of every field, N_k = d ln|lambda_k| / d ln(q) along its own integral curve
  !!    (q = alpha for the void wave, q = p for the acoustic waves). N = 0: linearly degenerate;
  !!  * integral curve of field 2 from alpha_B down to alpha_B*1e-6 (RK4 in ln alpha): variation
  !!    of lambda2, u_g and p along it, and its liquid end state;
  !!  * liquid state given by the Rankine-Hugoniot conditions of a jump U_B -> pure liquid with
  !!    speed s = u_g(U_B) (gas mass, liquid mass, momentum), against the end of the curve.
  !! A contact discontinuity has N2 = 0, lambda2 constant along the curve (= s) and the curve
  !! coincides with the jump locus.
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
  real(wp) :: thetas(3), alphas(4), uls(2), th, u(3), v(6), lam(3), r(3,3), nk(3), pip
  real(wp) :: uc(3), k1(3), k2(3), k3(3), k4(3), h, la, lam2, dlmax, dpmax, dugmax, vb(6), lamb, sjump, ulrh, plrh, vc(6)
  integer :: ids(2), ic, it, ia, iu, code, k, n, i2
  character(len=12) :: names(2)
  cfg%omega_u=.53_wp;cfg%omega_rho=997.05_wp;cfg%omega_P=101325.0_wp
  cfg%nCl=1498.0_wp*sqrt(cfg%omega_rho/cfg%omega_P)
  cfg%nCg=343.0_wp*sqrt(cfg%omega_rho/cfg%omega_P)
  cfg%nrho_l0=1;cfg%nP_l0=1
  cfg%D_H=D;cfg%AREA=PI*D*D/4;cfg%eps=4.6e-5_wp;cfg%G=G;cfg%Lr=12.546253993197080_wp
  cfg%mu_l=.00089_wp;cfg%mu_g=.0000185_wp;cfg%sigma=.0728_wp
  cfg%tol=1e-13_wp;cfg%tola=1e-13_wp;cfg%maxit=100
  cfg%N_pipe=2;cfg%num_dummy_cells=1;cfg%nCells=6
  cfg%closure_pipe=1;cfg%closure_riser=2;cfg%junction_model='MATCHED'
  call sim%init(cfg)
  pip=cfg%omega_P/(cfg%omega_rho*cfg%omega_u**2)
  ids=[2,3];names=['BENDIKSEN   ','BHAGWAT     ']
  thetas=[0.0407_wp,0.6_wp,1.3_wp];alphas=[0.02_wp,0.1_wp,0.3_wp,0.5_wp];uls=[0.4_wp,1.2_wp]
  write(*,'(a)')'closure,theta_rad,alpha_B,ul_B_m_s,ug_B_m_s,lambda1_m_s,lambda2_m_s,lambda3_m_s,lambda2_minus_ug_m_s,'// &
    'N1,N2,N3,curve_max_rel_dlambda2,curve_max_rel_dp,curve_max_dug_m_s,curve_end_alpha,curve_end_ul_m_s,curve_end_p_Pa,'// &
    'rh_ul_m_s,rh_p_Pa,end_minus_rh_ul_m_s,end_minus_rh_p_Pa,jump_speed_minus_lambda2B_m_s,status'
  do ic=1,2
    do it=1,3
      th=thetas(it)
      do ia=1,4
        do iu=1,2
          call make_state(ids(ic),th,alphas(ia),3.0e5_wp/cfg%omega_P,uls(iu)/cfg%omega_u,u,code)
          if(code/=0)then
            write(*,'(a,",",f7.4,",",f6.3,",",f5.2,",state_failed,",i0)')trim(names(ic)),th,alphas(ia),uls(iu),code;cycle
          endif
          call eig(ids(ic),th,u,vb,lam,r,i2,code)
          if(code/=0)then
            write(*,'(a,",",f7.4,",",f6.3,",",f5.2,",eig_failed,",i0)')trim(names(ic)),th,alphas(ia),uls(iu),code;cycle
          endif
          lamb=lam(i2)
          do k=1,3
            nk(k)=nonlin(ids(ic),th,u,k)
          enddo
          ! integral curve of the void wave, parameter ln(alpha)
          uc=u;n=400;h=-log(1e6_wp)/n;dlmax=0;dpmax=0;dugmax=0;code=0
          do k=1,n
            call rhs(ids(ic),th,uc,k1,code);if(code/=0)exit
            call rhs(ids(ic),th,uc+0.5_wp*h*k1,k2,code);if(code/=0)exit
            call rhs(ids(ic),th,uc+0.5_wp*h*k2,k3,code);if(code/=0)exit
            call rhs(ids(ic),th,uc+h*k3,k4,code);if(code/=0)exit
            uc=uc+h/6*(k1+2*k2+2*k3+k4)
            call eig(ids(ic),th,uc,vc,lam,r,i2,code);if(code/=0)exit
            lam2=lam(i2)
            dlmax=max(dlmax,abs(lam2-lamb)/abs(lamb));dpmax=max(dpmax,abs(vc(4)-vb(4))/vb(4));dugmax=max(dugmax,abs(vc(6)-vb(6)))
          enddo
          ! Rankine-Hugoniot liquid state of the jump U_B -> liquid with s = u_g(U_B)
          sjump=vb(6)
          call rh_liquid(alphas(ia),vb,sjump,ulrh,plrh)
          call eig(ids(ic),th,u,vb,lam,r,i2,k)
          write(*,'(a,",",f7.4,",",f6.3,2(",",f9.5),18(",",es13.5),",",i0)')trim(names(ic)),th,alphas(ia),vb(5)*cfg%omega_u,vb(6)*cfg%omega_u, &
            lam*cfg%omega_u,(lamb-vb(6))*cfg%omega_u,nk,dlmax,dpmax,dugmax*cfg%omega_u,vc(1),vc(5)*cfg%omega_u,vc(4)*cfg%omega_P, &
            ulrh*cfg%omega_u,plrh*cfg%omega_P,(vc(5)-ulrh)*cfg%omega_u,(vc(4)-plrh)*cfg%omega_P,(sjump-lamb)*cfg%omega_u,code
        enddo
      enddo
    enddo
  enddo
contains
  subroutine make_state(cid,theta,alpha,p,ul,uo,code)
    integer,intent(in)::cid
    real(wp),intent(in)::theta,alpha,p,ul
    real(wp),intent(out)::uo(3)
    integer,intent(out)::code
    real(wp)::rl,rg,vv(6),f(3),s(3),a(3,3),ds(3,3),m0,m1,m2,g0,g1
    integer::j
    rl=cfg%nrho_l0+(p-cfg%nP_l0)/cfg%nCl**2;rg=p/cfg%nCg**2
    uo=[(1-alpha)*rl,alpha*rg,(1-alpha)*rl*ul]
    m0=uo(3);call sim%point_state(uo,theta,vv,f,s,a,ds,code,.false.,cid);if(code/=0)return
    g0=vv(5)-ul;m1=m0*1.01_wp+1e-6_wp
    do j=1,60
      uo(3)=m1;call sim%point_state(uo,theta,vv,f,s,a,ds,code,.false.,cid);if(code/=0)return
      g1=vv(5)-ul
      if(abs(g1)<1e-13_wp.or.g1==g0)exit
      m2=m1-g1*(m1-m0)/(g1-g0);m0=m1;g0=g1;m1=m2
    enddo
  end subroutine
  subroutine eig(cid,theta,uu,vv,lamo,ro,i2o,code)
    integer,intent(in)::cid
    real(wp),intent(in)::theta,uu(3)
    real(wp),intent(out)::vv(6),lamo(3),ro(3,3)
    integer,intent(out)::i2o,code
    real(wp)::f(3),s(3),a(3,3),ds(3,3),er(3),ei(3),ev(3,3),t,tv(3)
    integer::i,j
    lamo=0;ro=0;i2o=2
    call sim%point_state(uu,theta,vv,f,s,a,ds,code,.true.,cid);if(code/=0)return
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
  function alpha_of(cid,theta,uu) result(al)
    integer,intent(in)::cid
    real(wp),intent(in)::theta,uu(3)
    real(wp)::al,vv(6),f(3),s(3),a(3,3),ds(3,3)
    integer::c
    call sim%point_state(uu,theta,vv,f,s,a,ds,c,.false.,cid)
    al=vv(1);if(c/=0)al=ieee_value(0.0_wp,ieee_quiet_nan)
  end function
  function p_of(cid,theta,uu) result(pp)
    integer,intent(in)::cid
    real(wp),intent(in)::theta,uu(3)
    real(wp)::pp,vv(6),f(3),s(3),a(3,3),ds(3,3)
    integer::c
    call sim%point_state(uu,theta,vv,f,s,a,ds,c,.false.,cid)
    pp=vv(4);if(c/=0)pp=ieee_value(0.0_wp,ieee_quiet_nan)
  end function
  subroutine rhs(cid,theta,uu,du,code)
    !! dU/d ln(alpha) along the integral curve of the void wave
    integer,intent(in)::cid
    real(wp),intent(in)::theta,uu(3)
    real(wp),intent(out)::du(3)
    integer,intent(out)::code
    real(wp)::vv(6),l(3),rr(3,3),e,da,sc(3)
    integer::i2l
    du=0
    call eig(cid,theta,uu,vv,l,rr,i2l,code);if(code/=0)return
    sc=[uu(1),uu(2),max(abs(uu(3)),uu(1))]
    e=1e-6_wp*minval(sc/max(abs(rr(:,i2l)),1e-300_wp))
    da=(alpha_of(cid,theta,uu+e*rr(:,i2l))-alpha_of(cid,theta,uu-e*rr(:,i2l)))/(2*e)
    if(.not.ieee_is_finite(da).or.da==0.0_wp)then
      code=-31;return
    endif
    du=rr(:,i2l)/da*vv(1)
  end subroutine
  function nonlin(cid,theta,uu,k) result(nn)
    !! d ln|lambda_k| / d ln(q) along the integral curve of field k (q = alpha for k = 2, p otherwise)
    integer,intent(in)::cid,k
    real(wp),intent(in)::theta,uu(3)
    real(wp)::nn,vv(6),l(3),rr(3,3),lp(3),lm(3),e,dq,q,sc(3),vp(6),rp(3,3)
    integer::i2l,c
    nn=ieee_value(0.0_wp,ieee_quiet_nan)
    call eig(cid,theta,uu,vv,l,rr,i2l,c);if(c/=0)return
    sc=[uu(1),uu(2),max(abs(uu(3)),uu(1))]
    e=1e-5_wp*minval(sc/max(abs(rr(:,k)),1e-300_wp))
    call eig(cid,theta,uu+e*rr(:,k),vp,lp,rp,i2l,c);if(c/=0)return
    call eig(cid,theta,uu-e*rr(:,k),vp,lm,rp,i2l,c);if(c/=0)return
    if(k==2)then
      dq=(alpha_of(cid,theta,uu+e*rr(:,k))-alpha_of(cid,theta,uu-e*rr(:,k)))/(2*e);q=vv(1)
    else
      dq=(p_of(cid,theta,uu+e*rr(:,k))-p_of(cid,theta,uu-e*rr(:,k)))/(2*e);q=vv(4)
    endif
    nn=(lp(k)-lm(k))/(2*e)/dq*q/abs(l(k))
  end function
  subroutine rh_liquid(alpha,vv,s,ulq,plq)
    !! liquid side of a jump (alpha, rho_l, u_l, u_g = s at p) -> pure liquid:
    !! rho_L (u_L - s) = (1-alpha) rho_l (u_l - s) = M,  pi_P (p_L - p) = M (u_l - u_L)
    real(wp),intent(in)::alpha,vv(6),s
    real(wp),intent(out)::ulq,plq
    real(wp)::m,rll
    integer::j
    m=(1-alpha)*vv(2)*(vv(5)-s);rll=vv(2);plq=vv(4);ulq=s
    do j=1,30
      ulq=s+m/rll
      plq=vv(4)+m*(vv(5)-ulq)/pip
      rll=cfg%nrho_l0+(plq-cfg%nP_l0)/cfg%nCl**2
    enddo
  end subroutine
end program tail_wave_structure
