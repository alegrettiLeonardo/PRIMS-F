import io, os, re
W = os.path.expanduser('~/Documentos/PRIMS-F-ss1-mesh-20261123/scr/')


def load(n): return io.open(W + n, encoding='utf-8').read()
def save(n, s): io.open(W + n, 'w', encoding='utf-8', newline='\n').write(s)


def rep(s, a, b, n=1):
    assert s.count(a) == n, (a[:90], s.count(a))
    return s.replace(a, b)


def scoped(s, start, end, fn):
    a = s.index(start); b = s.index(end, a) + len(end)
    return s[:a] + fn(s[a:b]) + s[b:]


# ---------------------------------------------------------------- config / main
s = load('module_config.f90')
s = rep(s, """    character(len=12) :: boundary_jacobian_u2 = 'CENTERED'
""", """    character(len=12) :: boundary_jacobian_u2 = 'CENTERED'
    ! Round 18 (opt-in, needs junction_front='SUBCELL' and the Bendiksen riser closure, whose void
    ! wave is a contact discontinuity): 'TRACKED' follows, inside the riser, the gas tail left by
    ! the seal (liquid below, mixture above) and the gas penetration front of the blowout (mixture
    ! below, liquid above) with the same sub-cell reconstruction and conservative remap as the
    ! pipe front. Riser cells between them are single-phase liquid.
    character(len=12) :: riser_front = 'OFF'
""")
save('module_config.f90', s)
s = load('main.f90')
s = rep(s, """  character(len=12) :: gas_flux_positivity, newton_gas_update, boundary_jacobian_u2
""", """  character(len=12) :: gas_flux_positivity, newton_gas_update, boundary_jacobian_u2, riser_front
""")
s = rep(s, """                    newton_gas_update, boundary_jacobian_u2
""", """                    newton_gas_update, boundary_jacobian_u2, riser_front
""")
s = rep(s, """  boundary_jacobian_u2 = 'CENTERED'
""", """  boundary_jacobian_u2 = 'CENTERED'
  riser_front = 'OFF'
""")
s = rep(s, """    error stop 'Unknown boundary_jacobian_u2: use CENTERED (default) or FORWARD'
""", """    error stop 'Unknown boundary_jacobian_u2: use CENTERED (default) or FORWARD'
  if(trim(riser_front)/='OFF'.and.trim(riser_front)/='TRACKED') &
    error stop 'Unknown riser_front: use OFF (default) or TRACKED'
  if(trim(riser_front)=='TRACKED'.and.(trim(junction_front)/='SUBCELL'.or.closure_riser/=2)) &
    error stop 'riser_front=TRACKED needs junction_front=SUBCELL and closure_riser=2 (contact void wave)'
""")
s = rep(s, """  cfg%boundary_jacobian_u2 = boundary_jacobian_u2
""", """  cfg%boundary_jacobian_u2 = boundary_jacobian_u2
  cfg%riser_front = riser_front
""")
s = rep(s, """  if(trim(boundary_jacobian_u2)/='CENTERED')write(contract_unit,'(2a)')'boundary_jacobian_u2=',trim(boundary_jacobian_u2)
""", """  if(trim(boundary_jacobian_u2)/='CENTERED')write(contract_unit,'(2a)')'boundary_jacobian_u2=',trim(boundary_jacobian_u2)
  if(trim(riser_front)/='OFF')write(contract_unit,'(2a)')'riser_front=',trim(riser_front)
""")
save('main.f90', s)

# ---------------------------------------------------------------- solver module
s = load('module_simulate_pipe_riser.f90')
s = rep(s, """  real(wp),save,public :: front_pref=0
""", """  real(wp),save,public :: front_pref=0
  ! Round 18 (riser_front='TRACKED'): riser cells that hold the gas tail (liquid below, mixture
  ! above) and the gas penetration front (mixture below, liquid above); 0: none. Riser cells
  ! above max(head_cell, last pipe cell) and below tail_cell are single-phase liquid. Reference
  ! void fractions and pressures of the two reconstructions; void fraction of the riser trace of
  ! the last gas-transmitting junction solution.
  integer,save,public :: tail_cell=0, head_cell=0
  real(wp),save,public :: tail_alpha=0, head_alpha=0, tail_pref=0, head_pref=0, junction_rstar_last=0
""")
s = rep(s, """      if(present(i).and.front_cell>0)then
        if(i>front_cell)cid=CLOSURE_LIQUID
      endif
    endif
  end function cell_closure
""", """      if(present(i).and.front_cell>0)then
        if(i>front_cell)cid=CLOSURE_LIQUID
      endif
    else if(present(i).and.tail_cell>0)then
      if(i<tail_cell.and.i>max(head_cell,this%cfg%num_dummy_cells+this%cfg%N_pipe))cid=CLOSURE_LIQUID
    endif
  end function cell_closure
""")


