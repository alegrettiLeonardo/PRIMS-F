module module_boundary_conditions
  !! Boundary conditions act on boundary faces and ghosts only. There is no
  !! inlet cache and no positivity repair of physical conservative states.
  use mod_kinds,only:wp,i4
  use module_boundary_trace,only:steady_boundary_trace,check_boundary_characteristics,BC_GEOMETRY_REQUIRED, &
    outlet_incoming_count,BC_DATA_REQUIRED
  use module_feed_contracts,only:inlet_mass_fluxes,separator_np
  use module_config,only:sim_config_t
  use module_closure_law,only:is_chexal,drift_extension_active,drift_factored_active
  use module_find,only:compute_primitive_variables,pressure_fun_uj
  use module_steady_state,only:solve_alpha_from_superficials,PHASE_AUTO,PHASE_LIQUID_ONLY,PHASE_GAS_ONLY
  use,intrinsic::ieee_arithmetic,only:ieee_is_finite,ieee_value,ieee_quiet_nan
  implicit none
  private
  public::apply_ghost_cells,apply_boundary_conditions,boundary_flux,kinematic_reservoir
  ! round 22: evaluations of the outlet with the reservoir (backflow) state
  integer(8),save,public::outlet_reservoir_count=0
  ! round 27.2: outlet evaluations where the kinematic coupling replaced the candidate (mixture / pure external phase)
  integer(8),save,public::outlet_kinematic_mixture_count=0,outlet_kinematic_pure_count=0
