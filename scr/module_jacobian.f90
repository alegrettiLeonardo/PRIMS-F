module module_jacobian
  !! Flux derivative on ONE selected closure branch. The EOS equations
  !! determine d(alpha,P)/dU; momentum and the differential of that same
  !! closure determine d(ul,ug)/dU. No denominator clipping is applied.
  use mod_kinds, only: wp, i4
  use module_closure_law, only: Dlei_fechamento_or_ndim_simp, drift_factored_active, drift_q_si, BENDIKSEN_MIRROR
  use, intrinsic :: ieee_arithmetic, only: ieee_is_finite, ieee_value, ieee_quiet_nan
  implicit none
  private
  public :: DFduj
contains
  function DFduj(alpha,rhol,rhog,ul,ug,Cl,Cg,theta,DH,AREA,EPS,G,MUL,MUG,sigma, &
                w_u,w_rho,w_P,tol,status,closure_id,holdup,dul_dU,dug_dU,dj_dU) result(MJF)
    real(wp), intent(in) :: alpha,rhol,rhog,ul,ug,Cl,Cg,theta,DH,AREA,EPS,G,MUL,MUG,sigma
    real(wp), intent(in) :: w_u,w_rho,w_P,tol
    integer(i4), intent(out), optional :: status
    integer(i4), intent(in), optional :: closure_id
    ! Round 27.3 (gas_limit_recovery='FACTORED', closure 2 only): liquid holdup e = U1/rho_l of the state (absent:
    ! 1 - alpha) and, on output, the gradients of u_l, u_g and j with respect to U. With them no caller divides a
    ! row of dF/dU by a phase mass.
    real(wp), intent(in), optional :: holdup
    real(wp), intent(out), optional :: dul_dU(3),dug_dU(3),dj_dU(3)
    real(wp) :: MJF(3,3)
    real(wp) :: fa,frg,frl,fug,ful,fp,ml,mg,dl,dg,eosdet,vdet,vscale,pip
    real(wp) :: da(3),dp(3),dul,dug,rhs_m,rhs_f,dml,dmg
    integer(i4) :: code,j,cid
    MJF=ieee_value(0.0_wp,ieee_quiet_nan)
    if (present(status)) status=1
    if (present(dul_dU)) dul_dU=MJF(1,:)
    if (present(dug_dU)) dug_dU=MJF(1,:)
    if (present(dj_dU)) dj_dU=MJF(1,:)
    if (.not. all(ieee_is_finite([alpha,rhol,rhog,ul,ug,Cl,Cg,w_u,w_rho,w_P]))) return
    cid=2
    if (theta<0.0_wp) cid=1
    if (present(closure_id)) cid=closure_id
    if ((cid==2 .or. cid==BENDIKSEN_MIRROR) .and. drift_factored_active()) then
      call factored_jacobian()
      return
    end if
    if (alpha<=0.0_wp .or. alpha>=1.0_wp .or. min(rhol,rhog,Cl,Cg,w_u,w_rho,w_P)<=0.0_wp) return
    call Dlei_fechamento_or_ndim_simp(alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma, &
                                    w_u,w_rho,tol,fa,frg,frl,fug,ful,closure_id=closure_id,status=code)
    if (code/=0) then
      if (present(status)) status=10+code
      return
    end if
    if (.not. all(ieee_is_finite([fa,frg,frl,fug,ful]))) return
    ml=(1.0_wp-alpha)*rhol; mg=alpha*rhog
    dl=(1.0_wp-alpha)/(Cl*Cl); dg=alpha/(Cg*Cg)
    eosdet=rhol*dg+rhog*dl
    vdet=ml*fug-mg*ful
    vscale=abs(ml*fug)+abs(mg*ful)
    if (eosdet<=tiny(1.0_wp) .or. abs(vdet)<=64.0_wp*epsilon(1.0_wp)*vscale) then
      if (present(status)) status=2
      return
    end if
    da=[-dg,dl,0.0_wp]/eosdet
    dp=[rhog,rhol,0.0_wp]/eosdet
    fp=frl/(Cl*Cl)+frg/(Cg*Cg)
    pip=w_P/(w_rho*w_u*w_u)
    do j=1,3
      dml=0.0_wp; dmg=0.0_wp; rhs_m=0.0_wp
      if (j==1) dml=1.0_wp
      if (j==2) dmg=1.0_wp
      if (j==3) rhs_m=1.0_wp
      rhs_m=rhs_m-ul*dml-ug*dmg
      rhs_f=-fa*da(j)-fp*dp(j)
      dul=(rhs_m*fug-mg*rhs_f)/vdet
      dug=(ml*rhs_f-ful*rhs_m)/vdet
      MJF(1,j)=ul*dml+ml*dul
      MJF(2,j)=ug*dmg+mg*dug
      MJF(3,j)=ul*ul*dml+ug*ug*dmg+2.0_wp*(ml*ul*dul+mg*ug*dug)+pip*dp(j)
    end do
    if (.not. all(ieee_is_finite(MJF))) then
      if (present(status)) status=3
      return
    end if
    if (present(status)) status=0
  contains
    subroutine factored_jacobian()
      !! Round 27.3: dF/dU of the drift-flux system with the relation in the factored form (drift_q_si),
      !!   U1 = e rho_l, U2 = alpha rho_g, u_g = j + e Q, u_l = j - alpha Q, U3 = (U1 + U2) j - W Q, W = alpha e (rho_l - rho_g).
      !! Differentials (dp from the two equations of state, exactly as in the direct form):
      !!   de = dU1/rho_l - e dp/(rho_l Cl^2),  dalpha = dU2/rho_g - alpha dp/(rho_g Cg^2)
      !!   dj = [dU3 - j (dU1 + dU2) + Q dW + W (Q_e de + Q_rl drho_l + Q_rg drho_g)]/(rho_m - W Q_j)
      !!   du_l = dj - Q dalpha - alpha dQ,  du_g = dj + Q de + e dQ,  dQ = Q_j dj + Q_e de + Q_rl drho_l + Q_rg drho_g
      !! The only divisor that can vanish is rho_m - W Q_j = dU3/dj (loss of hyperbolicity): reported as status 2.
      !! Nothing is divided by a phase mass or by e; e = 0 and alpha = 1 are ordinary points.
      real(wp) :: ee,aa,jv,qsi,qj,qe,qrl,qrg,qv,ww,rm,den,deos,ms
      real(wp) :: de(3),dal(3),dpp(3),drl(3),drg(3),dw(3),dqs(3),dj(3),dq(3),dulv(3),dugv(3),e1(3),e2(3),e3(3)
      logical :: kk
      integer(i4) :: cc
      if (min(rhol,rhog,Cl,Cg,w_u,w_rho,w_P)<=0.0_wp) return
      aa=alpha
      ee=1.0_wp-alpha
      if (present(holdup)) ee=holdup
      if (.not.ieee_is_finite(ee)) return
      if (aa<0.0_wp .or. aa>1.0_wp .or. ee<0.0_wp .or. ee>1.0_wp) return
      jv=ee*ul+aa*ug
      ! BENDIKSEN_MIRROR (round 27.3): Q(j, e) = -Q_riser(-j, e) at the mirrored inclination
      ms=merge(-1.0_wp,1.0_wp,cid==BENDIKSEN_MIRROR)
      call drift_q_si(ms*jv*w_u,ee,rhol*w_rho,rhog*w_rho,ms*theta,DH,G,sigma,qsi,qj,qe,qrl,qrg,kk,cc)
      if (cc/=0) then
        if (present(status)) status=10+cc
        return
      end if
      if (kk) then
        if (present(status)) status=14
        return
      end if
      qv=ms*qsi/w_u; qe=ms*qe/w_u; qrl=ms*qrl*w_rho/w_u; qrg=ms*qrg*w_rho/w_u
      e1=[1.0_wp,0.0_wp,0.0_wp]; e2=[0.0_wp,1.0_wp,0.0_wp]; e3=[0.0_wp,0.0_wp,1.0_wp]
      deos=rhol*aa/(Cg*Cg)+rhog*ee/(Cl*Cl)
      if (deos<=tiny(1.0_wp)) then
        if (present(status)) status=2
        return
      end if
      dpp=[rhog,rhol,0.0_wp]/deos
      drl=dpp/(Cl*Cl); drg=dpp/(Cg*Cg)
      de=e1/rhol-ee*drl/rhol
      dal=e2/rhog-aa*drg/rhog
      rm=ee*rhol+aa*rhog
      ww=aa*ee*(rhol-rhog)
      dw=(rhol-rhog)*(ee*dal+aa*de)+aa*ee*(drl-drg)
      dqs=qe*de+qrl*drl+qrg*drg
      den=rm-ww*qj
      if (.not.(den>64.0_wp*epsilon(1.0_wp)*(abs(rm)+abs(ww*qj)))) then
        if (present(status)) status=2
        return
      end if
      dj=(e3-jv*(e1+e2)+qv*dw+ww*dqs)/den
      dq=qj*dj+dqs
      dulv=dj-qv*dal-aa*dq
      dugv=dj+qv*de+ee*dq
      pip=w_P/(w_rho*w_u*w_u)
      ml=ee*rhol; mg=aa*rhog
      MJF(1,:)=ul*e1+ml*dulv
      MJF(2,:)=ug*e2+mg*dugv
      MJF(3,:)=ul*ul*e1+ug*ug*e2+2.0_wp*(ml*ul*dulv+mg*ug*dugv)+pip*dpp
      if (.not. all(ieee_is_finite(MJF))) then
        if (present(status)) status=3
        return
      end if
      if (present(dul_dU)) dul_dU=dulv
      if (present(dug_dU)) dug_dU=dugv
      if (present(dj_dU)) dj_dU=dj
      if (present(status)) status=0
    end subroutine factored_jacobian
  end function DFduj
end module module_jacobian