def f_eos(t):
    t = rep(t, "  subroutine front_eos(this,U,p,rl,rg,w,dpdu1,code,u1_lo)\n", "  subroutine front_eos(this,U,p,rl,rg,w,dpdu1,code,u1_lo,pref)\n")
    t = rep(t, "    real(wp),intent(in),optional::u1_lo\n    real(wp)::a,q,b,disc,p2\n",
            "    real(wp),intent(in),optional::u1_lo,pref\n    real(wp)::a,q,b,disc,p2,pr\n    pr=front_pref;if(present(pref))pr=pref\n")
    t = rep(t, "if(U(2)<0.0_wp.and.front_pref>0.0_wp)then", "if(U(2)<0.0_wp.and.pr>0.0_wp)then")
    t = rep(t, "if(abs(p2-front_pref)<abs(p-front_pref))p=p2", "if(abs(p2-pr)<abs(p-pr))p=p2")
    return t


def f_split(t):
    t = rep(t, "  subroutine front_split(this,U,theta,alpha_s,US,UL,phi,sfr,code,u1_lo)\n", "  subroutine front_split(this,U,theta,alpha_s,US,UL,phi,sfr,code,u1_lo,cid,pref)\n")
    t = rep(t, "    real(wp),intent(in),optional::u1_lo\n    real(wp)::p,rl,rg,w,dpdu1,v(6),f(3),s(3),a(3,3),ds(3,3),m0,m1,m2,g0,g1,k,scl\n    integer::it\n",
            "    real(wp),intent(in),optional::u1_lo,pref\n    ! round 18: closure of the two-phase part (default 1, stratified pipe) and reference pressure\n"
            "    integer,intent(in),optional::cid\n    real(wp)::p,rl,rg,w,dpdu1,v(6),f(3),s(3),a(3,3),ds(3,3),m0,m1,m2,g0,g1,k,scl\n    integer::it,cidl\n    cidl=1;if(present(cid))cidl=cid\n")
    t = rep(t, """    if(trim(this%cfg%front_momentum_jump)=='RANKINE_HUGONIOT')then
      call front_split_rh(this,U,theta,alpha_s,US,UL,phi,sfr,code,u1_lo);return
    endif
    call front_eos(this,U,p,rl,rg,w,dpdu1,code,u1_lo)
""", """    if(trim(this%cfg%front_momentum_jump)=='RANKINE_HUGONIOT'.or.cidl/=1)then
      ! riser interfaces always use the complete jump conditions
      call front_split_rh(this,U,theta,alpha_s,US,UL,phi,sfr,code,cidl,u1_lo,pref);return
    endif
    call front_eos(this,U,p,rl,rg,w,dpdu1,code,u1_lo,pref)
""")
    t = rep(t, "code,.false.,1)", "code,.false.,cidl)", 2)
    return t


def f_split_rh(t):
    t = rep(t, "  subroutine front_split_rh(this,U,theta,alpha_s,US,UL,phi,sfr,code,u1_lo)\n", "  subroutine front_split_rh(this,U,theta,alpha_s,US,UL,phi,sfr,code,cid,u1_lo,pref)\n")
    t = rep(t, "    integer,intent(out)::code\n    real(wp),intent(in),optional::u1_lo\n    real(wp)::p,rl,rg,w,dpdu1,v(6),f(3),s(3),a(3,3),ds(3,3),m0,m1,m2,g0,g1,scl,dpl",
            "    integer,intent(out)::code\n    integer,intent(in)::cid\n    real(wp),intent(in),optional::u1_lo,pref\n    real(wp)::p,rl,rg,w,dpdu1,v(6),f(3),s(3),a(3,3),ds(3,3),m0,m1,m2,g0,g1,scl,dpl")
    t = rep(t, "call front_eos(this,ue,p,rl,rg,w,dpdu1,code,u1_lo)", "call front_eos(this,ue,p,rl,rg,w,dpdu1,code,u1_lo,pref)")
    t = rep(t, "code,.false.,1)", "code,.false.,cid)", 2)
    return t