contains
  subroutine kinematic_reservoir(ac,rhol,rhog,ul,ug,p,pip,theta,cfg,gas_side,state,F,status)
    !! Round 27.2 (opt-in outlet_backflow = GAS_RESERVOIR | LIQUID_RESERVOIR). The outlet candidate (interior void ac at
    !! the imposed pressure p, velocities ul, ug recovered with the closure, volumetric flux j) meets the EXTERNAL state
    !! of the connection: pure gas (gas_side: connection exposed to the separator gas, alpha_R = 1) or pure liquid
    !! (submerged connection, alpha_R = 0). With j and p held (incompressible kinematic approximation of the void wave,
    !! consistent with the alpha-held approximation of the acoustic wave that produced the candidate) the gas volumetric
    !! flux f(a) = a u_g(a, j) obeys a scalar conservation law and the boundary flux is its Godunov flux
    !! (Bardos-LeRoux-Nedelec boundary condition):
    !!   alpha_R = 1:  f* = min of f over [ac, 1];      alpha_R = 0:  f* = max of f over [0, ac]
    !! The liquid volumetric flux is j - f*. With a gas limit of the closure f(1) = j, hence j - f* >= 0: no liquid enters
    !! from a gas reservoir; f(0) = 0, hence f* >= 0: no gas enters from a liquid reservoir. Both are CONSEQUENCES of
    !! the external state, not limits on the fluxes. When the extremum is at ac the candidate is returned unchanged
    !! (same state, same flux). The change of the number of incoming characteristics (sign of lambda2 = f') is contained
    !! in the extremum (a sonic interior extremum is a point with lambda2 = 0).
    use module_closure_law,only:drift_g_si
    real(wp),intent(in)::ac,rhol,rhog,p,pip,theta
    real(wp),intent(inout)::ul,ug
    type(sim_config_t),intent(in)::cfg
    logical,intent(in)::gas_side
    real(wp),intent(inout)::state(3),F(3)
    integer,intent(out)::status
    integer,parameter::NS=48
    real(wp)::jc,lo_,hi_,x(0:NS),fx(0:NS),a,b,c1,c2,f1,f2,as,fs,gr,tl
    integer::k,kb,it
    status=0
    jc=(1.0_wp-ac)*ul+ac*ug
    if(gas_side)then
      lo_=ac;hi_=1.0_wp
    else
      lo_=0.0_wp;hi_=ac
    endif
    if(hi_<=lo_)return
    do k=0,NS
      x(k)=lo_+(hi_-lo_)*k/real(NS,wp)
      if(gas_side.and.k==0)x(k)=ac
      if(.not.gas_side.and.k==NS)x(k)=ac
      fx(k)=fgas(x(k))
      if(status/=0)return
    enddo
    if(gas_side)then
      fx=-fx                       ! maximize -f
    endif
    kb=maxloc(fx,1)-1
    ! golden-section refinement on the sampling intervals next to the best sample (also when that sample is an end
    ! of the interval: an extremum may lie between the end and its neighbour); f is smooth between the samples
    a=x(max(kb-1,0));b=x(min(kb+1,NS));gr=(sqrt(5.0_wp)-1.0_wp)/2.0_wp
    c1=b-gr*(b-a);c2=a+gr*(b-a);f1=sgn(fgas(c1));f2=sgn(fgas(c2))
    do it=1,200
      if(b-a<=8.0_wp*epsilon(1.0_wp)*max(1.0_wp,abs(b)))exit
      if(f1>=f2)then
        b=c2;c2=c1;f2=f1;c1=b-gr*(b-a);f1=sgn(fgas(c1))
      else
        a=c1;c1=c2;f1=f2;c2=a+gr*(b-a);f2=sgn(fgas(c2))
      endif
      if(status/=0)return
    enddo
    as=0.5_wp*(a+b);fs=sgn(fgas(as))
    if(status/=0)return
    ! the best of the refined point and the sample; the candidate end wins ties up to rounding (64 ulp of the flux
    ! scale): unchanged state and flux
    if(fx(kb)>=fs)then
      as=x(kb);fs=fx(kb)
    endif
    tl=64.0_wp*epsilon(1.0_wp)*max(1.0_wp,abs(jc),abs(fx(0)),abs(fx(NS)))
    if(gas_side.and.fx(0)>=fs-tl)return
    if(.not.gas_side.and.fx(NS)>=fs-tl)return
    if(as>=1.0_wp)then
      ! pure external gas: liquid absent, u_g = j
      ul=0.0_wp;ug=jc
      state=[0.0_wp,rhog,rhog*jc]
      F=[0.0_wp,rhog*jc,rhog*jc*jc+pip*p]
      outlet_kinematic_pure_count=outlet_kinematic_pure_count+1
    else if(as<=0.0_wp)then
      ! pure external liquid: gas absent, u_l = j
      ul=jc;ug=jc
      state=[rhol,0.0_wp,rhol*jc]
      F=[rhol*jc,0.0_wp,rhol*jc*jc+pip*p]
      outlet_kinematic_pure_count=outlet_kinematic_pure_count+1
    else
      fs=fgas(as)
      if(status/=0)return
      ug=fs/as;ul=(jc-fs)/(1.0_wp-as)
      state=[(1.0_wp-as)*rhol,as*rhog,(1.0_wp-as)*rhol*ul+as*rhog*ug]
      F=[state(1)*ul,state(2)*ug,state(1)*ul*ul+state(2)*ug*ug+pip*p]
      outlet_kinematic_mixture_count=outlet_kinematic_mixture_count+1
    endif
    if(.not.all(ieee_is_finite(F)).or..not.all(ieee_is_finite(state)))then
      F=ieee_value(0.0_wp,ieee_quiet_nan);status=102
    endif
  contains
    real(wp) function sgn(v)
      real(wp),intent(in)::v
      sgn=v
      if(gas_side)sgn=-v
    end function
    real(wp) function fgas(av)
      !! gas volumetric flux a u_g(a, j) (nondimensional) at fixed j and p; f(0) = 0, f(1) = j (gas limit)
      real(wp),intent(in)::av
      real(wp)::gv,d1,d2,d3,d4
      logical::kk
      integer::st_
      if(av<=0.0_wp)then
        fgas=0.0_wp;return
      else if(av>=1.0_wp)then
        fgas=jc;return
      endif
      call drift_g_si(jc*cfg%omega_u,av,rhol*cfg%omega_rho,rhog*cfg%omega_rho,theta,cfg%D_H,cfg%G,cfg%sigma, &
        gv,d1,d2,d3,d4,kk,st_)
      if(st_/=0)then
        status=st_;fgas=0.0_wp;return
      endif
      fgas=av*gv/cfg%omega_u
    end function
  end subroutine
  subroutine kinematic_reservoir_q(ec,rhol,rhog,jc,ul,ug,p,pip,theta,cfg,gas_side,state,F,status)
    !! Round 27.3 (gas_limit_recovery='FACTORED'): the kinematic Godunov coupling of kinematic_reservoir written with
    !! the liquid holdup e = 1 - alpha as the variable and the LIQUID volumetric flux
    !!   phi(e) = e u_l(e, j) = e (j - (1 - e) Q(j, e)),      gas volumetric flux f = j - phi
    !! (Q = relative velocity of the factored relation, drift_q_si). phi(0) = 0 and phi(1) = j hold exactly, so
    !!   alpha_R = 1 (gas side):     f* = min f on [alpha_c, 1]  <=>  phi* = max phi on [0, e_c]  >= 0   (no liquid enters)
    !!   alpha_R = 0 (liquid side):  f* = max f on [0, alpha_c]  <=>  phi* = min phi on [e_c, 1]  <= j   (no gas enters)
    !! The sampling is uniform in e between the two ends, so a nearly empty outlet cell (e_c = 1e-30) is resolved with
    !! the same relative accuracy as any other; the liquid flux of the candidate is e_c rho_l u_l, proportional to the
    !! liquid mass of the cell. The candidate is kept (unchanged state and flux) when it is the extremum up to rounding
    !! AND its flux of the external phase is not directed into the domain.
    use module_closure_law,only:drift_q_si
    real(wp),intent(in)::ec,rhol,rhog,jc,p,pip,theta
    real(wp),intent(inout)::ul,ug
    type(sim_config_t),intent(in)::cfg
    logical,intent(in)::gas_side
    real(wp),intent(inout)::state(3),F(3)
    integer,intent(out)::status
    integer,parameter::NS=48
    real(wp)::lo_,hi_,x(0:NS),fx(0:NS),a,b,c1,c2,f1,f2,es,fs,gr,tl,qs,pc,sg
    integer::k,kb,it
    status=0
    if(gas_side)then
      lo_=0.0_wp;hi_=ec;sg=1.0_wp          ! maximize phi
    else
      lo_=ec;hi_=1.0_wp;sg=-1.0_wp         ! minimize phi
    endif
    pc=sg*phi(ec)
    if(status/=0)return
    if(hi_<=lo_)then
      ! degenerate interval (e_c = 0 on the gas side, e_c = 1 on the liquid side): the candidate is the external phase
      return
    endif
    do k=0,NS
      x(k)=lo_+(hi_-lo_)*k/real(NS,wp)
      if(k==0)x(k)=lo_
      if(k==NS)x(k)=hi_
      fx(k)=sg*phi(x(k))
      if(status/=0)return
    enddo
    kb=maxloc(fx,1)-1
    a=x(max(kb-1,0));b=x(min(kb+1,NS));gr=(sqrt(5.0_wp)-1.0_wp)/2.0_wp
    c1=b-gr*(b-a);c2=a+gr*(b-a);f1=sg*phi(c1);f2=sg*phi(c2)
    do it=1,200
      if(b-a<=8.0_wp*epsilon(1.0_wp)*max(hi_,abs(b)))exit
      if(f1>=f2)then
        b=c2;c2=c1;f2=f1;c1=b-gr*(b-a);f1=sg*phi(c1)
      else
        a=c1;c1=c2;f1=f2;c2=a+gr*(b-a);f2=sg*phi(c2)
      endif
      if(status/=0)return
    enddo
    es=0.5_wp*(a+b);fs=sg*phi(es)
    if(status/=0)return
    if(fx(kb)>=fs)then
      es=x(kb);fs=fx(kb)
    endif
    tl=64.0_wp*epsilon(1.0_wp)*max(abs(pc),abs(fs))
    if(gas_side)then
      ! candidate kept only if it is the maximum and its liquid flux leaves the domain (or vanishes)
      if(pc>=fs-tl.and.pc>=0.0_wp)return
    else
      ! candidate kept only if it is the minimum of phi and its gas flux j - phi leaves the domain (or vanishes)
      if(pc>=fs-tl.and.jc+pc>=0.0_wp)return
    endif
    if(gas_side.and.es<=0.0_wp)then
      ul=jc-qval(0.0_wp);ug=jc
      state=[0.0_wp,rhog,rhog*jc]
      F=[0.0_wp,rhog*jc,rhog*jc*jc+pip*p]
      outlet_kinematic_pure_count=outlet_kinematic_pure_count+1
    else if(.not.gas_side.and.es>=1.0_wp)then
      ul=jc;ug=jc
      state=[rhol,0.0_wp,rhol*jc]
      F=[rhol*jc,0.0_wp,rhol*jc*jc+pip*p]
      outlet_kinematic_pure_count=outlet_kinematic_pure_count+1
    else
      qs=qval(es)
      if(status/=0)return
      ul=jc-(1.0_wp-es)*qs;ug=jc+es*qs
      state=[es*rhol,(1.0_wp-es)*rhog,es*rhol*ul+(1.0_wp-es)*rhog*ug]
      F=[state(1)*ul,state(2)*ug,state(1)*ul*ul+state(2)*ug*ug+pip*p]
      outlet_kinematic_mixture_count=outlet_kinematic_mixture_count+1
    endif
    if(.not.all(ieee_is_finite(F)).or..not.all(ieee_is_finite(state)))then
      F=ieee_value(0.0_wp,ieee_quiet_nan);status=102
    endif
  contains
    real(wp) function qval(ev)
      real(wp),intent(in)::ev
      real(wp)::qv,d1,d2,d3,d4
      logical::kk
      integer::st_
      call drift_q_si(jc*cfg%omega_u,ev,rhol*cfg%omega_rho,rhog*cfg%omega_rho,theta,cfg%D_H,cfg%G,cfg%sigma, &
        qv,d1,d2,d3,d4,kk,st_)
      if(st_/=0)then
        status=st_;qval=0.0_wp;return
      endif
      qval=qv/cfg%omega_u
    end function
    real(wp) function phi(ev)
      !! liquid volumetric flux e u_l(e, j) (nondimensional) at fixed j and p
      real(wp),intent(in)::ev
      if(ev<=0.0_wp)then
        phi=0.0_wp
      else if(ev>=1.0_wp)then
        phi=jc
      else
        phi=ev*(jc-(1.0_wp-ev)*qval(ev))
      endif
    end function
  end subroutine
  subroutine apply_ghost_cells(U,nd,status)
    real(wp),intent(inout)::U(:,:)
    integer(i4),intent(in)::nd
    integer,intent(out),optional::status
    integer::n,k,first,last
    if(present(status))status=101
    n=size(U,1)
    if(size(U,2)/=3.or.nd<0.or.n<=2*nd)return
    first=nd+1;last=n-nd
    do k=1,nd
      U(first-k,:)=U(first,:)
      U(last+k,:)=U(last,:)
    enddo
    if(present(status))status=0
  end subroutine
  subroutine boundary_flux(Uinterior,theta,cfg,is_inlet,F,status,Ubc,velocities)
    real(wp),intent(in)::Uinterior(3),theta
    type(sim_config_t),intent(in)::cfg
    logical,intent(in)::is_inlet
    real(wp),intent(out)::F(3)
    integer,intent(out)::status
    real(wp),intent(out),optional::Ubc(3),velocities(2)
    real(wp)::effective(3),angle
    real(wp)::gl_prescribed,gg_prescribed
    real(wp)::p,rhol,rhog,alpha,alpha_interior,ul,ug,jl,jg,pip,state(3),pcheck
    real(wp)::ul_interior,ug_interior,ai,rli,rgi,pi,holdb,holdf,jface
    integer::model,phase,inlet_phase,interior_status
    logical::fac
    fac=.false.
    effective=Uinterior;angle=theta
    F=ieee_value(0.0_wp,ieee_quiet_nan)
    if(present(Ubc))Ubc=F
    if(present(velocities))velocities=F(:2)
    status=101
    if(.not.all(ieee_is_finite(effective)))return
    if(minval(effective(1:2))<0.0_wp.or.sum(effective(1:2))<=0.0_wp)return
    if(.not.all(ieee_is_finite([angle,cfg%nCg,cfg%nCl,cfg%nrho_l0,cfg%nP_l0, &
      cfg%omega_rho,cfg%omega_u,cfg%omega_P])))return
    if(min(cfg%nCg,cfg%nCl,cfg%omega_rho,cfg%omega_u,cfg%omega_P)<=0.0_wp)return
    select case(trim(cfg%boundary_method))
    case('LEGACY')
    case('STEADY_TRACE')
      call steady_boundary_trace(Uinterior,theta,cfg,is_inlet,effective,angle,status)
      if(status/=0)return
      call check_boundary_characteristics(effective,angle,cfg,is_inlet,status)
      if(status/=0)return
    case default
      status=BC_GEOMETRY_REQUIRED;return
    end select
    p=pressure_fun_uj(effective(1),effective(2),cfg%nCg,cfg%nCl,cfg%nrho_l0,cfg%nP_l0)
    if(.not.ieee_is_finite(p))return
    if(p<=0.0_wp)return
    pip=cfg%omega_P/(cfg%omega_rho*cfg%omega_u**2)
    if(is_inlet)then
      model=cfg%closure_pipe
      call inlet_mass_fluxes(p,cfg,gl_prescribed,gg_prescribed,status)
      if(status/=0)return
      ! Inlet pressure follows the interior. Two independently prescribed
      ! phase mass fluxes supply the incoming boundary conditions.
      rhol=cfg%nrho_l0+(p-cfg%nP_l0)/cfg%nCl**2
      rhog=p/cfg%nCg**2
      if(min(rhol,rhog)<=0.0_wp)return
      alpha_interior=effective(2)/rhog
      if(effective(1)==0.0_wp)alpha_interior=1.0_wp
      if(alpha_interior<0.0_wp.or.alpha_interior>1.0_wp)return
      ! Zero imposed flow alone does not imply that a phase is absent.
      inlet_phase=PHASE_AUTO
      if(effective(2)==0.0_wp.and.gg_prescribed==0.0_wp)inlet_phase=PHASE_LIQUID_ONLY
      if(effective(1)==0.0_wp.and.gl_prescribed==0.0_wp)inlet_phase=PHASE_GAS_ONLY
      jl=gl_prescribed/rhol;jg=gg_prescribed/rhog
      alpha=solve_alpha_from_superficials(jl,jg,rhol,rhog,angle,cfg%D_H,cfg%AREA,cfg%eps,cfg%G, &
        cfg%mu_l,cfg%mu_g,cfg%sigma,cfg%omega_u,cfg%omega_rho,cfg%tol,status=status,closure_id=model, &
        alpha_hint=alpha_interior,phase_hint=inlet_phase)
      if(status/=0)return
      ul=0.0_wp;ug=0.0_wp
      if(alpha<1.0_wp)ul=jl/(1.0_wp-alpha)
      if(alpha>0.0_wp)ug=jg/alpha
      state=[(1.0_wp-alpha)*rhol,alpha*rhog,gl_prescribed+gg_prescribed]
      F=[gl_prescribed,gg_prescribed,gl_prescribed*ul+gg_prescribed*ug+pip*p]
    else
      model=cfg%closure_riser
      rhog=p/cfg%nCg**2
      alpha=effective(2)/rhog
      ! round 27.2: nearly pure-gas outlet cell with a gas limit of the drift relation: alpha from the volume
      ! constraint where u2/rhog rounds above 1 (only where the legacy test would refuse; legacy path unchanged)
      ! round 27.3 (gas_limit_recovery='FACTORED'): the liquid holdup of the outlet cell is e = U1/rho_l (interior
      ! pressure), exact at any e; the face state keeps this holdup, so its liquid flux is proportional to the liquid
      ! mass of the cell (with 1 - alpha it is a rounding residue of size 1e-16 whatever the cell holds)
      fac=model==2.and.effective(2)>0.0_wp.and.drift_factored_active()
      if(fac)then
        holdb=effective(1)/(cfg%nrho_l0+(p-cfg%nP_l0)/cfg%nCl**2)
        if(alpha>1.0_wp)alpha=1.0_wp
      else if(alpha>1.0_wp.and.effective(1)>0.0_wp.and.drift_extension_active())then
        alpha=1.0_wp-effective(1)/(cfg%nrho_l0+(p-cfg%nP_l0)/cfg%nCl**2)
      endif
      if(alpha<0.0_wp.or.alpha>1.0_wp)return
      if(is_chexal(model))then
        ! Physical interior velocities carry continuation information to Pout.
        ! They are recovered on the explicitly selected constitutive branch.
        call compute_primitive_variables(effective(1),effective(2),effective(3),angle,cfg%nCg,cfg%nCl, &
          cfg%nrho_l0,cfg%nP_l0,cfg%D_H,cfg%AREA,cfg%eps,cfg%G,cfg%mu_l,cfg%mu_g,cfg%sigma,cfg%njl, &
          cfg%omega_u,cfg%omega_rho,cfg%tol,cfg%tola,cfg%maxit,ai,rli,rgi,pi,ul_interior,ug_interior, &
          phase,status=interior_status,closure_id=model)
        if(interior_status/=0)then
          status=interior_status
          return
        endif
      endif
      ! Impose pressure at the face; retain interior void fraction and total
      ! momentum, then recover velocities under the selected closure at Pout.
      p=separator_np(cfg)
      ! round 27.2 (LIQUID_RESERVOIR): pressure at a submerged connection = separator pressure + liquid head above it
      if(trim(cfg%outlet_backflow)=='LIQUID_RESERVOIR') &
        p=p+cfg%outlet_liquid_head_m*cfg%nrho_l0*cfg%omega_rho*cfg%G/cfg%omega_P
      if(.not.ieee_is_finite(p))return
      if(p<=0.0_wp)return
      rhol=cfg%nrho_l0+(p-cfg%nP_l0)/cfg%nCl**2
      rhog=p/cfg%nCg**2
      if(min(rhol,rhog)<=0.0_wp)return
      state=[(1.0_wp-alpha)*rhol,alpha*rhog,effective(3)]
      if(fac)state(1)=holdb*rhol
      if(is_chexal(model))then
        call compute_primitive_variables(state(1),state(2),state(3),angle,cfg%nCg,cfg%nCl,cfg%nrho_l0,cfg%nP_l0, &
          cfg%D_H,cfg%AREA,cfg%eps,cfg%G,cfg%mu_l,cfg%mu_g,cfg%sigma,cfg%njl,cfg%omega_u,cfg%omega_rho, &
          cfg%tol,cfg%tola,cfg%maxit,alpha,rhol,rhog,pcheck,ul,ug,phase,status=status,closure_id=model, &
          ul_prev=ul_interior,ug_prev=ug_interior)
      else
      call compute_primitive_variables(state(1),state(2),state(3),angle,cfg%nCg,cfg%nCl,cfg%nrho_l0,cfg%nP_l0, &
        cfg%D_H,cfg%AREA,cfg%eps,cfg%G,cfg%mu_l,cfg%mu_g,cfg%sigma,cfg%njl,cfg%omega_u,cfg%omega_rho, &
        cfg%tol,cfg%tola,cfg%maxit,alpha,rhol,rhog,pcheck,ul,ug,phase,status=status,closure_id=model, &
        holdup=holdf,jmix=jface)
      endif
      if(status/=0)return
      F=[state(1)*ul,state(2)*ug,state(1)*ul**2+state(2)*ug**2+pip*p]
    endif
    if(.not.all(ieee_is_finite(F)).or..not.all(ieee_is_finite(state)))then
      F=ieee_value(0.0_wp,ieee_quiet_nan);status=102;return
    endif
    ! A finite candidate may be returned for diagnostics even when physical data
    ! are insufficient. A nonzero status forbids inserting its flux in a residual.
    if(present(Ubc))Ubc=state
    if(present(velocities))velocities=[ul,ug]
    if(.not.is_inlet.and.(trim(cfg%outlet_backflow)=='GAS_RESERVOIR'.or.trim(cfg%outlet_backflow)=='LIQUID_RESERVOIR') &
      .and.trim(cfg%boundary_method)/='STEADY_TRACE')then
      ! round 27.2: kinematic Godunov coupling with the external phase of the connection (see kinematic_reservoir)
      if(fac)then
        call kinematic_reservoir_q(holdf,rhol,rhog,jface,ul,ug,p,pip,angle,cfg,trim(cfg%outlet_backflow)=='GAS_RESERVOIR', &
          state,F,status)
      else
      call kinematic_reservoir(alpha,rhol,rhog,ul,ug,p,pip,angle,cfg,trim(cfg%outlet_backflow)=='GAS_RESERVOIR', &
        state,F,status)
      endif
      if(status/=0)return
      if(present(Ubc))Ubc=state
      if(present(velocities))velocities=[ul,ug]
      return
    endif
    ! A signed phase flux is permitted whenever the characteristic data suffice.
    ! With an extra incoming material mode the reservoir data are unspecified;
    ! this is a data error, never a no-return/positivity projection.
    if(.not.is_inlet.and.trim(cfg%outlet_backflow)=='RESERVOIR'.and.trim(cfg%boundary_method)/='STEADY_TRACE'.and. &
      alpha>0.and.alpha<1.and.(ul<0.or.ug<0))then
      block
        integer::nin,code_n,it
        real(wp)::jc,ar,sr(3),m0,m1,m2,g0,g1,alr,rlr,rgr,pr,ulr,ugr
        integer::phr
        call outlet_incoming_count(state,angle,cfg,nin,code_n,ul_ref=ul,ug_ref=ug)
        if(code_n/=0)then
          status=code_n;return
        endif
        if(nin==2)then
          ! the void wave enters: composition of the reservoir, pressure Ps, volumetric flux of the candidate
          jc=(1.0_wp-alpha)*ul+alpha*ug;ar=cfg%outlet_reservoir_alpha
          sr=[(1.0_wp-ar)*rhol,ar*rhog,state(3)]
          m0=sr(3);g0=0;g1=0;m1=m0;status=101
          do it=1,60
            sr(3)=m1
            call compute_primitive_variables(sr(1),sr(2),sr(3),angle,cfg%nCg,cfg%nCl,cfg%nrho_l0,cfg%nP_l0, &
              cfg%D_H,cfg%AREA,cfg%eps,cfg%G,cfg%mu_l,cfg%mu_g,cfg%sigma,cfg%njl,cfg%omega_u,cfg%omega_rho, &
              cfg%tol,cfg%tola,cfg%maxit,alr,rlr,rgr,pr,ulr,ugr,phr,status=code_n,closure_id=model)
            if(code_n/=0)then
              status=code_n;return
            endif
            g1=(1.0_wp-alr)*ulr+alr*ugr-jc
            if(abs(g1)<=64*epsilon(1.0_wp)*max(abs(jc),abs(ulr),abs(ugr)))exit
            if(it==1)then
              m2=m1-g1*((1.0_wp-ar)*rhol+ar*rhog)
            else
              if(g1==g0.or.m1==m0)exit
              m2=m1-g1*(m1-m0)/(g1-g0)
            endif
            m0=m1;g0=g1;m1=m2
          enddo
          if(abs(g1)>1e-10_wp*max(abs(jc),abs(ulr),abs(ugr)))return
          call outlet_incoming_count(sr,angle,cfg,nin,code_n,ul_ref=ulr,ug_ref=ugr)
          if(code_n/=0)then
            status=code_n;return
          endif
          if(nin/=2)then
            ! the reservoir state would leave again: the direction of the void wave is not determined
            status=BC_DATA_REQUIRED;return
          endif
          state=sr;alpha=alr;ul=ulr;ug=ugr
          F=[state(1)*ul,state(2)*ug,state(1)*ul**2+state(2)*ug**2+pip*p]
          if(.not.all(ieee_is_finite(F)))then
            F=ieee_value(0.0_wp,ieee_quiet_nan);status=102;return
          endif
          outlet_reservoir_count=outlet_reservoir_count+1
          if(present(Ubc))Ubc=state
          if(present(velocities))velocities=[ul,ug]
          status=0;return
        endif
      end block
    endif
    if(trim(cfg%boundary_method)=='STEADY_TRACE'.or. &
      (alpha>0.and.alpha<1.and.(ul<0.or.ug<0)))then
      call check_boundary_characteristics(state,angle,cfg,is_inlet,status,ul_ref=ul,ug_ref=ug)
      if(status/=0)return
    endif
    if(present(Ubc))Ubc=state
    status=0
  end subroutine
  subroutine apply_boundary_conditions(U,inlet_idx,outlet_idx,theta_inlet,theta_outlet,cfg,status)
    real(wp),intent(inout)::U(:,:)
    integer(i4),intent(in)::inlet_idx,outlet_idx
    real(wp),intent(in)::theta_inlet,theta_outlet
    type(sim_config_t),intent(in)::cfg
    integer,intent(out),optional::status
    real(wp)::left(3),right(3),flux(3)
    integer::n,nd,k,code
    if(present(status))status=101
    n=size(U,1);nd=cfg%num_dummy_cells
    if(size(U,2)/=3.or.nd<0.or.n<=2*nd)return
    if(inlet_idx/=nd+1.or.outlet_idx/=n-nd)return
    if(nd==0)then
      if(present(status))status=0
      return
    endif
    call boundary_flux(U(inlet_idx,:),theta_inlet,cfg,.true.,flux,code,left)
    if(code/=0)then
      if(present(status))status=code
      return
    endif
    call boundary_flux(U(outlet_idx,:),theta_outlet,cfg,.false.,flux,code,right)
    if(code/=0)then
      if(present(status))status=code
      return
    endif
    ! Commit only when both boundary states have succeeded.
    do k=1,nd
      U(inlet_idx-k,:)=left
      U(outlet_idx+k,:)=right
    enddo
    if(present(status))status=0
  end subroutine
end module module_boundary_conditions
