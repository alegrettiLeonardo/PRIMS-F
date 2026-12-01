!> Round 27.4: concavity of the gas flux f(alpha) = alpha u_g(alpha; j) of the riser drift relations at fixed j (argument of
!> SEALED_FACE_CRITERION.md). Second differences on a uniform alpha grid (h = 1e-3), physical scales (SI), p = 1..5.5 bar a,
!> riser inclinations 2.334..76.3 deg, j = -3..6 m/s. Reports the fraction of grid points with f'' > 0 (non-concave) per
!> configuration and the alpha range where it happens. Diagnostic program, never linked into the solver.
program r274_concavity
  use mod_kinds,only:wp
  use module_closure_law
  implicit none
  real(wp),parameter::PI=acos(-1.0_wp),G=9.81_wp,D=0.05254_wp,SIG=7.28e-2_wp
  real(wp),parameter::CG=289.91024473102016_wp,CL=1498.0_wp,RHOL0=997.05_wp
  character(len=26),parameter::cname(3)=[character(len=26)::'B1984_VBHERM_DOWN+SHI_PROF','B1984_SMOOTH_DOWN+SHI_PROF','SHI2005']
  real(wp)::thetas(9)=[2.334_wp,10.0_wp,20.0_wp,30.0_wp,40.0_wp,50.0_wp,60.0_wp,70.0_wp,76.3_wp]
  real(wp)::p,rl,rg,th,j,a,h,fm,f0,fp,d2,amin,amax
  integer::c,ip,it,ij,ia,n,npos,st
  h=1e-3_wp
  do c=1,3
    call set_config(c)
    n=0;npos=0;amin=2;amax=-1
    do ip=1,10
      p=(1.0_wp+0.5_wp*(ip-1))*1e5_wp;rl=RHOL0+(p-101325.0_wp)/CL**2;rg=p/CG**2
      do it=1,9
        th=thetas(it)*PI/180
        do ij=0,180
          j=-3.0_wp+0.05_wp*ij
          do ia=2,998
            a=ia*h
            call fval(a-h,fm,st);if(st/=0)cycle
            call fval(a,f0,st);if(st/=0)cycle
            call fval(a+h,fp,st);if(st/=0)cycle
            d2=(fp-2*f0+fm)/h**2
            n=n+1
            if(d2>1e-9_wp*max(abs(f0),1e-6_wp)/h**2*h)then
              npos=npos+1;amin=min(amin,a);amax=max(amax,a)
            endif
          enddo
        enddo
      enddo
    enddo
    write(*,'(a,a,i0,a,i0,a,f8.4,a,2f7.3)')trim(cname(c)),': points ',n,' with f''''>0: ',npos, &
      ' fraction ',real(npos,wp)/max(n,1),'  alpha range ',amin,amax
  enddo
contains
  subroutine fval(al,f,stt)
    real(wp),intent(in)::al
    real(wp),intent(out)::f
    integer,intent(out)::stt
    real(wp)::q,qj,qe,qrl,qrg,e
    logical::kink
    e=1.0_wp-al
    call drift_q_si(j,e,rl,rg,th,D,G,SIG,q,qj,qe,qrl,qrg,kink,stt)
    f=al*(j+e*q)
  end subroutine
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
end program r274_concavity