def f_eval(t):
    t = rep(t, "  subroutine front_cell_eval(this,U,theta,alpha_s,US,UL,phi,sfr,S,code,u1_lo)\n", "  subroutine front_cell_eval(this,U,theta,alpha_s,US,UL,phi,sfr,S,code,u1_lo,cid,pref)\n")
    t = rep(t, "    real(wp),intent(in),optional::u1_lo\n    real(wp)::v(6),f(3),ss(3),sl(3),a(3,3),ds(3,3)\n",
            "    real(wp),intent(in),optional::u1_lo,pref\n    integer,intent(in),optional::cid\n    real(wp)::v(6),f(3),ss(3),sl(3),a(3,3),ds(3,3)\n    integer::cidl\n    cidl=1;if(present(cid))cidl=cid\n")
    t = rep(t, "call front_split(this,U,theta,alpha_s,US,UL,phi,sfr,code,u1_lo)", "call front_split(this,U,theta,alpha_s,US,UL,phi,sfr,code,u1_lo,cid,pref)")
    t = rep(t, "call this%point_state(US,theta,v,f,ss,a,ds,code,.false.,1)", "call this%point_state(US,theta,v,f,ss,a,ds,code,.false.,cidl)")
    return t


def f_jac(t):
    t = rep(t, "  subroutine front_cell_jac(this,U,theta,alpha_s,dus,dul,dsm,code,u1_lo)\n", "  subroutine front_cell_jac(this,U,theta,alpha_s,dus,dul,dsm,code,u1_lo,cid,pref)\n")
    t = rep(t, "    real(wp),intent(in),optional::u1_lo\n    real(wp)::h(3),up(3)", "    real(wp),intent(in),optional::u1_lo,pref\n    integer,intent(in),optional::cid\n    real(wp)::h(3),up(3)")
    t = rep(t, "call front_eos(this,U,p,rl,rg,w,dpdu1,code,u1_lo)", "call front_eos(this,U,p,rl,rg,w,dpdu1,code,u1_lo,pref)")
    t = rep(t, "c1,code,u1_lo)", "c1,code,u1_lo,cid,pref)")
    t = rep(t, "c2,code,u1_lo)", "c2,code,u1_lo,cid,pref)")
    return t


s = scoped(s, "  subroutine front_eos(this", "  end subroutine front_eos\n", f_eos)
s = scoped(s, "  subroutine front_split(this", "  end subroutine front_split\n", f_split)
s = scoped(s, "  subroutine front_split_rh(this", "  end subroutine front_split_rh\n", f_split_rh)
s = scoped(s, "  subroutine front_cell_eval(this", "  end subroutine front_cell_eval\n", f_eval)
s = scoped(s, "  subroutine front_cell_jac(this", "  end subroutine front_cell_jac\n", f_jac)

