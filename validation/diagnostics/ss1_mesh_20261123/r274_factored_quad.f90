!> Round 27.4 (P3.1): FACTORED / DIRECT primitive recovery against a quadruple-precision reference.
!> usage:  r274_factored_quad gen  STATES.txt        (double build: conservative states from (config, p, theta, j, e))
!>         r274_factored_quad rec  STATES.txt OUT.txt (any build: recover with FACTORED and DIRECT, 40 digits)
!> The states are written with 17 significant digits by the double build and read exactly by both builds, so the
!> quadruple run recovers the SAME conservative state. Physical scales of the solver decks (SI, omega_P = 101325 Pa,
!> omega_rho = 997.05 kg/m3). Diagnostic program, never linked into the solver.
program r274_factored_quad
  use mod_kinds,only:wp,i4
  use module_closure_law
  use module_find,only:compute_primitive_variables,recovery_bracket_refine
  implicit none
  real(wp),parameter::PI=acos(-1.0_wp),G=9.81_wp,D=0.05254_wp,MUL=8.9e-4_wp,MUG=1.85e-5_wp,SIG=7.28e-2_wp,EPS=4.6e-5_wp
  real(wp),parameter::WPR=101325.0_wp,WRHO=997.05_wp,TOL=1e-12_wp,TOLA=1e-13_wp
  real(wp)::WU,CG,CL,area
  character(len=8)::mode
  character(len=512)::fin,fout
  integer::un,uo,c,ip,it,ij,ie,ios,n
  real(wp)::thetas(3)=[2.334_wp,45.0_wp,76.3_wp],js(5)=[-2.0_wp,-0.3_wp,0.4_wp,2.0_wp,4.5_wp]
  real(wp)::es(8)=[1e-2_wp,1e-4_wp,1e-6_wp,1e-8_wp,1e-10_wp,1e-12_wp,1e-14_wp,0.0_wp],ps(2)=[2.0_wp,5.0_wp]
  real(wp)::p,rl,rg,th,j,e,q0,qj,qe,qrl,qrg,al,u(3),uf(6),ud(6)
  integer::st,sf,sd,nn,ki(3)
  integer(8)::mi(3)
  logical::kink
  WU=sqrt(WPR/WRHO);CG=289.91024473102016_wp/WU;CL=1498.0_wp/WU;area=PI*D*D/4
  recovery_bracket_refine=.true.
  call get_command_argument(1,mode);call get_command_argument(2,fin);call get_command_argument(3,fout)
  if(trim(mode)=='gen')then
    open(newunit=un,file=trim(fin),status='replace')
    do c=1,3,2
      call set_config(c,1)
      do ip=1,2
        p=ps(ip)*1e5_wp/WPR;rl=(1.0_wp+(p-1.0_wp)/(CL*CL))*WRHO;rg=p/(CG*CG)*WRHO
        do it=1,3
          th=thetas(it)*PI/180
          do ij=1,5
            j=js(ij)
            do ie=1,8
              e=es(ie)
              call drift_q_si(j,e,rl,rg,th,D,G,SIG,q0,qj,qe,qrl,qrg,kink,st)
              if(st/=0)cycle
              al=1.0_wp-e
              u(1)=e*rl/WRHO;u(2)=al*rg/WRHO
              u(3)=u(1)*(j-al*q0)/WU+u(2)*(j+e*q0)/WU
              ! exact transfer: integer mantissa and binary exponent of each double (x = m 2**k)
              write(un,'(i2,1x,f4.1,1x,f10.5,1x,f8.3,1x,es10.2,3(1x,i20,1x,i6))')c,ps(ip),thetas(it),j,e, &
                (int(scale(fraction(u(n)),digits(u(n))),8),exponent(u(n))-digits(u(n)),n=1,3)
            enddo
          enddo
        enddo
      enddo
    enddo
    close(un)
  else
    open(newunit=un,file=trim(fin),status='old')
    open(newunit=uo,file=trim(fout),status='replace')
    nn=0
    do
      read(un,*,iostat=ios)c,p,th,j,e,(mi(n),ki(n),n=1,3)
      if(ios/=0)exit
      do n=1,3
        u(n)=real(mi(n),wp)*2.0_wp**ki(n)
      enddo
      th=th*PI/180
      call set_config(c,1);call rec(u,th,uf,sf)
      call set_config(c,0);call rec(u,th,ud,sd)
      write(uo,'(i2,1x,f4.1,1x,f8.3,1x,f6.2,1x,es10.2,1x,i2,6(1x,es45.36e3),1x,i2,6(1x,es45.36e3))')c,p,th*180/PI,j,e, &
        sf,uf,sd,ud
      nn=nn+1
    enddo
    close(uo)
    write(*,'(a,i0,a,i0)')'recovered states: ',nn,'  precision digits: ',precision(1.0_wp)
  endif
contains
  subroutine rec(uu,thv,o,s)
    !! o = [u_l, u_g, alpha, p, F1 = U1 u_l, F3 = U1 u_l^2 + U2 u_g^2 + Pi p] (nondimensional)
    real(wp),intent(in)::uu(3),thv
    real(wp),intent(out)::o(6)
    integer,intent(out)::s
    real(wp)::a_,rl_,rg_,p_,ul_,ug_,h_,j_
    integer(i4)::ix_,s_
    o=0
    call compute_primitive_variables(uu(1),uu(2),uu(3),thv,CG,CL,1.0_wp,1.0_wp,D,area,EPS,G,MUL,MUG,SIG,1.0_wp,WU,WRHO, &
      TOL,TOLA,100_i4,a_,rl_,rg_,p_,ul_,ug_,ix_,status=s_,closure_id=2,holdup=h_,jmix=j_)
    s=s_
    if(s_/=0)return
    o=[ul_,ug_,a_,p_,uu(1)*ul_,uu(1)*ul_**2+uu(2)*ug_**2+p_]
  end subroutine
  subroutine set_config(cc,fac)
    integer,intent(in)::cc,fac
    bendiksen_form_id=0;bendiksen_blend_id=0;bendiksen_downflow_id=0;bendiksen_linear_transition=.false.
    drift_gas_limit_id=0;drift_relation_id=0;gas_limit_b=0.3_wp;drift_factored_id=0
    select case(cc)
    case(1);bendiksen_form_id=2;bendiksen_blend_id=3;bendiksen_downflow_id=1;drift_gas_limit_id=1
    case(3);drift_relation_id=1
    end select
    drift_factored_id=fac
  end subroutine
end program r274_factored_quad
