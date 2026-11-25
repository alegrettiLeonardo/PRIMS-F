program h_of_j
  !! Round 19 (P1.6): recovery of the velocities from the momentum of a cell with the Chexal
  !! closure, at the state of the PRIMS-F refusal 1071 (inclined countercurrent):
  !!     H(j) = rho_l j - (rho_l - rho_g) j_g(j) - U3 = 0,   j_g = alpha (C0 j + Vgj),
  !! where C0 and Vgj depend on (j_l, j_g) themselves. For every total superficial velocity j the
  !! closure equation is solved for j_g (ALL roots: scan + bisection) with
  !!   kind 0  the routine of Nemoto (2008), Appendix C (JF = JT - JG), which evaluates the inclined
  !!           countercurrent pair by the two-pass angle weighting without any restriction;
  !!   kind 1  PRIMS-F module_chexal_1992 (branch AUTO), which refuses the inclined countercurrent
  !!           (Chexal et al. 1992 restrict countercurrent flow to the vertical pipe).
  !! m = rho_l j - (rho_l - rho_g) j_g is the momentum per unit volume that the pair carries; a
  !! non-monotone m(j) means several velocity pairs for the same cell momentum (root multiplicity).
  !! Arguments: theta_rad alpha p_Pa [jmin jmax nj].  Output: CSV on stdout.
  use mod_kinds, only: wp
  use module_chexal_1992, only: chexal_coefficients_si, CHEXAL_OK, CHEXAL_BRANCH_AUTO
  implicit none
  real(wp),parameter :: pi=acos(-1.0_wp)
  real(wp) :: ql0,diam,grav,area,fj,rf,mg,mf,sig,rgas,tg,pabs,pnd,rg,theta,alpha,jmin,jmax,jj
  integer :: istat,jfmode,k,nj,kind,nr,i,refusal,njump
  common /nemst/ istat,jfmode
  character(len=64) :: arg
  real(wp) :: roots(6)
  ql0=6.49471e-05_wp;diam=5.25018e-02_wp;grav=9.8_wp
  rf=1.e3_wp;mg=1.8e-5_wp;mf=1.e-3_wp;rgas=287._wp;tg=293._wp;sig=0.0728_wp;jfmode=0
  theta=1.2758_wp;alpha=0.4296_wp;pabs=2.2e5_wp;jmin=-1.0_wp;jmax=1.5_wp;nj=500
  if(command_argument_count()>=3)then
    call get_command_argument(1,arg);read(arg,*)theta
    call get_command_argument(2,arg);read(arg,*)alpha
    call get_command_argument(3,arg);read(arg,*)pabs
  endif
  if(command_argument_count()>=6)then
    call get_command_argument(4,arg);read(arg,*)jmin
    call get_command_argument(5,arg);read(arg,*)jmax
    call get_command_argument(6,arg);read(arg,*)nj
  endif
  area=0.25_wp*pi*diam**2;fj=ql0/area;rg=pabs/(rgas*tg);pnd=rg/rf
  write(*,'(a)')'kind,theta_rad,alpha,p_Pa,j_m_s,nroots,njumps,first_refusal,root,jg_m_s,jl_m_s,m_kg_m2_s'
  do kind=0,1
    do k=0,nj
      jj=jmin+(jmax-jmin)*k/nj
      call allroots(kind,jj,nr,roots,njump,refusal)
      if(nr==0)then
        write(*,'(i0,",",f8.5,",",f7.4,",",es12.5,",",f9.5,3(",",i0),",0,,,")')kind,theta,alpha,pabs,jj,nr,njump,refusal
      else
        do i=1,nr
          write(*,'(i0,",",f8.5,",",f7.4,",",es12.5,",",f9.5,4(",",i0),3(",",es16.8))')kind,theta,alpha,pabs,jj,nr,njump,refusal,i, &
            roots(i),jj-roots(i),rf*jj-(rf-rg)*roots(i)
        enddo
      endif
    enddo
  enddo
contains
  subroutine resid(kind_,jt,jg,r,st)
    integer,intent(in)::kind_
    real(wp),intent(in)::jt,jg
    real(wp),intent(out)::r
    integer,intent(out)::st
    real(wp)::cd,ud
    if(kind_==0)then
      call cdud_chex(theta,jt/fj,pnd,alpha,jg/alpha/fj,fj,mg,mf,rf,sig,grav,diam,cd,ud)
      st=0;r=alpha*(cd*jt+ud*fj)-jg
      if(r/=r)st=99
    else
      call chexal_coefficients_si(alpha,rf,rg,jt-jg,jg,theta,diam,grav,mf,mg,sig,cd,ud,st,branch=CHEXAL_BRANCH_AUTO)
      r=0.0_wp;if(st==CHEXAL_OK)r=alpha*(cd*jt+ud)-jg
    endif
  end subroutine
  subroutine allroots(kind_,jt,nroot,rts,njump_,first_refusal)
    integer,intent(in)::kind_
    real(wp),intent(in)::jt
    integer,intent(out)::nroot,njump_,first_refusal
    real(wp),intent(out)::rts(6)
    integer,parameter::n=2400
    real(wp)::lim,x0,x1,r0,r1,a,b,ra,rb,m,rm
    integer::ii,s0,s1,sm,ib
    logical::ok
    nroot=0;njump_=0;first_refusal=0;rts=0.0_wp
    lim=1.6_wp*abs(jt)+3.0_wp
    x0=-lim;call resid(kind_,jt,x0,r0,s0)
    if(s0/=0)first_refusal=s0
    do ii=1,n
      x1=-lim+2.0_wp*lim*ii/n
      call resid(kind_,jt,x1,r1,s1)
      if(s1/=0.and.first_refusal==0)first_refusal=s1
      if(s0==0.and.s1==0)then
        if(r0==0.0_wp.or.(r0<0.0_wp.neqv.r1<0.0_wp))then
          a=x0;b=x1;ra=r0;rb=r1;ok=.true.
          do ib=1,200
            m=0.5_wp*(a+b);call resid(kind_,jt,m,rm,sm)
            if(sm/=0)then
              ok=.false.;exit
            endif
            if(rm<0.0_wp.eqv.ra<0.0_wp)then
              a=m;ra=rm
            else
              b=m;rb=rm
            endif
            if(b-a<=4*epsilon(1.0_wp)*max(1.0_wp,abs(a)))exit
          enddo
          if(ok.and.max(abs(ra),abs(rb))<=1e-7_wp)then
            if(nroot<6)then
              nroot=nroot+1;rts(nroot)=0.5_wp*(a+b)
            endif
          else
            njump_=njump_+1
          endif
        endif
      endif
      x0=x1;r0=r1;s0=s1
    enddo
  end subroutine
end program h_of_j