FFS = r'''  subroutine front_face_states(this,U,i,ua,ub,fid,code,u1_lo,kl,kr)
    !! Rounds 17/18: the two states (and closures) seen by the fixed face i|i+1 when interfaces are
    !! tracked. A tracked cell shows to each of its faces the part of its reconstruction that
    !! touches that face:
    !!   pipe front  (kind 1): stratified part to the left face, liquid part to the right face;
    !!   riser tail  (kind 2): liquid part to the lower face, mixture to the upper face;
    !!   riser head  (kind 3): mixture to the lower face, liquid part to the upper face.
    !! A liquid part is a single-phase liquid state (closure CLOSURE_LIQUID): the gas flux through a
    !! fixed face is zero only where the region next to it is liquid. kl, kr: kind of the tracked
    !! cell that supplied the left / right state (0: the cell state itself).
    class(pipeline_riser_simulator_t),intent(in)::this
    real(wp),intent(in)::U(:,:)
    integer,intent(in)::i
    real(wp),intent(out)::ua(3),ub(3)
    integer,allocatable,intent(inout)::fid(:)
    integer,intent(out)::code
    real(wp),intent(in),optional::u1_lo(:)
    integer,intent(out),optional::kl,kr
    real(wp)::u2p(3),ulq(3),frac,sfr
    integer::idl,idr,kkl,kkr
    code=0;ua=U(i,:);ub=U(i+1,:);kkl=0;kkr=0
    if(present(kl))kl=0
    if(present(kr))kr=0
    if(allocated(fid))deallocate(fid)
    if(front_cell<=0.and.tail_cell<=0.and.head_cell<=0)return
    if(i==front_cell)kkl=1
    if(i==tail_cell)kkl=2
    if(i==head_cell)kkl=3
    if(i+1==front_cell)kkr=1
    if(i+1==tail_cell)kkr=2
    if(i+1==head_cell)kkr=3
    if(kkl==0.and.kkr==0)return
    idl=cell_closure(this,this%cfg%thetav(i),i);idr=cell_closure(this,this%cfg%thetav(i+1),i+1)
    if(kkl/=0)then
      call tracked_split(this,U,i,kkl,u2p,ulq,frac,sfr,code,u1_lo)
      if(code/=0)return
      if(kkl==2)then
        ua=u2p
      else
        ua=ulq;idl=CLOSURE_LIQUID
      endif
    endif
    if(kkr/=0)then
      call tracked_split(this,U,i+1,kkr,u2p,ulq,frac,sfr,code,u1_lo)
      if(code/=0)return
      if(kkr==2)then
        ub=ulq;idr=CLOSURE_LIQUID
      else
        ub=u2p
      endif
    endif
    fid=[idl,idr]
    if(present(kl))kl=kkl
    if(present(kr))kr=kkr
  end subroutine front_face_states

  subroutine tracked_split(this,U,ic,kind,u2p,ulq,frac,sfr,code,u1_lo)
    !! reconstruction of tracked cell ic: two-phase part, liquid part, liquid length fraction, speed
    class(pipeline_riser_simulator_t),intent(in)::this
    real(wp),intent(in)::U(:,:)
    integer,intent(in)::ic,kind
    real(wp),intent(out)::u2p(3),ulq(3),frac,sfr
    integer,intent(out)::code
    real(wp),intent(in),optional::u1_lo(:)
    real(wp),allocatable::lo1
    if(present(u1_lo))lo1=u1_lo(ic)
    select case(kind)
    case(1)
      call front_split(this,U(ic,:),this%cfg%thetav(ic),front_alpha_s,u2p,ulq,frac,sfr,code,lo1)
    case(2)
      call front_split(this,U(ic,:),this%cfg%thetav(ic),tail_alpha,u2p,ulq,frac,sfr,code,lo1,this%cfg%closure_riser,tail_pref)
    case default
      call front_split(this,U(ic,:),this%cfg%thetav(ic),head_alpha,u2p,ulq,frac,sfr,code,lo1,this%cfg%closure_riser,head_pref)
    end select
  end subroutine tracked_split
'''
a = s.index("  subroutine front_face_states(this,U,i,ua,ub,fid,code,u1_lo)\n")
b = s.index("  end subroutine front_face_states\n") + len("  end subroutine front_face_states\n")
s = s[:a] + FFS + s[b:]

# face_pair: two liquid states never form a junction face; a liquid riser cell cannot receive gas
s = rep(s, """      ! liquid | liquid is an ordinary face; liquid | riser closure stays the junction face
      if(id_right==CLOSURE_LIQUID)match=.false.
    endif
""", """      ! liquid | liquid is an ordinary face; liquid | riser closure stays the junction face
      if(id_right==CLOSURE_LIQUID)match=.false.
    endif
    if(id_left==CLOSURE_LIQUID.and.id_right==CLOSURE_LIQUID)then
      if(match.and.t1)junction_config_last=7.0_wp   ! sealed: liquid on both sides of the junction
      match=.false.
    endif
""")
s = rep(s, """      if(id_left==CLOSURE_LIQUID)then
        ! round 17: the pipe side of the face is single-phase liquid (a liquid cell, or the liquid
        ! part of the cell that holds the tracked front)
        call t1s_liquid_left(x,y,thl_,thr_,flux,istat,spd,trace,info);return
      endif
""", """      junction_rstar_last=0.0_wp
      if(id_left==CLOSURE_LIQUID)then
        ! round 17: the pipe side of the face is single-phase liquid (a liquid cell, or the liquid
        ! part of the cell that holds the tracked front)
        call t1s_liquid_left(x,y,thl_,thr_,flux,istat,spd,trace,info);return
      endif
      if(id_right==CLOSURE_LIQUID)then
        ! round 18: gas of the pipe against a liquid riser cell needs the penetration front
        istat=1632;return
      endif
""")
s = rep(s, """        if(present(trace))trace=[v1(4),flux(1),flux(2),v1(1),v2(1),v2(4)]
        if(sjac_req)call t1s_ijac(4,zsol,qsol,x,y,thl_,thr_,sjac,sjac_stat)
""", """        if(present(trace))trace=[v1(4),flux(1),flux(2),v1(1),v2(1),v2(4)]
        junction_rstar_last=v2(1)
        if(sjac_req)call t1s_ijac(4,zsol,qsol,x,y,thl_,thr_,sjac,sjac_stat)
""")

