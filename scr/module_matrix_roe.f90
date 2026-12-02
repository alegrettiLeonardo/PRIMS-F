module module_matrix_roe
  !! Approximate flux-Jacobian path integral via Gauss-Legendre quadrature.
  !!
  !! This module mirrors:
  !!   calculate_roe_matrix(U_i, U_ip1, ... , num_points, a=0, b=1, ul_prev, ug_prev)
  !!
  !! To keep the core algorithm faithful, the quadrature and interpolation
  !! are implemented directly. Caching is omitted (you can add it later).
  use mod_kinds, only: wp, i4
  use module_find, only: compute_primitive_variables
  use module_jacobian, only: DFduj
  use mod_void_helpers, only: alpha2gamma
  use module_closure_law, only: ui_re_upper
  use, intrinsic :: ieee_arithmetic, only: ieee_is_finite, ieee_value, ieee_quiet_nan
  implicit none
  private

  public :: calculate_roe_matrix

contains

  subroutine gauss_legendre_points(n, a, b, x, w)
    integer(i4), intent(in) :: n
    real(wp), intent(in) :: a, b
    real(wp), intent(out) :: x(n), w(n)
    real(wp) :: half, mid

    half = 0.5_wp*(b-a)
    mid  = 0.5_wp*(a+b)

    select case(n)
    case(1)
      x(1) = 0.0_wp
      w(1) = 2.0_wp
    case(2)
      x = [ -0.5773502691896257_wp, 0.5773502691896257_wp ]
      w = [  1.0_wp, 1.0_wp ]
    case(3)
      x = [ -0.7745966692414834_wp, 0.0_wp, 0.7745966692414834_wp ]
      w = [  0.5555555555555556_wp, 0.8888888888888888_wp, 0.5555555555555556_wp ]
    case(4)
      x = [ -0.8611363115940526_wp, -0.3399810435848563_wp, 0.3399810435848563_wp, 0.8611363115940526_wp ]
      w = [  0.3478548451374539_wp,  0.6521451548625461_wp, 0.6521451548625461_wp, 0.3478548451374539_wp ]
    case(5)
      x = [ -0.9061798459386640_wp, -0.5384693101056831_wp, 0.0_wp, 0.5384693101056831_wp, 0.9061798459386640_wp ]
      w = [  0.2369268850561891_wp,  0.4786286704993665_wp, 0.5688888888888889_wp, 0.4786286704993665_wp, 0.2369268850561891_wp ]
    case default
      x=ieee_value(0.0_wp,ieee_quiet_nan)
      w=x
      return
    end select

    ! transform [-1,1] -> [a,b]
    x = mid + half * x
    w = half * w
  end subroutine gauss_legendre_points


  function calculate_roe_matrix(U_i,U_ip1,Cl,Cg,theta,rho_l0,P_l0,D,AREA,EPS,G,MUL,MUG,sigma,njl_ref, &
                                w_u,w_rho,w_P,tol,tola,num_points,a,b,ul_prev,ug_prev,status,fixed_regime,closure_id,theta_right, &
                                split_stratified) result(RoeA)
    !! Quadrature of dF/dU on the conservative segment. The closure branch
    !! is selected once and held fixed at every node. This is an approximate
    !! path integral, not an exact algebraic Roe average for a general closure.
    !! With theta_right present, use the augmented segment (U(t),theta(t)).
    !! Abar=int F_U dt is only the dissipative approximation. For varying theta,
    !! F_R-F_L=Abar*(U_R-U_L)+int F_theta dt*(theta_R-theta_L), not Abar*dU.
    !! Endpoint physical fluxes must retain their own geometry.
    real(wp), intent(in) :: U_i(3),U_ip1(3),Cl,Cg,theta,rho_l0,P_l0
    real(wp), intent(in) :: D,AREA,EPS,G,MUL,MUG,sigma,njl_ref,w_u,w_rho,w_P,tol,tola
    integer(i4), intent(in) :: num_points
    real(wp), intent(in), optional :: a,b,ul_prev,ug_prev,theta_right
    integer(i4), intent(out), optional :: status
    integer(i4), intent(in), optional :: fixed_regime,closure_id
    ! Round 13 (roe_path_quadrature='SPLIT'): for the stratified closure (closure id 1), locate
    ! the regime switches crossed by the path and integrate each smooth piece with the same
    ! Gauss rule. The exact path integral of a piecewise-continuous dF/dU is continuous in the
    ! end states; the fixed-node rule is not. Absent or .false.: the legacy rule, untouched.
    logical, intent(in), optional :: split_stratified
    real(wp) :: e0(5),e1(5),em(5),brk(7),ta,tb,tm,ea,len_k,tswap
    integer(i4) :: nb,kb,ie,itb,jb
    logical :: do_split
    real(wp) :: RoeA(3,3),aa,bb,xi(5),wi(5),t,Ux(3),partial(3,3),Jmat(3,3)
    real(wp) :: alpha_i,rho_l_i,rho_g_i,P_i,u_l_i,u_g_i,ul_seed,ug_seed,theta_end,theta_node,hold_i
    integer(i4) :: idx,j,cid,code
    logical :: have_history
    RoeA=ieee_value(0.0_wp,ieee_quiet_nan)
    if (present(status)) status=1
    if (num_points<1 .or. num_points>5) return
    if (present(ul_prev).neqv.present(ug_prev)) return
    have_history=present(ul_prev)
    if(have_history)then
      if(.not.all(ieee_is_finite([ul_prev,ug_prev])))return
      ul_seed=ul_prev;ug_seed=ug_prev
    endif
    if (.not. all(ieee_is_finite(U_i)) .or. .not. all(ieee_is_finite(U_ip1))) return
    theta_end=theta
    if (present(theta_right)) theta_end=theta_right
    if (.not. all(ieee_is_finite([theta,theta_end]))) return
    aa=0.0_wp; bb=1.0_wp
    if (present(a)) aa=a
    if (present(b)) bb=b
    if (.not. all(ieee_is_finite([aa,bb]))) return
    if (bb<=aa) return
    cid=2
    if (theta<0.0_wp) cid=1
    if (present(fixed_regime)) then
      select case(fixed_regime)
      case(0)
        cid=1
      case(1)
        cid=2
      case default
        return
      end select
    end if
    if (present(closure_id)) cid=closure_id
    call gauss_legendre_points(num_points,aa,bb,xi(:num_points),wi(:num_points))
    partial=0.0_wp
    do_split=.false.
    if(present(split_stratified))do_split=split_stratified.and.cid==1
    if(do_split)then
      nb=2;brk(1)=0.0_wp;brk(2)=1.0_wp
      call indicators(0.0_wp,e0)
      if(code/=0)then
        if(present(status))status=300+code
        return
      endif
      call indicators(1.0_wp,e1)
      if(code/=0)then
        if(present(status))status=300+code
        return
      endif
      do ie=1,5
        if(.not.(e0(ie)*e1(ie)<0.0_wp))cycle
        ta=0.0_wp;tb=1.0_wp;ea=e0(ie)
        do itb=1,60
          tm=0.5_wp*(ta+tb)
          if(.not.(tm>ta.and.tm<tb))exit
          call indicators(tm,em)
          if(code/=0)then
            if(present(status))status=300+code
            return
          endif
          if(em(ie)==0.0_wp)then
            ta=tm;tb=tm;exit
          else if(em(ie)*ea<0.0_wp)then
            tb=tm
          else
            ta=tm;ea=em(ie)
          endif
        enddo
        nb=nb+1;brk(nb)=0.5_wp*(ta+tb)
      enddo
      do kb=2,nb                      ! insertion sort of the break points
        do jb=kb,2,-1
          if(brk(jb)<brk(jb-1))then
            tswap=brk(jb);brk(jb)=brk(jb-1);brk(jb-1)=tswap
          endif
        enddo
      enddo
      do kb=1,nb-1
        len_k=brk(kb+1)-brk(kb)
        if(.not.(len_k>0.0_wp))cycle
        do j=1,num_points
          t=brk(kb)+len_k*((xi(j)-aa)/(bb-aa))
          Ux=U_i+t*(U_ip1-U_i)
          theta_node=theta+t*(theta_end-theta)
          if(have_history)then
            call recover_at_node(ul_seed,ug_seed)
          else
            call recover_at_node()
          endif
          if (code/=0) then
            if (present(status)) status=10+code
            return
          end if
          ul_seed=u_l_i; ug_seed=u_g_i; have_history=.true.
          Jmat=DFduj(alpha_i,rho_l_i,rho_g_i,u_l_i,u_g_i,Cl,Cg,theta_node,D,AREA,EPS,G,MUL,MUG,sigma, &
                     w_u,w_rho,w_P,tol,status=code,closure_id=cid,holdup=hold_i)
          if (code/=0) then
            if (present(status)) status=100+code
            return
          end if
          partial=partial+len_k*wi(j)/(bb-aa)*Jmat
        end do
      end do
      if (.not. all(ieee_is_finite(partial))) return
      RoeA=partial
      if (present(status)) status=0
      return
    endif
    do j=1,num_points
      t=(xi(j)-aa)/(bb-aa)
      Ux=U_i+t*(U_ip1-U_i)
      theta_node=theta+t*(theta_end-theta)
      if(have_history)then
        call recover_at_node(ul_seed,ug_seed)
      else
        ! The first node must resolve the same ambiguity as direct recovery.
        call recover_at_node()
      endif
      if (code/=0) then
        if (present(status)) status=10+code
        return
      end if
      ul_seed=u_l_i; ug_seed=u_g_i; have_history=.true.
      Jmat=DFduj(alpha_i,rho_l_i,rho_g_i,u_l_i,u_g_i,Cl,Cg,theta_node,D,AREA,EPS,G,MUL,MUG,sigma, &
                 w_u,w_rho,w_P,tol,status=code,closure_id=cid,holdup=hold_i)
      if (code/=0) then
        if (present(status)) status=100+code
        return
      end if
      ! Normalized path weights: arbitrary [a,b] parameterizations must give
      ! the same average as [0,1], including when the interval length is not 1.
      partial=partial+wi(j)/(bb-aa)*Jmat
    end do
    if (.not. all(ieee_is_finite(partial))) return
    RoeA=partial
    if (present(status)) status=0
  contains
    subroutine indicators(tt,e)
      !! Signed distances to the switches of the stratified closure at path parameter tt:
      !! [Re_g-2000, Re_g-2300, Re_l-2000, Re_l-2200, Re_l-2300] (same definition as the T1
      !! PIECEWISE curve, t1s_regime). Sets the host status 'code'; the history seeds of the
      !! node loop are not touched.
      real(wp),intent(in)::tt
      real(wp),intent(out)::e(5)
      real(wp)::gam,gi,dg,dl,reg,rel
      integer::ic
      e=0.0_wp
      Ux=U_i+tt*(U_ip1-U_i)
      theta_node=theta+tt*(theta_end-theta)
      if(present(ul_prev))then
        call recover_at_node(ul_prev,ug_prev)
      else
        call recover_at_node()
      endif
      if(code/=0)return
      gam=alpha2gamma(alpha_i,1e-13_wp,ic)
      if(ic/=0)then
        code=50+ic;return
      endif
      gi=sin(acos(-1.0_wp)*gam)/acos(-1.0_wp)
      dg=alpha_i*D/(1.0_wp-gam+gi);dl=(1.0_wp-alpha_i)*D/gam
      reg=rho_g_i*w_rho*abs(u_g_i)*w_u*dg/MUG
      rel=rho_l_i*w_rho*abs(u_l_i)*w_u*dl/MUL
      e=[reg-2000.0_wp,reg-2300.0_wp,rel-2000.0_wp,rel-ui_re_upper(),rel-2300.0_wp]
    end subroutine indicators
    subroutine recover_at_node(liquid_history,gas_history)
      real(wp),optional,intent(in)::liquid_history,gas_history
      call compute_primitive_variables(Ux(1),Ux(2),Ux(3),theta_node,Cg,Cl,rho_l0,P_l0,D,AREA,EPS,G, &
            MUL,MUG,sigma,njl_ref,w_u,w_rho,tol,tola,100_i4,alpha_i,rho_l_i,rho_g_i,P_i,u_l_i,u_g_i,idx, &
            ul_prev=liquid_history,ug_prev=gas_history,status=code,closure_id=cid,holdup=hold_i)
    end subroutine
  end function calculate_roe_matrix
end module module_matrix_roe
