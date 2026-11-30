program test_front_subcell
  !! Round 17: sub-cell liquid front of the pipeline (junction_front='SUBCELL').
  !!  1. front_eos equals the pressure of point_state and stays defined for U2 <= 0;
  !!  2. front_split recovers a manufactured cell (stratified part + liquid part joined by the
  !!     Rankine-Hugoniot conditions of the front): phi, US, UL, s; conservation of the three
  !!     cell averages; continuity of the relative phase fluxes F - s U across the front;
  !!  3. the same reconstruction for phi > 1 (U2 < 0) and phi < 0 (step in which the front leaves
  !!     the cell), without clipping;
  !!  4. conservative remap of a face crossing in both directions (content of the two cells
  !!     unchanged, front position continuous);
  !!  5. single-phase liquid closure: flux, analytic Jacobian against differences, refusal of
  !!     U2 /= 0; liquid | liquid face: consistency, exact zero gas flux, Roe flux against an
  !!     independent evaluation;
  !!  6. derivatives of the reconstruction (front_cell_jac) against an independent difference;
  !!  7. round 18: reconstruction with the complete Rankine-Hugoniot conditions
  !!     (front_momentum_jump='RANKINE_HUGONIOT'): manufactured cells whose liquid part carries the
  !!     dynamic pressure jump; the three jump conditions and the three cell averages;
  !!  8. round 18: the same reconstruction with the riser closure (gas penetration front of the
  !!     riser, riser_front='HEAD'): manufactured cells, jump conditions, cell averages.
  use mod_kinds, only: wp
  use module_closure_law, only: STRATIFIED, BENDIKSEN
  use module_config, only: sim_config_t
  use module_simulate_pipe_riser, only: pipeline_riser_simulator_t, front_eos, front_split, front_cell_eval, &
       front_cell_jac, CLOSURE_LIQUID, front_pref
  implicit none
  real(wp), parameter :: PI=acos(-1.0_wp), D=0.05254_wp, G=9.81_wp, TH=-2.0_wp*PI/180
  type(sim_config_t) :: cfg
  type(pipeline_riser_simulator_t) :: sim
  real(wp) :: p,rl,rg,as,us(3),ul(3),u(3),v(6),f(3),s(3),a(3,3),ds(3,3),pip,uliq,sg
  real(wp) :: us2(3),ul2(3),phi2,s2,p2,rl2,rg2,w2,dp2,phis(7),srcm(3)
  real(wp) :: um(3),un(3),um2(3),un2(3),tot(3),h,fp(3),fm(3),vp(6),xr(3),fl(3),fr(3),ref(3)
  real(wp) :: dus(3,3),dul(3,3),dsm(3,3),du(3),usp(3),ulp(3),usm(3),ulm(3),ch,uh,wl,wr,e1,e3,a1,a3
  integer :: code,i,k,fails,nchk
  real(wp) :: rll,dpl,urh(3),resm,pl_
  fails=0;nchk=0
  cfg%omega_u=.53_wp;cfg%omega_rho=997.05_wp;cfg%omega_P=101325.0_wp
  cfg%nCl=1498.0_wp*sqrt(cfg%omega_rho/cfg%omega_P)
  cfg%nCg=343.0_wp*sqrt(cfg%omega_rho/cfg%omega_P)
  cfg%nrho_l0=1;cfg%nP_l0=1
  cfg%D_H=D;cfg%AREA=PI*D*D/4;cfg%eps=4.6e-5_wp;cfg%G=G;cfg%Lr=12.546253993197080_wp
  cfg%mu_l=.00089_wp;cfg%mu_g=.0000185_wp;cfg%sigma=.0728_wp
  cfg%tol=1e-13_wp;cfg%tola=1e-13_wp;cfg%maxit=100
  cfg%N_pipe=2;cfg%num_dummy_cells=1;cfg%nCells=6
  cfg%closure_pipe=STRATIFIED;cfg%closure_riser=BENDIKSEN;cfg%junction_model='MATCHED'
  call sim%init(cfg)
  pip=cfg%omega_P/(cfg%omega_rho*cfg%omega_u**2)
  front_pref=2.9e5_wp/cfg%omega_P   ! pressure of the accepted state (root selection for U2 < 0)
  ! stratified state of the sealed pipeline (2.9 bar, alpha = 0.559, liquid moving to the junction)
  p=2.9e5_wp/cfg%omega_P;as=0.559_wp
  rl=cfg%nrho_l0+(p-cfg%nP_l0)/cfg%nCl**2;rg=p/cfg%nCg**2
  us=[(1-as)*rl,as*rg,(1-as)*rl*1.9_wp]
  call sim%point_state(us,TH,v,f,s,a,ds,code,.false.,STRATIFIED)
  call check(code==0,'stratified reference state')
  sg=v(6);uliq=sg*as+(1-as)*v(5)
  ul=[rl,0.0_wp,rl*uliq]
  ! --- 1. EOS
  call front_eos(sim,us,p2,rl2,rg2,w2,dp2,code)
  call check(code==0.and.abs(p2-v(4))<=1e-12_wp*v(4).and.abs(w2-as)<=1e-12_wp,'front_eos = point_state pressure and void fraction')
  call front_eos(sim,ul,p2,rl2,rg2,w2,dp2,code)
  call check(code==0.and.w2==0.0_wp.and.abs(p2-p)<=1e-10_wp*p,'front_eos of a pure-liquid state')
  ! --- 2./3. manufactured cells
  phis=[0.0_wp,0.3_wp,0.9_wp,0.999999_wp,1.0_wp,1.2_wp,-0.3_wp]
  do i=1,size(phis)
    u=(1-phis(i))*us+phis(i)*ul
    call front_split(sim,u,TH,as,us2,ul2,phi2,s2,code)
    call check(code==0,'front_split evaluates',i)
    call check(abs(phi2-phis(i))<=1e-10_wp,'phi recovered',i)
    call check(maxval(abs(us2-us)/max(abs(us),1e-3_wp))<=1e-9_wp,'stratified part recovered',i)
    call check(maxval(abs(ul2-ul)/max(abs(ul),1e-3_wp))<=1e-9_wp,'liquid part recovered',i)
    call check(abs(s2-sg)<=1e-9_wp*max(abs(sg),1.0_wp),'front speed = gas velocity of the stratified part',i)
    call check(maxval(abs((1-phi2)*us2+phi2*ul2-u)/max(abs(u),1e-3_wp))<=1e-13_wp,'cell averages conserved by the split',i)
    call sim%point_state(us2,TH,vp,fp,s,a,ds,code,.false.,STRATIFIED)
    call check(code==0,'closure at the reconstructed stratified part',i)
    ! relative fluxes F - s U: gas vanishes on both sides, liquid is continuous
    call check(abs(fp(2)-s2*us2(2))<=1e-13_wp*max(abs(fp(2)),us2(2)),'relative gas flux F2 - s U2 = 0 at the front',i)
    call check(abs((fp(1)-s2*us2(1))-(ul2(3)-s2*ul2(1)))<=1e-12_wp*abs(ul2(3)),'relative liquid flux continuous across the front',i)
    if(phis(i)>1.0_wp)then
      call check(u(2)<0.0_wp,'phi > 1 is the extension with negative cell gas mass',i)
      call front_eos(sim,u,p2,rl2,rg2,w2,dp2,code)
      call check(code==0.and.w2<0.0_wp.and.abs(p2-p)<=1e-10_wp*p,'EOS extended through U2 = 0',i)
    endif
    call front_cell_eval(sim,u,TH,as,us2,ul2,phi2,s2,srcm,code)
    call check(code==0.and.srcm(1)==0.0_wp.and.srcm(2)==0.0_wp,'mixed source: no mass source',i)
  enddo
  call front_split(sim,us,TH,1.5_wp,us2,ul2,phi2,s2,code);call check(code/=0,'alpha_S outside (0,1) is refused')
  ! --- 4. remap of a crossing: upstream (phi = 1.05) and downstream (phi = -0.05)
  um=(1-1.05_wp)*us+1.05_wp*ul;un=us;tot=um+un          ! cell m and its upstream neighbour
  call front_split(sim,um,TH,as,us2,ul2,phi2,s2,code)
  un2=un+(um-ul2);um2=ul2
  call check(um2(2)==0.0_wp,'upstream crossing: the cell left behind is exactly gas-free')
  call check(maxval(abs(um2+un2-tot)/max(abs(tot),1e-3_wp))<=4*epsilon(1.0_wp),'upstream crossing: content of the two cells unchanged')
  call front_split(sim,un2,TH,as,us2,ul2,phi2,s2,code)
  call check(code==0.and.abs(phi2-0.05_wp)<=1e-9_wp,'upstream crossing: front position continuous (phi_new = phi - 1)')
  um=(1+0.05_wp)*us-0.05_wp*ul;un=ul;tot=um+un          ! cell m and its downstream (liquid) neighbour
  call front_split(sim,um,TH,as,us2,ul2,phi2,s2,code)
  un2=un+(um-us2);um2=us2
  call check(maxval(abs(um2+un2-tot)/max(abs(tot),1e-3_wp))<=4*epsilon(1.0_wp),'downstream crossing: content of the two cells unchanged')
  call front_split(sim,un2,TH,as,us2,ul2,phi2,s2,code)
  call check(code==0.and.abs(phi2-0.95_wp)<=1e-9_wp,'downstream crossing: front position continuous (phi_new = 1 + phi)')
  ! --- 5. single-phase liquid closure and liquid | liquid face
  call sim%point_state(ul,TH,v,f,s,a,ds,code,.true.,CLOSURE_LIQUID)
  call check(code==0.and.v(1)==0.0_wp.and.f(2)==0.0_wp,'liquid closure: alpha = 0 and zero gas flux')
  call check(abs(f(1)-ul(3))<=1e-15_wp.and.abs(f(3)-(ul(3)**2/ul(1)+pip*v(4)))<=1e-13_wp*abs(f(3)),'liquid closure: flux')
  call check(all(a(2,:)==0.0_wp).and.all(a(:,2)==0.0_wp),'liquid closure: gas row and column of the Jacobian are zero')
  do k=1,3,2
    h=merge(1e-9_wp,1e-6_wp,k==1)
    xr=ul;xr(k)=ul(k)+h;call sim%point_state(xr,TH,vp,fp,s,dus,dul,code,.false.,CLOSURE_LIQUID)
    xr=ul;xr(k)=ul(k)-h;call sim%point_state(xr,TH,vp,fm,s,dus,dul,code,.false.,CLOSURE_LIQUID)
    call check(maxval(abs(a(:,k)-(fp-fm)/(2*h))/max(1.0_wp,abs(a(:,k))))<=1e-5_wp,'liquid closure: Jacobian column against differences',k)
  enddo
  xr=ul;xr(2)=1e-9_wp
  call sim%point_state(xr,TH,vp,fp,s,dus,dul,code,.false.,CLOSURE_LIQUID)
  call check(code/=0,'liquid closure refuses a state with gas (no silent removal)')
  call sim%face_pair(ul,ul,TH,TH,fm,fp,code,force_ids=[CLOSURE_LIQUID,CLOSURE_LIQUID])
  call check(code==0.and.maxval(abs(fm-f))<=1e-13_wp*maxval(abs(f)).and.all(fm==fp),'liquid face: consistency')
  xr=[ul(1)*(1+3e-7_wp),0.0_wp,ul(3)*1.02_wp]
  call sim%point_state(xr,TH,vp,fr,s,dus,dul,code,.false.,CLOSURE_LIQUID);fl=f
  call sim%face_pair(ul,xr,TH,TH,fm,fp,code,force_ids=[CLOSURE_LIQUID,CLOSURE_LIQUID])
  call check(code==0.and.fm(2)==0.0_wp,'liquid face: gas flux exactly zero')
  ch=sqrt(pip)*cfg%nCl;wl=sqrt(ul(1));wr=sqrt(xr(1));uh=(wl*ul(3)/ul(1)+wr*xr(3)/xr(1))/(wl+wr)
  e1=uh-ch;e3=uh+ch
  a1=(e3*(xr(1)-ul(1))-(xr(3)-ul(3)))/(2*ch);a3=((xr(3)-ul(3))-e1*(xr(1)-ul(1)))/(2*ch)
  ref=0.5_wp*(fl+fr)-0.5_wp*(abs(e1)*a1*[1.0_wp,0.0_wp,e1]+abs(e3)*a3*[1.0_wp,0.0_wp,e3])
  call check(maxval(abs(fm-ref))<=1e-11_wp*maxval(abs(ref)),'liquid face: Roe flux against the wave decomposition')
  ! Roe property: F_R - F_L = A_Roe (U_R - U_L)
  call check(abs((fr(1)-fl(1))-(e1*a1+e3*a3))<=1e-9_wp*abs(fr(1)-fl(1)).and. &
             abs((fr(3)-fl(3))-(e1*e1*a1+e3*e3*a3))<=1e-7_wp*abs(fr(3)-fl(3)),'liquid face: Roe secant property')
  ! --- 6. derivatives of the reconstruction
  u=0.6_wp*us+0.4_wp*ul
  call front_cell_jac(sim,u,TH,as,dus,dul,dsm,code)
  call check(code==0,'front_cell_jac evaluates')
  du=[2e-9_wp*u(1),3e-6_wp*us(2),2e-5_wp*u(3)]
  call front_split(sim,u+du,TH,as,usp,ulp,phi2,s2,code)
  call front_split(sim,u-du,TH,as,usm,ulm,phi2,s2,code)
  call check(maxval(abs((usp-usm)/2-matmul(dus,du))/max(abs(matmul(dus,du)),1e-12_wp))<=1e-4_wp,'dUS/dU against an independent difference')
  call check(maxval(abs((ulp-ulm)/2-matmul(dul,du))/max(abs(matmul(dul,du)),1e-12_wp))<=1e-4_wp,'dUL/dU against an independent difference')
  ! --- 7. complete Rankine-Hugoniot reconstruction
  sim%cfg%front_momentum_jump='RANKINE_HUGONIOT'
  call sim%point_state(us,TH,v,f,s,a,ds,code,.false.,STRATIFIED)
  rll=rl;dpl=0
  do i=1,30
    uliq=sg+(1-as)*(rl/rll)*(v(5)-sg)
    dpl=(1-as)*rl*(v(5)-sg)*(v(5)-uliq)/pip
    rll=rl+dpl/cfg%nCl**2
  enddo
  urh=[rll,0.0_wp,rll*uliq]
  call check(dpl>0.0_wp,'dynamic pressure jump of the front is positive')
  do i=1,size(phis)
    u=(1-phis(i))*us+phis(i)*urh
    call front_split(sim,u,TH,as,us2,ul2,phi2,s2,code)
    call check(code==0.and.abs(phi2-phis(i))<=1e-9_wp,'RH: phi recovered',i)
    call check(maxval(abs(us2-us)/max(abs(us),1e-3_wp))<=1e-8_wp.and.maxval(abs(ul2-urh)/max(abs(urh),1e-3_wp))<=1e-8_wp, &
      'RH: both parts recovered',i)
    call check(maxval(abs((1-phi2)*us2+phi2*ul2-u)/max(abs(u),1e-3_wp))<=1e-12_wp,'RH: three cell averages conserved',i)
    call sim%point_state(us2,TH,vp,fp,s,a,ds,code,.false.,STRATIFIED)
    pl_=cfg%nP_l0+cfg%nCl**2*(ul2(1)-cfg%nrho_l0)
    call check(abs(fp(2)-s2*us2(2))<=1e-13_wp*max(abs(fp(2)),us2(2)),'RH: gas mass jump condition',i)
    call check(abs((fp(1)-s2*us2(1))-(ul2(3)-s2*ul2(1)))<=1e-12_wp*abs(ul2(3)),'RH: liquid mass jump condition',i)
    resm=(fp(3)-s2*us2(3))-(ul2(3)**2/ul2(1)+pip*pl_-s2*ul2(3))
    call check(abs(resm)<=1e-10_wp*pip*pl_,'RH: momentum jump condition with the dynamic pressure jump',i)
  enddo
  sim%cfg%front_momentum_jump='NONE'
  ! --- 8. riser penetration front: mixture (Bendiksen closure, inclined riser) below, liquid above
  as=0.06_wp
  us=[(1-as)*rl,as*rg,(1-as)*rl*0.8_wp]
  call sim%point_state(us,0.6_wp,v,f,s,a,ds,code,.false.,BENDIKSEN)
  call check(code==0.and.v(6)>v(5),'riser mixture state: the gas is faster than the liquid')
  sg=v(6);rll=rl;dpl=0
  do i=1,30
    uliq=sg+(1-as)*(rl/rll)*(v(5)-sg)
    dpl=(1-as)*rl*(v(5)-sg)*(v(5)-uliq)/pip
    rll=rl+dpl/cfg%nCl**2
  enddo
  urh=[rll,0.0_wp,rll*uliq]
  call check(dpl>0.0_wp,'riser front: dynamic pressure jump is positive')
  do i=1,size(phis)
    u=(1-phis(i))*us+phis(i)*urh
    call front_split(sim,u,0.6_wp,as,us2,ul2,phi2,s2,code,cid=BENDIKSEN,pref=p)
    call check(code==0.and.abs(phi2-phis(i))<=1e-9_wp,'riser front: liquid fraction recovered',i)
    call check(maxval(abs(us2-us)/max(abs(us),1e-3_wp))<=1e-8_wp.and.maxval(abs(ul2-urh)/max(abs(urh),1e-3_wp))<=1e-8_wp, &
      'riser front: both parts recovered',i)
    call check(maxval(abs((1-phi2)*us2+phi2*ul2-u)/max(abs(u),1e-3_wp))<=1e-12_wp,'riser front: three cell averages conserved',i)
    call sim%point_state(us2,0.6_wp,vp,fp,s,a,ds,code,.false.,BENDIKSEN)
    pl_=cfg%nP_l0+cfg%nCl**2*(ul2(1)-cfg%nrho_l0)
    call check(abs(s2-vp(6))<=1e-12_wp*abs(s2).and.abs(fp(2)-s2*us2(2))<=1e-13_wp*max(abs(fp(2)),us2(2)),'riser front: gas mass jump condition',i)
    call check(abs((fp(1)-s2*us2(1))-(ul2(3)-s2*ul2(1)))<=1e-12_wp*abs(ul2(3)),'riser front: liquid mass jump condition',i)
    resm=(fp(3)-s2*us2(3))-(ul2(3)**2/ul2(1)+pip*pl_-s2*ul2(3))
    call check(abs(resm)<=1e-10_wp*pip*pl_,'riser front: momentum jump condition',i)
  enddo
  if(fails/=0)then
    write(*,'(a,i0,a,i0)') 'FAIL: test_front_subcell ',fails,' of ',nchk
    error stop 1
  endif
  write(*,'(a,i0,a)') 'PASS: test_front_subcell (',nchk,' checks)'
contains
  subroutine check(ok,label,i)
    logical,intent(in)::ok
    character(*),intent(in)::label
    integer,intent(in),optional::i
    nchk=nchk+1
    if(.not.ok)then
      fails=fails+1
      if(present(i))then
        write(*,'(a,a,a,i0)') 'FAIL: ',label,' case ',i
      else
        write(*,'(a,a)') 'FAIL: ',label
      endif
    endif
  end subroutine check
end program test_front_subcell