# assemble: tracked cells and faces
s = rep(s, """    real(wp)::ua(3),ub(3),fus(3),ful(3),fphi,fsfr,fdus(3,3),fdul(3,3)
    integer,allocatable::fid(:)
""", """    real(wp)::ua(3),ub(3),fus(3),ful(3),fphi,fsfr,fdus(3,3),fdul(3,3)
    real(wp)::d2p(3,3,3),dlq(3,3,3)
    integer,allocatable::fid(:)
    integer::tk,tkl,tkr
""")
s = rep(s, """      if(i==front_cell)then
        ! cell that holds the front: source of the two parts; fluxes use US / UL (face loop)
        call front_cell_eval(this,U(i,:),this%cfg%thetav(i),front_alpha_s,fus,ful,fphi,fsfr,s,code,lo1)
        if(code==0.and.with_jac)call front_cell_jac(this,U(i,:),this%cfg%thetav(i),front_alpha_s,fdus,fdul,sj,code,lo1)
        if(code/=0)code=600+abs(code)
      else
""", """      tk=0
      if(i==front_cell)tk=1
      if(i==tail_cell)tk=2
      if(i==head_cell)tk=3
      if(tk==1)then
        ! cell that holds the front: source of the two parts; fluxes use US / UL (face loop)
        call front_cell_eval(this,U(i,:),this%cfg%thetav(i),front_alpha_s,fus,ful,fphi,fsfr,s,code,lo1)
        if(code==0.and.with_jac)call front_cell_jac(this,U(i,:),this%cfg%thetav(i),front_alpha_s,fdus,fdul,sj,code,lo1)
        if(code/=0)code=600+abs(code)
        if(with_jac)then
          d2p(:,:,1)=fdus;dlq(:,:,1)=fdul
        endif
      else if(tk>1)then
        ! round 18: riser cell that holds the gas tail (2) or the gas penetration front (3)
        call front_cell_eval(this,U(i,:),this%cfg%thetav(i),merge(tail_alpha,head_alpha,tk==2),fus,ful,fphi,fsfr,s,code,lo1, &
          this%cfg%closure_riser,merge(tail_pref,head_pref,tk==2))
        if(code==0.and.with_jac)call front_cell_jac(this,U(i,:),this%cfg%thetav(i),merge(tail_alpha,head_alpha,tk==2), &
          d2p(:,:,tk),dlq(:,:,tk),sj,code,lo1,this%cfg%closure_riser,merge(tail_pref,head_pref,tk==2))
        if(code/=0)code=600+abs(code)
      else
""")
s = rep(s, """      call front_face_states(this,U,i,ua,ub,fid,code,u1_lo)
      if(code/=0)then
        call failure(2631,i,'FACE');return
      endif
      if(allocated(lopair).and.front_cell>0)then
        ! reconstructed states are plain doubles
        if(i==front_cell-1)lopair(2)=0.0_wp
        if(i==front_cell.and.allocated(fid))lopair(1)=0.0_wp
      endif
""", """      call front_face_states(this,U,i,ua,ub,fid,code,u1_lo,tkl,tkr)
      if(code/=0)then
        call failure(2631,i,'FACE');return
      endif
      if(allocated(lopair))then
        ! reconstructed states are plain doubles
        if(tkr/=0)lopair(2)=0.0_wp
        if(tkl/=0)lopair(1)=0.0_wp
      endif
""")
s = rep(s, """      if(with_jac.and.front_cell>0)then
        ! chain rule through the reconstruction of the front cell
        if(i==front_cell-1)then
          jr=matmul(jr,fdus);kr=matmul(kr,fdus)
        else if(i==front_cell.and.allocated(fid))then
          jl=matmul(jl,fdul);kl=matmul(kl,fdul)
        endif
      endif
""", """      if(with_jac)then
        ! chain rule through the reconstruction of the tracked cells
        if(tkr==2)then
          jr=matmul(jr,dlq(:,:,2));kr=matmul(kr,dlq(:,:,2))
        else if(tkr/=0)then
          jr=matmul(jr,d2p(:,:,tkr));kr=matmul(kr,d2p(:,:,tkr))
        endif
        if(tkl==2)then
          jl=matmul(jl,d2p(:,:,2));kl=matmul(kl,d2p(:,:,2))
        else if(tkl/=0)then
          jl=matmul(jl,dlq(:,:,tkl));kl=matmul(kl,dlq(:,:,tkl))
        endif
      endif
""")

