program test_junction_seal_flux_scale
  !! Round 27 (P1.5, family B): liquid-left seal face (tracked pipe front, single-phase liquid pipe trace,
  !! Bendiksen riser) through LIQUID FLOW REVERSAL at the junction. Base states = the inner problem dumped at the
  !! first 1623 of case T3C04 (round 27 fixture: pipe liquid x, riser base y with alpha ~ 1e-7, accepted state
  !! 56.2325 s); the liquid momentum of both cells is swept through zero (riser liquid falling back into the pipe).
  !! Independent checks (only public face outputs are used):
  !!  (1) junction_seal_flux_scale='ACOUSTIC' solves the face at every point of the sweep (no 1623/1624);
  !!  (2) independent liquid-wave check of the accepted face: F1_L = m + (u - c)(rho(p_L*) - rho) recomputed from
  !!      the reported pipe trace pressure p_L* agrees with the face flux within junction_seal_face_tol * P/c
  !!      (P = pi_P p_L*, the pressure scale of the momentum condition), and the gas flux is exactly zero;
  !!  (3) the face mass flux changes sign exactly once along the sweep and is monotone (continuous reversal);
  !!  (4) where the legacy 'FLUX' scale converges, both scales give the same face flux within the tolerance;
  !!  (5) the legacy scale fails somewhere in the sweep near F1 = 0 (documents the defect; informative count).
  use mod_kinds,only:wp
  use module_config,only:sim_config_t
  use module_simulate_pipe_riser,only:pipeline_riser_simulator_t,CLOSURE_LIQUID
  use module_closure_law,only:bendiksen_linear_transition
  use,intrinsic::ieee_arithmetic,only:ieee_is_finite
  implicit none
  type(sim_config_t)::cfg
  type(pipeline_riser_simulator_t)::sim
  integer,parameter::NS=81
  real(wp),parameter::x0(3)=[1.00005927461732846_wp,0.0_wp,3.18381393886175328e-3_wp]
  real(wp),parameter::y0(3)=[1.00001455575363751_wp,1.24778912639787841e-7_wp,9.13329376234362942e-4_wp]
  real(wp),parameter::thl=-3.49065850398865909e-2_wp,thr=4.07312955980158181e-2_wp
  real(wp)::x(3),y(3),fa(3),fb(3),fm(3),fp(3),tr(6),info(3),pipl,al,f1l,rl,s,f1(NS),gmax,dev,devmax
  integer::st,stf,k,n,fails,nflux_fail,nchg,nboth
  logical::mono
  n=0;fails=0;nflux_fail=0;nboth=0;devmax=0;gmax=0;f1=0
  bendiksen_linear_transition=.false.
  call base()
  pipl=cfg%omega_P/(cfg%omega_rho*cfg%omega_u**2);al=sqrt(pipl)*cfg%nCl
  do k=1,NS
    s=-1.0_wp+2.0_wp*real(k-1,wp)/real(NS-1,wp)          ! sweep factor of the liquid momentum: +1 ... -1 ... reversed
    s=-s*16.0_wp                                          ! |U3| up to 16x the dumped values (0.05 / 0.015)
    x=x0;y=y0;x(3)=s*x0(3);y(3)=s*y0(3)
    cfg%junction_seal_flux_scale='ACOUSTIC';call sim%init(cfg)
    call sim%face_pair(x,y,thl,thr,fm,fp,st,junction_trace=tr,left_cell=3,junction_seal_info=info, &
      force_ids=[CLOSURE_LIQUID,2])
    call chk(st==0,'ACOUSTIC: liquid-left face solved')
    if(st/=0)then
      write(*,'(a,i0,a,i0)')'  ACOUSTIC failed at point ',k,' status ',st;cycle
    endif
    fa=fm;f1(k)=fm(1)
    call chk(all(fm==fp),'one flux vector for both cells')
    call chk(fm(2)==0.0_wp,'gas flux exactly zero (liquid traces)')
    rl=cfg%nrho_l0+(tr(1)-cfg%nP_l0)/cfg%nCl**2
    f1l=x(3)+(x(3)/x(1)-al)*(rl-x(1))
    dev=abs(f1l-fm(1))/(cfg%junction_seal_face_tol*pipl*tr(1)/al)
    devmax=max(devmax,dev)
    call chk(dev<=1.0_wp,'independent liquid-wave trace: |F1_L - F1| <= tol * P/c')
    cfg%junction_seal_flux_scale='FLUX';call sim%init(cfg)
    call sim%face_pair(x,y,thl,thr,fb,fp,stf,left_cell=3,junction_seal_info=info,force_ids=[CLOSURE_LIQUID,2])
    if(stf/=0)then
      nflux_fail=nflux_fail+1
      call chk(stf==1623.or.stf==1624,'FLUX: failure is the inner-Newton status (1623/1624), nothing else')
    else
      nboth=nboth+1
      call chk(abs(fb(1)-fa(1))<=2*cfg%junction_seal_face_tol*pipl*tr(1)/al,'FLUX and ACOUSTIC: same F1 within tolerance')
      call chk(abs(fb(3)-fa(3))<=2*cfg%junction_seal_face_tol*pipl*tr(1),'FLUX and ACOUSTIC: same F3 within tolerance')
    endif
  enddo
  nchg=0;mono=.true.
  do k=2,NS
    if(f1(k)*f1(k-1)<0.0_wp)nchg=nchg+1
    if(f1(k)>f1(k-1))mono=.false.
  enddo
  call chk(nchg==1,'face mass flux changes sign exactly once (continuous reversal)')
  call chk(mono,'face mass flux monotone in the liquid momentum of the cells')
  write(*,'(a,i0,a,i0,a,es10.3)')'  sweep points ',NS,'  FLUX failures ',nflux_fail,'  max |F1_L-F1|/(tol P/c) ',devmax
  write(*,'(a,2es13.5)')'  face F1 range (kg/m2/s) ',maxval(f1)*cfg%omega_rho*cfg%omega_u,minval(f1)*cfg%omega_rho*cfg%omega_u
  call chk(nflux_fail>0,'legacy FLUX scale fails near F1 = 0 (the family-B defect is reproduced)')
  call chk(nboth>0,'legacy FLUX scale converges away from F1 = 0')
  ! (6) admissibility boundary of the configuration (P1.3): the riser kinematic wave must stay right-going,
  ! lambda2 ~ u_g = C0 j + Vgj > 0 at the riser trace (alpha -> 0). Bendiksen (BBN 2010, Fr_j < 3.5) gives the
  ! falling-liquid limit j* = -Vgj/C0. Bisection on the riser liquid momentum for the first refusal; the refusal
  ! must be the wave-configuration status 1621 and the threshold within 2 % of j* (independent closure formulas).
  block
    real(wp)::lo_,hi_,mid_,jstar,vgj,c0,jfound
    integer::st_
    cfg%junction_seal_flux_scale='ACOUSTIC';call sim%init(cfg)
    c0=1.05_wp+0.15_wp*sin(thr);vgj=sqrt(cfg%G*cfg%D_H)*(0.35_wp*sin(thr)+0.54_wp*cos(thr))
    jstar=-vgj/c0
    lo_=0.0_wp;hi_=-20.0_wp*y0(1)                      ! nondimensional riser liquid momentum (u = U3/U1 * omega_u)
    x=x0;y=y0;y(3)=hi_
    call sim%face_pair(x,y,thl,thr,fm,fp,st_,left_cell=3,junction_seal_info=info,force_ids=[CLOSURE_LIQUID,2])
    call chk(st_/=0,'riser liquid falling at 2.6 m/s: liquid-left configuration refused')
    call chk(st_==1621,'refusal of the falling-liquid limit is the wave-configuration status 1621')
    do k=1,60
      mid_=0.5_wp*(lo_+hi_);y=y0;y(3)=mid_
      call sim%face_pair(x,y,thl,thr,fm,fp,st_,left_cell=3,junction_seal_info=info,force_ids=[CLOSURE_LIQUID,2])
      if(st_==0)then
        lo_=mid_
      else
        hi_=mid_
      endif
    enddo
    ! the condition holds at U_M, the riser state behind the right-going acoustic wave, i.e. at the junction trace;
    ! with a nearly stagnant pipe liquid and equal acoustic impedances its velocity is ~ the mean of the two cells
    ! (water hammer), so the CELL velocity at the limit is ~ 2 j*. The trace velocity is the face mass flux / U1*.
    y=y0;y(3)=lo_
    call sim%face_pair(x,y,thl,thr,fm,fp,st_,junction_trace=tr,left_cell=3,junction_seal_info=info,force_ids=[CLOSURE_LIQUID,2])
    rl=cfg%nrho_l0+(tr(6)-cfg%nP_l0)/cfg%nCl**2
    jfound=fm(1)/rl*cfg%omega_u
    write(*,'(a,f9.5,a,f9.5,a,f9.5,a)')'  falling-liquid limit: riser cell u = ',0.5_wp*(lo_+hi_)/y0(1)*cfg%omega_u, &
      ' m/s, junction trace j = ',jfound,' m/s, lambda2 = 0 prediction j* = ',jstar,' m/s'
    call chk(st_==0,'last admissible point solved')
    call chk(abs(jfound-jstar)<=0.02_wp*abs(jstar),'admissibility limit: trace velocity = -Vgj/C0 within 2 % (lambda2 = 0)')
  end block
  if(fails==0)then
    write(*,'(a,i0,a)')'PASS ',n,' checks test_junction_seal_flux_scale'
  else
    write(*,'(a,i0,a,i0)')'FAIL ',fails,' of ',n
    error stop 1
  endif
