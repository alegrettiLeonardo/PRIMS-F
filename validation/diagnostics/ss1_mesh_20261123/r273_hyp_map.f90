!> Round 27.3 (P2.3): sampled hyperbolicity map of the riser drift relation in the FACTORED form, extended to the
!> experimental pressure range of Balino, Burr & Nemoto (2010) (separator pressure 2-4 bar a, riser base up to ~5.5 bar a),
!> to the gas limit (liquid holdup e = 1 - alpha down to 1e-14 and e = 0 exactly) and to reverse flow (j < 0).
!> For every state (configuration, p, theta, e, j): conservative state from (e, j) through the relation, primitive
!> recovery, flux Jacobian (module_jacobian, factored), eigenvalues (dgeev). A state counts as strictly hyperbolic when
!> the three eigenvalues are real and pairwise separated by more than 1e-6 max|lambda|.
!> This is a SAMPLED qualification, not a global proof. Output: one CSV line per (configuration, pressure).
!> Diagnostic program, never linked into the solver. Build: see r273_hyp_map.sh.
program r273_hyp_map
  use mod_kinds,only:wp,i4
  use module_closure_law
  use module_find,only:compute_primitive_variables,recovery_bracket_refine
  use module_jacobian,only:DFduj
  use module_lapack_small,only:dgeev_3x3
  implicit none
  real(wp),parameter::PI=acos(-1.0_wp),G=9.81_wp,D=0.05254_wp,MUL=8.9e-4_wp,MUG=1.85e-5_wp,SIG=7.28e-2_wp,EPS=4.6e-5_wp
  ! scales of the solver decks (run_metadata.txt): omega_P = 101325 Pa, omega_rho = 997.05 kg/m3, omega_u = sqrt(omega_P/omega_rho)
  ! = 10.081 m/s; C_g = 289.91 m/s (isothermal air), C_l = 1498 m/s. (The unit test test_factored_gas_limit uses an arbitrary
  ! consistent scaling with slower acoustics; this map uses the physical one.)
  real(wp),parameter::WPR=101325.0_wp,WRHO=997.05_wp,WU=sqrt(WPR/WRHO),TOL=1e-12_wp,TOLA=1e-13_wp
  real(wp),parameter::CG=289.91024473102016_wp/WU,Cl=1498.0_wp/WU
  integer,parameter::NC=3,NP=10,NT=9,NJ=181,NE=67
  character(len=26),parameter::cname(NC)=[character(len=26)::'B1984_VBHERM_DOWN+SHI_PROF','B1984_SMOOTH_DOWN+SHI_PROF','SHI2005']
  real(wp)::thetas(NT)=[2.334_wp,10.0_wp,20.0_wp,30.0_wp,40.0_wp,50.0_wp,60.0_wp,70.0_wp,76.3_wp]
  real(wp)::etail(8)=[1e-3_wp,1e-4_wp,1e-6_wp,1e-8_wp,1e-10_wp,1e-12_wp,1e-14_wp,0.0_wp]
  real(wp)::area,th,rl,rg,p,e,j,q0,qj,qe,qrl,qrg,al,u(3),f0(3),v0(3),a0(3,3),dul(3),dug(3),dj(3),wr(3),wi(3),vr(3,3),sep
  real(wp)::minsep,minsep_gas,worst(4),l2min,l2max,pbar
  integer::c,ip,it,iq,ie,st,m,ntot,nhyp,ncomplex,nclose,nstat,nkink,ngas,nrev,nl2neg,un
  logical::kink
  area=PI*D*D/4;recovery_bracket_refine=.true.
  open(newunit=un,file='hyp_map_r273.csv',status='replace')
  write(un,'(a)')'configuration,p_bar_a,states,strictly_hyperbolic,complex,near_coincident,status_nonzero,kink_skipped,'// &
    'states_e_le_1e-3,states_j_negative,states_lambda2_nonpositive,min_separation_m_s,min_separation_e_le_1e-3_m_s,'// &
    'worst_theta_deg,worst_e,worst_j_m_s,lambda2_min_m_s,lambda2_max_m_s'
  do c=1,NC
    call set_config(c)
    do ip=1,NP
      pbar=1.0_wp+0.5_wp*(ip-1);p=pbar*1.0e5_wp/WPR
      rl=(1.0_wp+(p-1.0_wp)/(Cl*Cl))*WRHO;rg=p/(CG*CG)*WRHO
      ntot=0;nhyp=0;ncomplex=0;nclose=0;nstat=0;nkink=0;ngas=0;nrev=0;nl2neg=0
      minsep=huge(1.0_wp);minsep_gas=huge(1.0_wp);worst=0;l2min=huge(1.0_wp);l2max=-huge(1.0_wp)
      do it=1,NT
        th=thetas(it)*PI/180
        do ie=1,NE
          if(ie<=NE-8)then
            e=1.0_wp-real(ie,wp)/real(NE-7,wp)        ! alpha = 1/60 ... 59/60
          else
            e=etail(ie-(NE-8))
          endif
          do iq=1,NJ
            j=-3.0_wp+0.05_wp*(iq-1)
            call drift_q_si(j,e,rl,rg,th,D,G,SIG,q0,qj,qe,qrl,qrg,kink,st)
            if(st/=0.or.kink)then
              nkink=nkink+1;cycle
            endif
            ntot=ntot+1
            al=1.0_wp-e
            u(1)=e*rl/WRHO;u(2)=al*rg/WRHO
            u(3)=u(1)*(j-al*q0)/WU+u(2)*(j+e*q0)/WU
            call fluxj(u,f0,v0,a0,dul,dug,dj,st)
            if(st/=0)then
              nstat=nstat+1;cycle
            endif
            call dgeev_3x3(a0,wr,wi,vr,m)
            if(m/=0.or.any(wi/=0.0_wp))then
              ncomplex=ncomplex+1;cycle
            endif
            sep=min(abs(wr(1)-wr(2)),abs(wr(1)-wr(3)),abs(wr(2)-wr(3)))
            if(.not.(sep>1e-6_wp*maxval(abs(wr))))then
              nclose=nclose+1;cycle
            endif
            nhyp=nhyp+1
            if(e<=1e-3_wp)ngas=ngas+1
            if(j<0.0_wp)nrev=nrev+1
            call sort3(wr)
            if(wr(2)<=0.0_wp)nl2neg=nl2neg+1
            l2min=min(l2min,wr(2)*WU);l2max=max(l2max,wr(2)*WU)
            if(sep*WU<minsep)then
              minsep=sep*WU;worst=[thetas(it),e,j,0.0_wp]
            endif
            if(e<=1e-3_wp)minsep_gas=min(minsep_gas,sep*WU)
          enddo
        enddo
      enddo
      write(un,'(a,",",f4.1,9(",",i0),2(",",es12.5),",",f6.2,",",es10.3,",",f6.2,2(",",es12.5))')trim(cname(c)),pbar,ntot,nhyp, &
        ncomplex,nclose,nstat,nkink,ngas,nrev,nl2neg,minsep,minsep_gas,worst(1),worst(2),worst(3),l2min,l2max
      write(*,'(a,f4.1,a,i0,a,i0,a,i0,a,i0,a,i0,a,es10.3)')trim(cname(c))//' p ',pbar,' states ',ntot,' hyperbolic ',nhyp, &
        ' complex ',ncomplex,' close ',nclose,' status ',nstat,' min sep m/s ',minsep
    enddo
  enddo
  close(un)
