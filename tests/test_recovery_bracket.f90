program test_recovery_bracket
  !! Round 27 (P2.2, family A): termination of the bracketed velocity recovery (module_find, recovery_root_test).
  !! States: Roe-path nodes dumped at the recovery failures 9214 of the R26 LINEAR reruns (T3C11, T3C05 x3, T3C06,
  !! T4C01), Bendiksen riser closure, transition band Fr_j in (3.495, 3.505).
  !!  (1) legacy termination ('RESIDUAL') reproduces the failure (status 4) on every dumped state;
  !!  (2) 'BRACKET' recovers every dumped state (status 0) and the recovered velocities satisfy the closure: the
  !!      residual evaluated independently by lei_fechamento_or_ndim_simp is at round-off (<= 1e-12 x velocity scale),
  !!      and the mixture momentum is reproduced;
  !!  (3) printed STEP form, sweep of the mixture momentum across Fr_j = 3.5 around the T3C11 state: 'BRACKET'
  !!      never invents a root in the gap (same failures as the legacy test) and gives bit-for-bit the legacy result
  !!      wherever the legacy test succeeds;
  !!  (4) LINEAR form, same sweep: 'BRACKET' has no failure; where the legacy test succeeds both are bit for bit equal.
  use mod_kinds,only:wp,i4
  use module_find,only:compute_primitive_variables,recovery_bracket_refine
  use module_closure_law,only:bendiksen_linear_transition,lei_fechamento_or_ndim_simp
  implicit none
  integer,parameter::NS=6,NW=401
  real(wp)::u(4,NS),cg(NS),wu(NS),njl(NS)
  real(wp),parameter::Cl=1.48597661889987307e2_wp,D=5.254e-2_wp,AREA=2.16805361678754777e-3_wp,EPS=4.6e-5_wp,G=9.81_wp
  real(wp),parameter::MUL=8.9e-4_wp,MUG=1.85e-5_wp,SIG=7.28e-2_wp,WRHO=997.05_wp,TOL=1e-12_wp,TOLA=1e-13_wp
  real(wp)::alpha,rhol,rhog,p,ul,ug,fr,res,ul2,ug2,a2,u3,j,scl,frmin,frmax
  integer(i4)::idx,st,st2,cd,k,i,nf_l,nf_b,nf_lin_l,nf_lin_b,nbit,ngap_new
  integer::n,fails
  character(len=12)::nm(NS)
  n=0;fails=0
  nm=[character(len=12)::'T3C11_1','T3C05_1','T3C05_4','T4C01_1','T3C06_1','T3C05_2']
  u(:,1)=[2.88937243230653340e-1_wp,1.98567473794809216e-3_wp,5.56041983611126889e-1_wp,6.52913789563197788e-1_wp]
  u(:,2)=[1.67094961772014772e-1_wp,2.17075591213854212e-3_wp,-5.34200993542537084e-3_wp,4.07312955980158181e-2_wp]
  u(:,3)=[2.04090919023023148e-1_wp,2.06881106089073889e-3_wp,6.91348509417637813e-1_wp,4.07312955980158181e-2_wp]
  u(:,4)=[1.64136811984071040e-1_wp,3.09054461035416887e-3_wp,-1.49492295909177744e-2_wp,4.07312955980158181e-2_wp]
  u(:,5)=[2.78616584940237666e-1_wp,1.99548117689508312e-3_wp,3.27506787513410669e-1_wp,2.39456158552474235e-1_wp]
  u(:,6)=[1.64413393128599927e-1_wp,2.21940596598312490e-3_wp,-6.64296162585935601e-2_wp,4.07312955980158181e-2_wp]
  cg=[2.87632437889791674e1_wp,2.87042724429079357e1_wp,2.87042724429079357e1_wp,2.86944321023915130e1_wp, &
      2.87583341288275065e1_wp,2.87042724429079357e1_wp]
  wu=[0.48_wp,0.13_wp,0.13_wp,0.46_wp,0.72_wp,0.13_wp]
  njl=[5.83333333333333370e-1_wp,7.69230769230769273e-1_wp,7.69230769230769273e-1_wp,3.47826086956521729e-1_wp, &
       4.02777777777777790e-1_wp,7.69230769230769273e-1_wp]
  bendiksen_linear_transition=.true.
  do i=1,NS
    recovery_bracket_refine=.false.
    call rec(i,u(3,i),st)
    call chk(st==4,'legacy termination reproduces the dumped failure (status 4): '//trim(nm(i)))
    recovery_bracket_refine=.true.
    call rec(i,u(3,i),st)
    call chk(st==0,'BRACKET recovers the dumped state: '//trim(nm(i)))
    if(st/=0)then
      write(*,'(2x,a8,a,i0)')nm(i),' BRACKET status ',st;cycle
    endif
    call lei_fechamento_or_ndim_simp(alpha,rhol,rhog,ul,ug,u(4,i),D,AREA,EPS,G,MUL,MUG,SIG,wu(i),WRHO,TOL,res, &
      closure_id=2,status=cd)
    scl=max(1.0_wp,abs(ul),abs(ug))
    j=alpha*ug+(1-alpha)*ul;fr=abs(j)*wu(i)/sqrt(G*D)
    write(*,'(2x,a8,a,es10.2,a,f9.6,a,f8.5)')nm(i),' closure residual ',abs(res)/scl,'  Fr_j ',fr,'  alpha ',alpha
    call chk(cd==0.and.abs(res)<=1e-12_wp*scl,'recovered velocities satisfy the closure at round-off: '//trim(nm(i)))
    call chk(abs((1-alpha)*rhol*ul+alpha*rhog*ug-u(3,i))<=1e-12_wp*max(abs(u(3,i)),(1-alpha)*rhol*abs(ul)), &
      'mixture momentum reproduced: '//trim(nm(i)))
    call chk(fr>3.494_wp.and.fr<3.506_wp,'root at a corner of the transition band: '//trim(nm(i)))
  enddo
  ! sweeps of the mixture momentum around the T3C11 state across the whole band
  nf_l=0;nf_b=0;nbit=0;ngap_new=0;nf_lin_l=0;nf_lin_b=0;frmin=huge(1.0_wp);frmax=0
  do k=0,NW-1
    u3=u(3,1)*(0.990_wp+0.020_wp*real(k,wp)/real(NW-1,wp))
    ! printed STEP form
    bendiksen_linear_transition=.false.
    recovery_bracket_refine=.false.;call rec(1,u3,st);ul2=ul;ug2=ug;a2=alpha
    recovery_bracket_refine=.true.;call rec(1,u3,st2)
    if(st/=0)nf_l=nf_l+1
    if(st2/=0)nf_b=nf_b+1
    if(st/=0.and.st2==0)ngap_new=ngap_new+1
    if(st==0.and.st2==0.and.ul==ul2.and.ug==ug2.and.alpha==a2)nbit=nbit+1
    if(st==0)then
      j=a2*ug2+(1-a2)*ul2;fr=abs(j)*wu(1)/sqrt(G*D);frmin=min(frmin,fr);frmax=max(frmax,fr)
    endif
    ! LINEAR (code of the published model)
    bendiksen_linear_transition=.true.
    recovery_bracket_refine=.false.;call rec(1,u3,st);ul2=ul;ug2=ug
    recovery_bracket_refine=.true.;call rec(1,u3,st2)
    if(st/=0)nf_lin_l=nf_lin_l+1
    if(st2/=0)nf_lin_b=nf_lin_b+1
    if(st==0.and.st2==0.and.(ul/=ul2.or.ug/=ug2))then
      call chk(.false.,'LINEAR: BRACKET differs from a successful legacy recovery')
    endif
  enddo
  write(*,'(a,i0,a,i0,a,i0,a,i0)')'  STEP sweep: legacy failures ',nf_l,', BRACKET failures ',nf_b,', roots invented ',ngap_new, &
    ', bitwise equal successes ',nbit
  write(*,'(a,2f10.6)')'  STEP sweep: Fr_j range of the recovered states ',frmin,frmax
  write(*,'(a,i0,a,i0)')'  LINEAR sweep: legacy failures ',nf_lin_l,', BRACKET failures ',nf_lin_b
  call chk(nf_l>0,'STEP sweep crosses the gap of the printed form (legacy refuses there)')
  call chk(ngap_new==0,'STEP: BRACKET never invents a root in the gap')
  call chk(nf_b==nf_l,'STEP: BRACKET refuses exactly where the legacy test refuses')
  call chk(nbit==NW-nf_l,'STEP: every successful recovery is bit for bit the legacy one')
  call chk(nf_lin_b==0,'LINEAR: BRACKET recovers every state of the sweep')
  if(fails==0)then
    write(*,'(a,i0,a)')'PASS ',n,' checks test_recovery_bracket'
  else
    write(*,'(a,i0,a,i0)')'FAIL ',fails,' of ',n
    error stop 1
  endif
contains
  subroutine rec(i_,u3_,st_)
    integer,intent(in)::i_
    real(wp),intent(in)::u3_
    integer(i4),intent(out)::st_
    call compute_primitive_variables(u(1,i_),u(2,i_),u3_,u(4,i_),cg(i_),Cl,1.0_wp,1.0_wp,D,AREA,EPS,G,MUL,MUG,SIG, &
      njl(i_),wu(i_),WRHO,TOL,TOLA,100_i4,alpha,rhol,rhog,p,ul,ug,idx,status=st_,closure_id=2)
  end subroutine
  subroutine chk(ok,label)
    logical,intent(in)::ok
    character(*),intent(in)::label
    n=n+1
    if(.not.ok)then
      fails=fails+1;write(*,'(2a)')'FAIL: ',label
    endif
  end subroutine
end program