# simulate
s = rep(s, """    integer::unitgaspos,gaspos_steps
    logical::gas_exp
""", """    integer::unitgaspos,gaspos_steps
    logical::gas_exp,riser_on
    integer::unitriser,tail_event,head_event,riser_counts(8)
    real(wp)::tail_offset,head_offset,tail_top_alpha,riser_diag(8)
""")
s = rep(s, """    gas_exp=trim(this%cfg%newton_gas_update)=='EXPONENTIAL'
""", """    gas_exp=trim(this%cfg%newton_gas_update)=='EXPONENTIAL'
    riser_on=trim(this%cfg%riser_front)=='TRACKED'.and.front_subcell_on
    tail_cell=0;head_cell=0;tail_alpha=0;head_alpha=0;tail_pref=0;head_pref=0;junction_rstar_last=0
    tail_event=0;head_event=0;riser_counts=0;tail_offset=0;head_offset=0;tail_top_alpha=0;riser_diag=0
    if(riser_on)then
      open(newunit=unitriser,file=trim(this%cfg%out_dir)//'/riser_front.csv',status='replace')
      write(unitriser,'(a)')'step,time_s,tail_event,tail_cell_from_junction,tail_liquid_fraction,tail_position_m,tail_speed_m_s,'// &
        'tail_alpha_B,head_event,head_cell_from_junction,head_liquid_fraction,head_position_m,head_speed_m_s,head_alpha_B'
    endif
""")
s = rep(s, """            if(k==2.and.front_cell>0.and.i>=front_cell.and.i<=lo+this%cfg%N_pipe-1)cycle
            if(k==2.and.gas_exp)cycle
""", """            if(k==2.and.front_cell>0.and.i>=front_cell.and.i<=lo+this%cfg%N_pipe-1)cycle
            if(k==2.and.riser_tracked(i))cycle
            if(k==2.and.gas_exp)cycle
""")
s = rep(s, """              if(dx(2,i-lo+1)<0.0_wp.and.trial(i,2)>0.0_wp.and..not.(front_cell>0.and.i>=front_cell.and.i<=lo+this%cfg%N_pipe-1)) &
""", """              if(dx(2,i-lo+1)<0.0_wp.and.trial(i,2)>0.0_wp.and..not.riser_tracked(i).and. &
                 .not.(front_cell>0.and.i>=front_cell.and.i<=lo+this%cfg%N_pipe-1)) &
""")
s = rep(s, """      if(.not.converged)then
        if(termination_reason=='COMPLETED')then
          lastcode=6100
""", """      if(converged.and.(tail_cell>0.or.head_cell>0))then
        do ls=2,3
          i=merge(tail_cell,head_cell,ls==2)
          if(i<=0.or.i>hi)cycle
          call tracked_split(this,trial,i,ls,frus,frul,frphi,frsf,code)
          if(code/=0.or..not.(frphi>-1.0_wp.and.frphi<2.0_wp))then
            converged=.false.;accepted=.false.;lastcode=6200;termination_reason='FRONT_RANGE'
          endif
        enddo
      endif
      if(.not.converged)then
        if(termination_reason=='COMPLETED')then
          lastcode=6100
""")
s = rep(s, """        if(front_event==2.or.front_event==3)call apply_ghost_cells(U,this%cfg%num_dummy_cells)
      endif
      call front_refresh()
    end subroutine front_update
""", """        if(front_event==2.or.front_event==3)call apply_ghost_cells(U,this%cfg%num_dummy_cells)
      endif
      if(riser_on)call riser_update()
      call front_refresh()
      if(riser_on)call riser_refresh()
    end subroutine front_update
    logical function riser_tracked(ic)
      !! riser cells whose gas mass is not subject to the positivity cap of the Newton step: the
      !! two interface cells (their gas mass may cross zero in a crossing step) and the liquid cells
      integer,intent(in)::ic
      riser_tracked=.false.
      if(tail_cell<=0)return
      riser_tracked=ic>lo+this%cfg%N_pipe-1.and.ic<=tail_cell.and.ic>=max(head_cell,lo+this%cfg%N_pipe)
    end function riser_tracked
    subroutine riser_move(ifrom,ito,unew)
      !! conservative remap of a face crossing: cell ifrom becomes unew, the difference goes to ito
      integer,intent(in)::ifrom,ito
      real(wp),intent(in)::unew(3)
      real(wp)::d(3),rat
      rat=this%cfg%cell_width(ifrom)/this%cfg%cell_width(ito)
      d=U(ifrom,:)-unew;U(ifrom,:)=unew;U(ito,:)=U(ito,:)+d*rat
      if(allocated(ulo))then
        ulo(ito)=ulo(ito)+ulo(ifrom)*rat;ulo(ifrom)=0.0_wp
      endif
    end subroutine riser_move
    subroutine riser_update()
      !! Round 18: bookkeeping of the tracked riser interfaces at an ACCEPTED state.
      !! Events: 1 created, 2 crossed the upper face, 3 crossed the lower face, 4 reached the
      !! junction and disappeared, 5 tail left a riser without gas, 6 head met the tail (the riser
      !! cells are regular again). Every crossing is the conservative remap of riser_move.
      integer::iN,r,h,fc
      real(wp)::u2p(3),ulq(3),frac,sf,an,an2
      iN=lo+this%cfg%N_pipe-1
      tail_event=0;head_event=0;fc=0
      if(tail_cell>0.and.tail_cell<=hi)then
        r=tail_cell
        call tracked_split(this,U,r,2,u2p,ulq,frac,sf,fc)
        if(fc/=0)then
          finstatus=6203;return
        endif
        if(frac>=1.0_wp)then
          if(r==hi)then
            if(U(r,2)==0.0_wp)then
              tail_cell=hi+1;tail_event=5
            endif
          else
            call front_alpha_of(r+1,an,fc)
            an2=an
            if(fc==0.and.r+2<=hi)call front_alpha_of(r+2,an2,fc)
            if(fc/=0)then
              finstatus=6203;return
            endif
            call riser_move(r,r+1,ulq)
            tail_cell=r+1;tail_event=2;riser_counts(1)=riser_counts(1)+1
            tail_offset=an-an2;tail_top_alpha=an
          endif
        else if(frac<=0.0_wp)then
          if(r==iN+1)then
            tail_cell=0;tail_event=4
          else if(r-1==head_cell)then
            call riser_move(r,r-1,u2p)
            tail_cell=0;head_cell=0;tail_event=6;head_event=6;riser_counts(5)=riser_counts(5)+1
          else
            call riser_move(r,r-1,u2p)
            tail_cell=r-1;tail_offset=0.0_wp;tail_event=3;riser_counts(2)=riser_counts(2)+1
          endif
        endif
      endif
      if(head_cell>0)then
        h=head_cell
        call tracked_split(this,U,h,3,u2p,ulq,frac,sf,fc)
        if(fc/=0)then
          finstatus=6204;return
        endif
        if(frac<=0.0_wp)then
          call riser_move(h,h+1,u2p)
          if(h+1==tail_cell)then
            head_cell=0;tail_cell=0;head_event=6;tail_event=6;riser_counts(5)=riser_counts(5)+1
          else
            head_cell=h+1;head_offset=0.0_wp;head_event=2;riser_counts(3)=riser_counts(3)+1
          endif
        else if(frac>=1.0_wp)then
          if(h==iN+1)then
            ! no gas is left behind the penetration front: the riser base is liquid again
            call riser_move(h,iN,ulq)
            head_cell=0;head_event=4
            if(front_cell==0)then
              call front_alpha_of(iN,an,fc)
              if(fc==0)call front_alpha_of(iN-1,an2,fc)
              if(fc/=0)then
                finstatus=6204;return
              endif
              front_cell=iN;front_offset=an-an2;front_formed=front_formed+1;front_event=1
            endif
          else
            call front_alpha_of(h-1,an,fc)
            an2=junction_rstar_last
            if(fc==0.and.h-2>iN)call front_alpha_of(h-2,an2,fc)
            if(fc/=0)then
              finstatus=6204;return
            endif
            call riser_move(h,h-1,ulq)
            head_cell=h-1;head_offset=an-an2;head_event=3;riser_counts(4)=riser_counts(4)+1
          endif
        endif
      endif
      if(front_event==1.and.tail_cell==0.and.head_cell==0)then
        ! the junction sealed: the gas tail starts at the riser base
        call front_alpha_of(iN+1,an,fc)
        if(fc==0)call front_alpha_of(iN+2,an2,fc)
        if(fc/=0)then
          finstatus=6203;return
        endif
        tail_cell=iN+1;tail_offset=an-an2;tail_top_alpha=an;tail_event=1;riser_counts(6)=riser_counts(6)+1
      else if(front_event==4.and.tail_cell>0)then
        ! the pipe front reached the junction: gas arrives at a riser base that is liquid
        if(tail_cell==iN+1)then
          tail_cell=0;tail_event=6
        else if(head_cell==0)then
          head_cell=iN+1;head_offset=0.0_wp;head_alpha=0.1_wp;head_event=1;riser_counts(7)=riser_counts(7)+1
        endif
      endif
      if(tail_event/=0.or.head_event/=0)call apply_ghost_cells(U,this%cfg%num_dummy_cells)
    end subroutine riser_update
    subroutine riser_refresh()
      !! reference void fractions of the riser interfaces for the next step and diagnostics
      integer::iN,fc
      real(wp)::an,u2p(3),ulq(3),frac,sf,v_(6),f_(3),s_(3),a_(3,3),d_(3,3)
      iN=lo+this%cfg%N_pipe-1
      riser_diag=0.0_wp;fc=0
      if(tail_cell>0.and.tail_cell<=hi)then
        if(tail_cell==hi)then
          tail_alpha=tail_top_alpha
        else
          call front_alpha_of(tail_cell+1,an,fc)
          tail_alpha=an+tail_offset
        endif
        if(fc==0)call tracked_split(this,U,tail_cell,2,u2p,ulq,frac,sf,fc)
        if(fc==0)call this%point_state(u2p,thetav(tail_cell),v_,f_,s_,a_,d_,fc,.false.,this%cfg%closure_riser)
        if(fc/=0)then
          finstatus=6203;return
        endif
        tail_pref=v_(4)
        riser_diag(1:4)=[frac,(real(tail_cell-iN-1,wp)+frac)*this%cfg%cell_width(tail_cell)*this%cfg%Lr,sf*this%cfg%omega_u,tail_alpha]
      else
        tail_alpha=0.0_wp;tail_pref=0.0_wp
      endif
      if(head_cell>0)then
        if(head_cell==iN+1)then
          if(junction_rstar_last>0.0_wp)head_alpha=junction_rstar_last
        else
          call front_alpha_of(head_cell-1,an,fc)
          head_alpha=an+head_offset
        endif
        if(fc==0)call tracked_split(this,U,head_cell,3,u2p,ulq,frac,sf,fc)
        if(fc==0)call this%point_state(u2p,thetav(head_cell),v_,f_,s_,a_,d_,fc,.false.,this%cfg%closure_riser)
        if(fc/=0)then
          finstatus=6204;return
        endif
        head_pref=v_(4)
        riser_diag(5:8)=[frac,(real(head_cell-iN-1,wp)+1.0_wp-frac)*this%cfg%cell_width(head_cell)*this%cfg%Lr,sf*this%cfg%omega_u,head_alpha]
      else
        head_alpha=0.0_wp;head_pref=0.0_wp
      endif
    end subroutine riser_refresh
""")
s = rep(s, """      if(dynamic_on)then
        first_drift=0;regime_maxm=-huge(1.0_wp)
""", """      if(riser_on)write(unitriser,'(i0,",",es24.16,2(",",i0),4(",",es24.16),2(",",i0),4(",",es24.16))')step,tcur*this%cfg%omega_t, &
        tail_event,merge(tail_cell-(lo+this%cfg%N_pipe-1),0,tail_cell>0),riser_diag(1:4), &
        head_event,merge(head_cell-(lo+this%cfg%N_pipe-1),0,head_cell>0),riser_diag(5:8)
      if(dynamic_on)then
        first_drift=0;regime_maxm=-huge(1.0_wp)
""")
s = rep(s, """      if(front_subcell_on)then
        write(unitstat,'(a,i0)') 'front_formed=',front_formed
""", """      if(riser_on)then
        write(unitstat,'(a,i0)') 'riser_tail_created=',riser_counts(6)
        write(unitstat,'(a,i0)') 'riser_tail_crossings_up=',riser_counts(1)
        write(unitstat,'(a,i0)') 'riser_tail_crossings_down=',riser_counts(2)
        write(unitstat,'(a,i0)') 'riser_head_created=',riser_counts(7)
        write(unitstat,'(a,i0)') 'riser_head_crossings_up=',riser_counts(3)
        write(unitstat,'(a,i0)') 'riser_head_crossings_down=',riser_counts(4)
        write(unitstat,'(a,i0)') 'riser_head_tail_merges=',riser_counts(5)
      endif
      if(front_subcell_on)then
        write(unitstat,'(a,i0)') 'front_formed=',front_formed
""")
s = rep(s, """    if(gaspos_mode>0)close(unitgaspos)
""", """    if(gaspos_mode>0)close(unitgaspos)
    if(riser_on)close(unitriser)
""")
save('module_simulate_pipe_riser.f90', s)
print('patched 18d')