contains
  subroutine base()
    ! scales and fluids of the round-26 map decks (case T3C04): omega_u = 0.13 m/s, isothermal gas 290.7 m/s
    cfg%omega_rho=997.05_wp;cfg%omega_P=101325._wp;cfg%omega_u=0.13_wp
    cfg%nCl=1.48597661889987307e2_wp;cfg%nCg=2.88416846880980309e1_wp
    cfg%nrho_l0=1;cfg%nP_l0=1;cfg%nPs=2.1_wp
    cfg%D_H=.05254_wp;cfg%AREA=acos(-1._wp)*cfg%D_H**2/4;cfg%Lr=12.546253993197219_wp
    cfg%eps=4.6e-5_wp;cfg%G=9.81_wp;cfg%mu_l=.00089_wp;cfg%mu_g=.0000185_wp;cfg%sigma=.0728_wp
    cfg%tol=1e-12_wp;cfg%tola=1e-13_wp;cfg%nCells=6;cfg%num_dummy_cells=0;cfg%N_pipe=3
    cfg%junction_model='MATCHED';cfg%quad_points=3;cfg%junction_transmission='T1'
    cfg%junction_seal='LIQUID_BRIDGE';cfg%junction_seal_curve_steps=16
    cfg%closure_pipe=1;cfg%closure_riser=2
    allocate(cfg%thetav(6),cfg%cell_width(6));cfg%thetav=[thl,thl,thl,thr,thr,thr];cfg%cell_width=1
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