contains
  subroutine set_config(cc)
    integer,intent(in)::cc
    bendiksen_form_id=0;bendiksen_blend_id=0;bendiksen_downflow_id=0;bendiksen_linear_transition=.false.
    drift_gas_limit_id=0;drift_relation_id=0;gas_limit_b=0.3_wp;drift_factored_id=0
    select case(cc)
    case(1);bendiksen_form_id=2;bendiksen_blend_id=3;bendiksen_downflow_id=1;drift_gas_limit_id=1;drift_factored_id=1
    case(2);bendiksen_form_id=2;bendiksen_blend_id=2;bendiksen_downflow_id=1;drift_gas_limit_id=1;drift_factored_id=1
    case(3);drift_relation_id=1;drift_factored_id=1
    end select
  end subroutine
  subroutine fluxj(uu,ff,vv,aj,du1,du2,du3,istat)
    real(wp),intent(in)::uu(3)
    real(wp),intent(out)::ff(3),vv(3),aj(3,3),du1(3),du2(3),du3(3)
    integer,intent(out)::istat
    real(wp)::a_,rl_,rg_,p_,ul_,ug_,h_,j_
    integer(i4)::ix_,s_
    ff=0;vv=0;aj=0;du1=0;du2=0;du3=0
    call compute_primitive_variables(uu(1),uu(2),uu(3),th,CG,Cl,1.0_wp,1.0_wp,D,area,EPS,G,MUL,MUG,SIG,1.0_wp,WU,WRHO, &
      TOL,TOLA,100_i4,a_,rl_,rg_,p_,ul_,ug_,ix_,status=s_,closure_id=2,holdup=h_,jmix=j_)
    istat=s_
    if(s_/=0)return
    ff=[uu(1)*ul_,uu(2)*ug_,uu(1)*ul_**2+uu(2)*ug_**2+WPR/(WRHO*WU*WU)*p_]
    vv=[ul_,ug_,j_]
    aj=DFduj(a_,rl_,rg_,ul_,ug_,Cl,CG,th,D,area,EPS,G,MUL,MUG,SIG,WU,WRHO,WPR,TOL,status=s_,closure_id=2,holdup=h_, &
      dul_dU=du1,dug_dU=du2,dj_dU=du3)
    istat=s_
  end subroutine
  subroutine sort3(x)
    real(wp),intent(inout)::x(3)
    real(wp)::t
    if(x(1)>x(2))then;t=x(1);x(1)=x(2);x(2)=t;endif
    if(x(2)>x(3))then;t=x(2);x(2)=x(3);x(3)=t;endif
    if(x(1)>x(2))then;t=x(1);x(1)=x(2);x(2)=t;endif
  end subroutine
end program r273_hyp_map
