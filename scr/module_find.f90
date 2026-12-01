module module_find
  !! Conservative recovery with exact mass/momentum identities and explicit
  !! failures. The regime index (0=stratified, 1=drift flux) is NOT a status.
  !! EOS: rho_g=P/Cg**2, rho_l=rho_l0+(P-P_l0)/Cl**2.
  use mod_kinds, only: wp, i4
  use module_closure_law, only: lei_fechamento_or_ndim_simp, CdUd_bendiksen,CdUd_bhagwat,is_chexal,chexal_branch_id, &
    drift_extension_active, drift_factored_active, drift_q_si, evanescent_liquid_ablation, BENDIKSEN_MIRROR
  use module_chexal_1992, only: chexal_recover_velocities
  use, intrinsic :: ieee_arithmetic, only: ieee_is_finite, ieee_value, ieee_quiet_nan
  implicit none
  private
  public :: compute_primitive_variables, pressure_fun_uj, alpha_fun_uj, set_stability_params
  public :: PRIMITIVE_OK, PRIMITIVE_DOMAIN, PRIMITIVE_EOS, PRIMITIVE_CLOSURE
  public :: PRIMITIVE_NO_ROOT, PRIMITIVE_SINGULAR, PRIMITIVE_UNSUPPORTED_SWITCH
  public :: PRIMITIVE_ROOT_SEARCH_FAILURE, PRIMITIVE_NO_PHYSICAL_ROOT, PRIMITIVE_INADMISSIBLE_ROOT
  integer(i4), parameter :: PRIMITIVE_OK=0, PRIMITIVE_DOMAIN=1, PRIMITIVE_EOS=2
  integer(i4), parameter :: PRIMITIVE_CLOSURE=3, PRIMITIVE_ROOT_SEARCH_FAILURE=4, PRIMITIVE_SINGULAR=5
  integer(i4), parameter :: PRIMITIVE_NO_ROOT=PRIMITIVE_ROOT_SEARCH_FAILURE ! Legacy name for an unproved search failure.
  integer(i4), parameter :: PRIMITIVE_NO_PHYSICAL_ROOT=7, PRIMITIVE_INADMISSIBLE_ROOT=8
  integer(i4), parameter :: PRIMITIVE_UNSUPPORTED_SWITCH=6
  logical, save :: requested_unqualified_switch=.false.
  ! Round 27 (opt-in, namelist recovery_root_test='BRACKET'): termination of the bracketed scalar search of the
  ! velocity recovery. Legacy ('RESIDUAL', .false.): when the sign-change bracket shrinks below xtol the root is
  ! accepted only if |f| <= ftol, otherwise ROOT_SEARCH_FAILURE. Where the residual is steep (the Bendiksen LINEAR
  ! transition band is 20-30x steeper than the branches) and the root sits at a corner of the band, the Newton
  ! derivative straddles the corner, the bracket collapses to xtol with |f| ~ 1e-12 > ftol ~ 1e-12..1e-13 although
  ! |f| ~ 1e-15 is reached at the representable root (round 27, family A, 18 of 18 recorded failures). 'BRACKET':
  ! after 30 iterations the bracket must halve every two iterations (bisection otherwise) and, at xtol, bisection continues
  ! until |f| <= ftol or the bracket ends are adjacent floating-point numbers; the end with the smaller |f| is then
  ! the best representable root. Never less precise than the legacy test. Same equations, same root.
  logical, public, save :: recovery_bracket_refine=.false.
contains
  subroutine set_stability_params(si_on_in,si_off_in,enable_hysteresis,enable_switch)
    !! Retained source compatibility. The reference model fixes the pipe
    !! closure. An unqualified empirical switching criterion is not activated
    !! by changing its hysteresis thresholds. Explicit enable_switch returns
    !! status 6 at recovery until a traceable criterion is supplied.
    real(wp), intent(in), optional :: si_on_in,si_off_in
    logical, intent(in), optional :: enable_hysteresis,enable_switch
    if (present(enable_switch)) requested_unqualified_switch=enable_switch
  end subroutine set_stability_params

  pure real(wp) function pressure_fun_uj(u1,u2,Cg,Cl,rho_l0,P_l0,u1_lo) result(P)
    !! Round 12 (opt-in u1_storage='DELTA'): u1_lo is the low-order word of the liquid mass,
    !! U1 = u1 + u1_lo exactly (|u1_lo| <= ulp(u1)/2). In a nearly pure-liquid cell
    !! p = Cl^2 (U1 - a + ...) and a - u1 is exact (Sterbenz), so the only loss of the
    !! standard path is the storage quantum of u1 itself (Cl^2 ulp(u1)); subtracting u1_lo
    !! from the already-cancelled difference keeps the small increment. Absent: unchanged.
    real(wp), intent(in) :: u1,u2,Cg,Cl,rho_l0,P_l0
    real(wp), intent(in), optional :: u1_lo
    real(wp) :: a,b,q,disc,y
    P=ieee_value(0.0_wp,ieee_quiet_nan)
    if (.not. all(ieee_is_finite([u1,u2,Cg,Cl,rho_l0,P_l0]))) return
    if (min(u1,u2)<0.0_wp .or. u1+u2<=0.0_wp .or. min(Cg,Cl,rho_l0)<=0.0_wp) return
    a=rho_l0-P_l0/(Cl*Cl)
    if (a<=0.0_wp) return
    q=u2*(Cg/Cl)**2
    if (present(u1_lo)) then
      b=((a-u1)-u1_lo)-q
    else
      b=a-u1-q
    end if
    disc=hypot(b,2.0_wp*sqrt(a)*sqrt(q))
    if (b>=0.0_wp) then
      if (b+disc<=0.0_wp) return
      y=2.0_wp*a*(q/(b+disc))
    else
      y=0.5_wp*(disc-b)
    end if
    if (y<=0.0_wp) return
    P=y*Cl*Cl
  end function pressure_fun_uj

  pure real(wp) function alpha_fun_uj(u1,u2,Cg,Cl,rho_l0,P_l0,tol) result(alpha)
    !! tol is retained for compatibility; a small positive gas mass is never
    !! silently replaced by a gas-free state.
    real(wp), intent(in) :: u1,u2,Cg,Cl,rho_l0,P_l0,tol
    real(wp) :: P
    alpha=ieee_value(0.0_wp,ieee_quiet_nan)
    P=pressure_fun_uj(u1,u2,Cg,Cl,rho_l0,P_l0)
    if (.not. ieee_is_finite(P)) return
    if (u2==0.0_wp) then
      alpha=0.0_wp
    else if (u1==0.0_wp) then
      alpha=1.0_wp
    else
      alpha=u2/(P/(Cg*Cg))
      if (alpha<=0.0_wp .or. alpha>=1.0_wp) alpha=ieee_value(0.0_wp,ieee_quiet_nan)
    end if
  end function alpha_fun_uj

  subroutine compute_primitive_variables(u1,u2,u3,theta,Cg,Cl,rho_l0,P_l0,D,AREA,EPS,G,MUL,MUG,sigma,njl_ref, &
                  w_u,w_rho,tol,tola,maxit,alpha,rhol,rhog,P,ul,ug,index,idx_prev,ul_prev,ug_prev, &
                  status,fixed_regime,closure_id,u1_lo,holdup,jmix)
    real(wp), intent(in), optional :: u1_lo   ! round 12: low-order word of u1 (pressure only)
    ! Round 27.3: liquid holdup e = u1/rho_l (full relative accuracy at any e; 1 - alpha loses it below ~1e-8) and
    ! volumetric flux j = e u_l + alpha u_g of the recovered state (outputs only; nothing else changes when absent)
    real(wp), intent(out), optional :: holdup,jmix
    real(wp), intent(in) :: u1,u2,u3,theta,Cg,Cl,rho_l0,P_l0,D,AREA,EPS,G,MUL,MUG,sigma,njl_ref
    real(wp), intent(in) :: w_u,w_rho,tol,tola
    integer(i4), intent(in) :: maxit
    real(wp), intent(out) :: alpha,rhol,rhog,P,ul,ug
    integer(i4), intent(out) :: index
    integer(i4), intent(in), optional :: idx_prev,fixed_regime,closure_id
    real(wp), intent(in), optional :: ul_prev,ug_prev
    integer(i4), intent(out), optional :: status
    real(wp) :: nan,x,fx,xlo,xhi,flo,fhi,width,h,fp,fm,deriv,xnew,dx,xtol,ftol,scale,wb1,wb2,lmac
    real(wp) :: c0,ud,det,ds,ul_try,ug_try,fr,vol,ul_seed,ug_seed,velocity_upper,hplus,hminus,endpoint_tol,efac
    integer(i4) :: cid,code,it,expansion
    logical :: solve_gas,bracketed
    nan=ieee_value(0.0_wp,ieee_quiet_nan)
    alpha=nan; rhol=nan; rhog=nan; P=nan; ul=nan; ug=nan
    index=-1
    if (present(status)) status=PRIMITIVE_DOMAIN
    if (.not. all(ieee_is_finite([u1,u2,u3,theta,Cg,Cl,rho_l0,P_l0,w_u,w_rho,tol,tola]))) return
    if (min(u1,u2)<0.0_wp .or. u1+u2<=0.0_wp .or. min(Cg,Cl,w_u,w_rho)<=0.0_wp) return
    if (maxit<=0) return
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
    if (cid<1 .or. (cid>7 .and. cid/=BENDIKSEN_MIRROR)) return
    if (cid==BENDIKSEN_MIRROR .and. .not.drift_factored_active()) return
    if(is_chexal(cid))then
      if(.not.all(ieee_is_finite([D,AREA])).or.D<=0.0_wp.or.AREA<=0.0_wp)return
      if(abs(AREA-acos(-1.0_wp)*D**2/4.0_wp)>1e-6_wp*AREA)return
    endif
    index=1
    if (cid==1) index=0
    if (requested_unqualified_switch .and. theta<0.0_wp .and. &
        .not. present(fixed_regime) .and. .not. present(closure_id)) then
      if (present(status)) status=PRIMITIVE_UNSUPPORTED_SWITCH
      return
    end if
    if (present(status)) status=PRIMITIVE_EOS
    P=pressure_fun_uj(u1,u2,Cg,Cl,rho_l0,P_l0,u1_lo)
    if (.not. ieee_is_finite(P)) return
    rhog=P/(Cg*Cg)
    rhol=rho_l0+(P-P_l0)/(Cl*Cl)
    if (.not. all(ieee_is_finite([rhog,rhol]))) return
    if (min(rhol,rhog)<=0.0_wp) return
    if (present(holdup)) holdup=min(u1/rhol,1.0_wp)
    if (present(jmix)) jmix=nan
    if (u2==0.0_wp .and. cid/=BENDIKSEN_MIRROR) then
      alpha=0.0_wp; ul=u3/u1; ug=0.0_wp
      if (present(jmix)) jmix=ul
      if (present(status)) status=PRIMITIVE_OK
      return
    else if ((cid==2 .or. cid==BENDIKSEN_MIRROR) .and. drift_factored_active()) then
      ! Round 27.3 (gas_limit_recovery='FACTORED'): every state with gas, the single-phase gas state u1 = 0 included
      call factored_recovery()
      return
    else if (u1==0.0_wp) then
      alpha=1.0_wp; ul=0.0_wp; ug=u3/u2
      if (present(jmix)) jmix=ug
      if (present(status)) status=PRIMITIVE_OK
      return
    end if
    alpha=u2/rhog
    ! Round 27.2: with a gas limit of the drift relation a cell may hold almost only gas (u1 -> 0); u2/rhog then rounds
    ! to >= 1 while the volume constraint gives alpha = 1 - u1/rhol to full relative accuracy. Applied only where the
    ! test below would refuse the state and only with a gas limit active (legacy path unchanged bit for bit).
    if (alpha>=1.0_wp .and. u1>0.0_wp .and. drift_extension_active() .and. iand(evanescent_liquid_ablation,2)==0) &
      alpha=1.0_wp-u1/rhol
    if (alpha>=1.0_wp .and. u1>0.0_wp .and. drift_extension_active() .and. iand(evanescent_liquid_ablation,2)==0) then
      ! the liquid volume u1/rhol is below the resolution of alpha near 1: the state is the single-phase gas limit of
      ! the gas-limit closure (u_g = j, j_l = 0), the same reduced form as u1 = 0 above
      alpha=1.0_wp; ul=0.0_wp; ug=u3/u2
      if (present(status)) status=PRIMITIVE_OK
      return
    end if
    vol=u1/rhol+alpha
    if (alpha<=0.0_wp .or. alpha>=1.0_wp) return
    if (abs(vol-1.0_wp)>1024.0_wp*epsilon(1.0_wp)) return
    if (present(status)) status=PRIMITIVE_CLOSURE
    ul_seed=u3/(u1+u2); ug_seed=ul_seed
    if (present(ul_prev)) then
      if (ieee_is_finite(ul_prev)) ul_seed=ul_prev
    end if
    if (present(ug_prev)) then
      if (ieee_is_finite(ug_prev)) ug_seed=ug_prev
    end if

    if(is_chexal(cid))then
      ! Continuation hints must originate from a supplied previous state.
      ! The mixture-velocity starting guess is not branch-selection evidence.
      if(present(ul_prev).and.present(ug_prev))then
        call chexal_recover_velocities(alpha,rhol*w_rho,rhog*w_rho,u3*w_rho*w_u, &
          theta,D,G,MUL,MUG,sigma,ul,ug,code,branch=chexal_branch_id(cid), &
          ul_hint=ul_prev*w_u,ug_hint=ug_prev*w_u)
      else
        call chexal_recover_velocities(alpha,rhol*w_rho,rhog*w_rho,u3*w_rho*w_u, &
          theta,D,G,MUL,MUG,sigma,ul,ug,code,branch=chexal_branch_id(cid))
      endif
      if(present(status))status=code
      if(code==0)then
        ul=ul/w_u;ug=ug/w_u
      endif
      return
    endif

    ! Bendiksen is linear in velocities within each Froude branch. Recheck
    ! the branch AFTER solving, including negative liquid velocity. No scan.
    if (cid==2) then
      do it=1,4
        call CdUd_bendiksen(alpha,rhol,rhog,ul_seed,ug_seed,theta,D,AREA,EPS,G,MUL,MUG,sigma, &
                           w_u,w_rho,tol,c0,ud,status=code)
        if (code/=0) return
        det=u1*(1.0_wp-c0*alpha)+u2*c0*(1.0_wp-alpha)
        ds=abs(u1*(1.0_wp-c0*alpha))+abs(u2*c0*(1.0_wp-alpha))
        if (abs(det)<=64.0_wp*epsilon(1.0_wp)*ds) then
          if (present(status)) status=PRIMITIVE_SINGULAR
          return
        end if
        ul_try=((1.0_wp-c0*alpha)*u3-u2*ud/w_u)/det
        ug_try=(u1*ud/w_u+c0*(1.0_wp-alpha)*u3)/det
        call lei_fechamento_or_ndim_simp(alpha,rhol,rhog,ul_try,ug_try,theta,D,AREA,EPS,G,MUL,MUG,sigma, &
                                        w_u,w_rho,tol,fr,closure_id=cid,status=code)
        if (code/=0) return
        if (abs(fr)<=128.0_wp*epsilon(1.0_wp)*max(1.0_wp,abs(ul_try),abs(ug_try))) then
          ul=ul_try; ug=ug_try
          if (present(status)) status=PRIMITIVE_OK
          return
        end if
        ul_seed=ul_try; ug_seed=ug_try
      end do
      ! A discontinuous Froude branch can have no admissible algebraic root;
      ! the general solver below must satisfy the residual, not just a jump.
    end if

    solve_gas=(u1>=u2)
    if (cid==3) then
      ! The verified Bhagwat transcription is co-current only. Bound the
      ! SOLVER variable, not U: momentum then gives the other speed >=0.
      if (u3<=0.0_wp) then
        ! With both inventories positive, j>0 and u_l,u_g>=0 require u3>0.
        if (present(status)) status=PRIMITIVE_NO_PHYSICAL_ROOT
        return
      end if
      if (solve_gas) then
        velocity_upper=u3/u2
      else
        velocity_upper=u3/u1
      end if
    end if
    if (solve_gas) then
      x=ug_seed
    else
      x=ul_seed
    end if
    if (cid==3) x=min(max(x,0.0_wp),velocity_upper)
    call residual(x,fx,code)
    if (code/=0) return
    if (fx==0.0_wp) then
      call accept_velocity(x)
      return
    end if
    width=max(0.25_wp,0.5_wp*abs(x))
    if (G>=0.0_wp .and. D>0.0_wp) width=max(width,sqrt(G*D)/w_u)
    bracketed=.false.
    do expansion=1,40
      if (cid==3) then
        ! Keep the lower-mass velocity as the independent unknown to avoid
        ! cancellation in its recovery. Expand only as far as required to
        ! bracket the root: the full co-current endpoint may be enormous
        ! when one phase has a very small positive mass.
        xlo=max(0.0_wp,x-width); xhi=min(velocity_upper,x+width)
      else
        xlo=x-width; xhi=x+width
      end if
      call residual(xlo,flo,code)
      if (code/=0) return
      call residual(xhi,fhi,code)
      if (code/=0) return
      if (cid==3) then
        endpoint_tol=128.0_wp*epsilon(1.0_wp)*alpha*max(1.0_wp,abs(xlo),abs(xhi),u3/max(u1,u2))
        if (abs(flo)<=endpoint_tol) then
          call accept_velocity(xlo)
          return
        end if
        if (abs(fhi)<=endpoint_tol) then
          call accept_velocity(xhi)
          return
        end if
      end if
      if (flo==0.0_wp) then
        call accept_velocity(xlo)
        return
      end if
      if (fhi==0.0_wp) then
        call accept_velocity(xhi)
        return
      end if
      if (sign(1.0_wp,flo)/=sign(1.0_wp,fhi)) then
        bracketed=.true.
        exit
      end if
      if (cid==3) then
        if (xlo==0.0_wp .and. xhi==velocity_upper) exit
      end if
      width=2.0_wp*width
    end do
    if (present(status)) status=PRIMITIVE_ROOT_SEARCH_FAILURE
    if (.not. bracketed) then
      if (present(status).and.cid==3) then
        if (bhagwat_positive_interval()) status=PRIMITIVE_NO_PHYSICAL_ROOT
      end if
      return
    end if
    scale=max(abs(flo),abs(fhi),tiny(1.0_wp))
    ftol=max(128.0_wp*epsilon(1.0_wp),min(abs(tol),1.0e-11_wp))*scale
    wb1=huge(1.0_wp); wb2=huge(1.0_wp)
    lmac=abs(fhi-flo)/max(xhi-xlo,tiny(1.0_wp))   ! mean slope of the initial bracket (round 27, BRACKET only)
    do it=1,min(maxit,100_i4)*merge(2_i4,1_i4,recovery_bracket_refine)
      if (fx==0.0_wp) then
        call accept_velocity(x)
        return
      end if
      if (sign(1.0_wp,fx)==sign(1.0_wp,flo)) then
        xlo=x; flo=fx
      else
        xhi=x; fhi=fx
      end if
      xtol=max(128.0_wp*epsilon(1.0_wp),min(abs(tola),1.0e-10_wp))*(1.0_wp+abs(x))
      h=epsilon(1.0_wp)**(1.0_wp/3.0_wp)*max(1.0_wp,abs(x))
      hplus=h; hminus=h
      if (cid==3) then
        hplus=min(h,velocity_upper-x); hminus=min(h,x)
      end if
      fp=fx; fm=fx
      if (hplus>0.0_wp) then
        call residual(x+hplus,fp,code)
        if (code/=0) return
      end if
      if (hminus>0.0_wp) then
        call residual(x-hminus,fm,code)
        if (code/=0) return
      end if
      if (hplus+hminus<=0.0_wp) return
      deriv=(fp-fm)/(hplus+hminus)
      xnew=0.5_wp*(xlo+xhi)
      if (abs(deriv)>tiny(1.0_wp)) then
        dx=fx/deriv
        if (abs(dx)<=xtol .and. abs(fx)<=ftol) then
          call accept_velocity(x)
          return
        end if
        if (x-dx>xlo .and. x-dx<xhi) xnew=x-dx
      end if
      if (recovery_bracket_refine) then
        ! round 27 (opt-in): the bracket halves at least every two iterations; at xtol without |f| <= ftol the
        ! search continues by bisection to the representable root instead of failing
        ! (only after 30 iterations: a recovery that converges normally follows the legacy path bit for bit)
        if (it>30 .and. xhi-xlo>0.5_wp*wb2) xnew=0.5_wp*(xlo+xhi)
        wb2=wb1; wb1=xhi-xlo
        if (xhi-xlo<=xtol .and. abs(fx)>ftol) then
          call refine_bracket()
          return
        end if
      end if
      if (xhi-xlo<=xtol) then
        if (abs(fx)<=ftol) call accept_velocity(x)
        return
      end if
      x=xnew
      call residual(x,fx,code)
      if (code/=0) return
    end do
  contains
    subroutine factored_recovery()
      !! Round 27.3: velocities from the mixture momentum and the drift relation in the factored form
      !!   u_g = j + e Q,  u_l = j - alpha Q,  Q = Q(j, e, rho_l, rho_g) (drift_q_si),  e = u1/rho_l,  alpha = u2/rho_g
      !!   u3 = u2 u_g + u1 u_l = (u1 + u2) j - W Q,   W = alpha e (rho_l - rho_g)
      !! One scalar equation H(j) = (u1 + u2) j - W Q(j) - u3 = 0. dH/dj = rho_m - W Q_j = rho_l - alpha (rho_l - rho_g)
      !! dg/dj: the quantity whose sign is the hyperbolicity of the drift-flux system (R27.1: det M = E dU3/dj); where it
      !! is positive H is increasing and the root is unique. Safeguarded Newton inside the sign-change bracket; a jump
      !! of H (discontinuous transition of the printed form) is reported as ROOT_SEARCH_FAILURE, never bridged.
      !! No division by u1 or by e anywhere: e = 0 gives j = u3/u2 = u_g and the finite limit u_l = j - Q(j, 0).
      real(wp) :: ww,rm,jx,hx,dhx,qx,jn,jlo,jhi,hlo,hhi,sc
      logical :: have_lo,have_hi
      integer(i4) :: itj,cdj
      efac=u1/rhol; alpha=u2/rhog
      if (present(status)) status=PRIMITIVE_EOS
      if (abs(efac+alpha-1.0_wp)>1024.0_wp*epsilon(1.0_wp)) return
      ! rounding of the two quotients only (the volume constraint holds within the test above)
      if (alpha>1.0_wp) alpha=1.0_wp
      if (efac>1.0_wp) efac=1.0_wp
      if (present(status)) status=PRIMITIVE_CLOSURE
      rm=u1+u2; ww=alpha*efac*(rhol-rhog)
      jx=u3/rm
      if (present(ul_prev) .and. present(ug_prev)) then
        if (ieee_is_finite(ul_prev) .and. ieee_is_finite(ug_prev)) jx=efac*ul_prev+alpha*ug_prev
      end if
      have_lo=.false.; have_hi=.false.; jlo=0.0_wp; jhi=0.0_wp; hlo=0.0_wp; hhi=0.0_wp
      do itj=1,200
        call hval(jx,hx,dhx,qx,cdj)
        if (cdj/=0) return
        sc=abs(rm*jx)+abs(ww*qx)+abs(u3)
        if (abs(hx)<=8.0_wp*epsilon(1.0_wp)*sc) exit
        if (hx<0.0_wp) then
          jlo=jx; hlo=hx; have_lo=.true.
        else
          jhi=jx; hhi=hx; have_hi=.true.
        end if
        if (.not.(dhx>0.0_wp)) then
          if (present(status)) status=PRIMITIVE_SINGULAR
          return
        end if
        jn=jx-hx/dhx
        ! Newton correction below the resolution of j with dH/dj > 0: the root lies within rounding of jx
        if (abs(jn-jx)<=2.0_wp*epsilon(1.0_wp)*abs(jx) .or. jn==jx) exit
        if (have_lo .and. have_hi) then
          if (.not.(jn>jlo .and. jn<jhi)) jn=0.5_wp*(jlo+jhi)
          if (.not.(jn>jlo .and. jn<jhi)) then
            ! adjacent floating-point numbers: the best representable root if H is continuous between them
            if (present(status)) status=PRIMITIVE_ROOT_SEARCH_FAILURE
            if (abs(hhi-hlo)>4096.0_wp*epsilon(1.0_wp)*sc) return
            if (abs(hlo)<=abs(hhi)) then
              jx=jlo
            else
              jx=jhi
            end if
            call hval(jx,hx,dhx,qx,cdj)
            if (cdj/=0) return
            exit
          end if
        end if
        jx=jn
      end do
      if (itj>200) then
        if (present(status)) status=PRIMITIVE_ROOT_SEARCH_FAILURE
        return
      end if
      ul=jx-alpha*qx; ug=jx+efac*qx
      if (present(jmix)) jmix=jx
      if (present(status)) status=PRIMITIVE_INADMISSIBLE_ROOT
      if (.not.all(ieee_is_finite([ul,ug]))) then
        ul=nan; ug=nan
        return
      end if
      if (present(status)) status=PRIMITIVE_OK
    end subroutine factored_recovery
    subroutine hval(jv,hv,dhv,qv,istat)
      real(wp), intent(in) :: jv
      real(wp), intent(out) :: hv,dhv,qv
      integer(i4), intent(out) :: istat
      real(wp) :: qsi,qj,qe,qrl,qrg,ms
      logical :: kk
      ! BENDIKSEN_MIRROR: Q(j) = -Q_riser(-j) at the mirrored inclination (dQ/dj keeps its sign)
      ms=merge(-1.0_wp,1.0_wp,cid==BENDIKSEN_MIRROR)
      call drift_q_si(ms*jv*w_u,efac,rhol*w_rho,rhog*w_rho,ms*theta,D,G,sigma,qsi,qj,qe,qrl,qrg,kk,istat)
      if (istat/=0) then
        hv=nan; dhv=nan; qv=nan
        return
      end if
      qv=ms*qsi/w_u
      hv=(u1+u2)*jv-alpha*efac*(rhol-rhog)*qv-u3
      dhv=(u1+u2)-alpha*efac*(rhol-rhog)*qj
    end subroutine hval
    subroutine refine_bracket()
      !! Round 27 (recovery_root_test='BRACKET'): bisection of the sign-change bracket [xlo, xhi] until |f| <= ftol
      !! or until its ends are adjacent floating-point numbers; then the end with the smaller |f| is the best
      !! representable root (the sign change proves a root between them) PROVIDED the residual is continuous across
      !! that last interval: |f(xlo) - f(xhi)| <= max(16 ftol, 1e4 lmac (xhi - xlo), 1024 eps max(1,|x|)), i.e. a
      !! slope up to 1e4 times the mean slope of the initial bracket (lmac), or a change of at most 1024 ulp of the
      !! velocity scale between adjacent numbers (slopes up to ~1e3; the LINEAR band is 20-120). A jump of the
      !! residual (printed STEP form at Fr_j = 3.5, size sqrt(gD)|0.525(1 - sin t) - 0.54 cos t| >= 0.1 sqrt(gD) for
      !! t < 85 deg: no root) stays ~1e11 times above that bound and the status stays ROOT_SEARCH_FAILURE: no root
      !! is invented. Also a failure if a residual cannot be evaluated.
      real(wp) :: xm, fmid
      integer(i4) :: k, cd
      do k=1,200
        xm=0.5_wp*(xlo+xhi)
        if (xm<=xlo .or. xm>=xhi) exit
        call residual(xm,fmid,cd)
        if (cd/=0) return
        if (fmid==0.0_wp .or. abs(fmid)<=ftol) then
          call accept_velocity(xm)
          return
        end if
        if (sign(1.0_wp,fmid)==sign(1.0_wp,flo)) then
          xlo=xm; flo=fmid
        else
          xhi=xm; fhi=fmid
        end if
      end do
      if (abs(flo-fhi)>max(16.0_wp*ftol,1.0e4_wp*lmac*(xhi-xlo),1024.0_wp*epsilon(1.0_wp)*max(1.0_wp,abs(xlo),abs(xhi)))) &
        return   ! a jump, not a root: ROOT_SEARCH_FAILURE is kept
      if (abs(flo)<=abs(fhi)) then
        call accept_velocity(xlo)
      else
        call accept_velocity(xhi)
      end if
    end subroutine refine_bracket
    logical function bhagwat_positive_interval() result(excluded)
      !! Sufficient lower bound for Phi/alpha on the entire co-current
      !! momentum interval of the uphill Bhagwat (Azevedo 2015) branch.
      !! q is the gas contribution to total momentum, divided by u3.
      !! j(q) interpolates j_min and j_max. When the Colebrook root y>=1,
      !! C01>=0 and C0 is bounded below by C0(q=1). For the low-q part
      !! it suffices that C0>0 and u_g<Ud/w_u. No scan proves exclusion.
      real(wp) :: j_min,j_max,ug_max,cd_end,drift,q_cut,re_min,re_cut,rough_term,margin
      integer :: closure_status
      excluded=.false.
      if(theta<0.0_wp)return ! C4 may change within the interval.
      ug_max=u3/u2
      call CdUd_bhagwat(alpha,rhol,rhog,0.0_wp,ug_max,theta,D,AREA,EPS,G,MUL,MUG,sigma, &
                       w_u,w_rho,tol,cd_end,drift,closure_status)
      if(closure_status/=0)return
      drift=drift/w_u
      if(drift<=0.0_wp.or.ug_max<=0.0_wp)return
      j_min=(1.0_wp-alpha)*(u3/u1)
      j_max=alpha*ug_max
      if(j_min<=0.0_wp.or.j_min>j_max)return
      q_cut=min(0.5_wp,0.5_wp*(drift/ug_max))
      re_min=rhol*w_rho*j_min*w_u*D/MUL
      re_cut=rhol*w_rho*(j_min+q_cut*(j_max-j_min))*w_u*D/MUL
      rough_term=EPS/(3.7_wp*D)
      ! H(y)=y+4*log10(rough_term+1.256*y/Re) increases with y
      ! and decreases with Re. These comparisons give strict lower
      ! bounds y>1/3 and y>1 without evaluating log near its endpoint.
      ! B>=2**(-.2) and C01>-.6 then imply C0>0 everywhere.
      if((10.0_wp**(-1.0_wp/12.0_wp)-rough_term)*re_min<=1.256_wp/3.0_wp)return
      if((10.0_wp**(-0.25_wp)-rough_term)*re_cut<=1.256_wp)return
      margin=drift+min(0.0_wp,alpha*cd_end-1.0_wp)*ug_max
      excluded=margin>128.0_wp*epsilon(1.0_wp)*max(1.0_wp,drift,ug_max)
    end function bhagwat_positive_interval

    subroutine velocity_pair(v,vl,vg)
      real(wp), intent(in) :: v
      real(wp), intent(out) :: vl,vg
      if (solve_gas) then
        vg=v; vl=(u3-u2*v)/u1
      else
        vl=v; vg=(u3-u1*v)/u2
      end if
      if (cid/=3) return
      ! The exact upper endpoint has the other phase stationary. Avoid
      ! sign loss from multiplying the rounded quotient back into u3.
      if (v/=velocity_upper) return
      if (solve_gas) then
        vl=0.0_wp
      else
        vg=0.0_wp
      end if
    end subroutine velocity_pair

    subroutine residual(v,f,istat)
      real(wp), intent(in) :: v
      real(wp), intent(out) :: f
      integer(i4), intent(out) :: istat
      real(wp) :: vl,vg
      call velocity_pair(v,vl,vg)
      call lei_fechamento_or_ndim_simp(alpha,rhol,rhog,vl,vg,theta,D,AREA,EPS,G,MUL,MUG,sigma, &
                                      w_u,w_rho,tol,f,closure_id=cid,status=istat)
      if (.not. ieee_is_finite(f)) istat=PRIMITIVE_CLOSURE
    end subroutine residual
    subroutine accept_velocity(v)
      real(wp), intent(in) :: v
      call velocity_pair(v,ul,ug)
      if (present(status)) status=PRIMITIVE_INADMISSIBLE_ROOT
      if (.not.all(ieee_is_finite([ul,ug]))) then
        ul=nan; ug=nan
        return
      end if
      if (cid==3.and.min(ul,ug)<0.0_wp) then
        ul=nan; ug=nan
        return
      end if
      if (present(status)) status=PRIMITIVE_OK
    end subroutine accept_velocity
  end subroutine compute_primitive_variables
end module module_find
