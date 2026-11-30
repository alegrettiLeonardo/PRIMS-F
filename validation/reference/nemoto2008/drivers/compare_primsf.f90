program compare_primsf
  !! Nemoto (2008) x PRIMS-F at the same points (alpha, j, theta, p): Bendiksen and Chexal.
  !! Nemoto side: ../compilable/nemoto_closures.f (Appendices B and C), JFMODE=0 (JF=JT-JG).
  !! PRIMS-F side: module_closure_law (BENDIKSEN) and module_chexal_1992 exactly as compiled from scr/.
  !! Nothing is shared between the two sides except the input numbers.
  !!
  !! Output (directory given as 1st argument; 2nd argument: absolute pressure in Pa, default 2e5):
  !!   compare_figs.csv   grid of Figures 6-11 (theta 0 and vertical, alpha .25/.5/.75, j -30..30)
  !!   compare_low.csv    low velocities (|j|<=3 m/s, step 0.1), inclinations 0..90 deg, alpha .05...95
  !!   bendiksen_blend.csv  Froude 3.48..3.52: blended (Nemoto) x switched (PRIMS-F) coefficients
  !! Root multiplicity: for a given (alpha, j) the closure is u_g = C0(j_l,j_g) j + Vgj(j_l,j_g); the
  !! residual is scanned in j_g and every sign change is refined by bisection (a sign change that
  !! does not converge to a zero residual is a jump of the correlation, counted separately).
  use mod_kinds, only: wp
  use module_closure_law, only: CdUd_drift, BENDIKSEN
  use module_chexal_1992, only: chexal_coefficients_si, CHEXAL_OK, CHEXAL_BRANCH_AUTO, &
    CHEXAL_BRANCH_HIGH, CHEXAL_BRANCH_LOW
  implicit none
  real(wp),parameter :: pi=acos(-1.0_wp)
  real(wp) :: ql0,diam,grav,epsconv,area,fj,frl0,rf,mg,mf,sig,rgas,tg,pabs,pnd,rg
  integer :: istat,jfmode,u,it,ia,k,narg
  common /nemst/ istat,jfmode
  character(len=512) :: outdir,arg
  real(wp) :: th,al,j,fr,cdn,udn,cdp,udp
  integer :: stp
  real(wp),parameter :: alow(5)=[0.05_wp,0.25_wp,0.50_wp,0.75_wp,0.95_wp]
  real(wp),parameter :: afig(3)=[0.25_wp,0.50_wp,0.75_wp]
  real(wp),parameter :: tlow(9)=[0.0_wp,0.2_wp,0.4_wp,0.6_wp,0.8_wp,1.0_wp,1.2_wp,1.4_wp,1.570796_wp]
  ql0=6.49471e-05_wp;diam=5.25018e-02_wp;grav=9.8_wp;epsconv=6.e-06_wp
  rf=1.e3_wp;mg=1.8e-5_wp;mf=1.e-3_wp;rgas=287._wp;tg=293._wp;sig=0.0728_wp
  pabs=2.0e5_wp;jfmode=0;outdir='.'
  narg=command_argument_count()
  if(narg>=1)call get_command_argument(1,outdir)
  if(narg>=2)then
    call get_command_argument(2,arg);read(arg,*)pabs
  endif
  area=0.25_wp*pi*diam**2;fj=ql0/area;frl0=ql0/area/sqrt(grav*diam)
  rg=pabs/(rgas*tg);pnd=rg/rf

  open(newunit=u,file=trim(outdir)//'/compare_figs.csv',status='replace')
  call header(u)
  do it=1,2
    do ia=1,3
      do k=-60,60
        if(k==0)cycle
        ! the listing uses TETA=1.570796 for "90 graus"; PRIMS-F receives the exact pi/2 there
        if(it==1)then
          call row(u,5+ia,0.0_wp,0.0_wp,afig(ia),0.5_wp*k)
        else
          call row(u,8+ia,1.570796_wp,0.5_wp*pi,afig(ia),0.5_wp*k)
        endif
      enddo
    enddo
  enddo
  close(u)

  open(newunit=u,file=trim(outdir)//'/compare_low.csv',status='replace')
  call header(u)
  do it=1,9
    do ia=1,5
      do k=-30,30
        if(k==0)cycle
        th=tlow(it);if(it==9)th=0.5_wp*pi
        call row(u,0,tlow(it),th,alow(ia),0.1_wp*k)
      enddo
    enddo
  enddo
  close(u)

  open(newunit=u,file=trim(outdir)//'/bendiksen_blend.csv',status='replace')
  write(u,'(a)')'theta_rad,froude_j,j_m_s,cd_nemoto,ud_nemoto_m_s,cd_primsf,ud_primsf_m_s,status_primsf,'// &
    'ug_nemoto_m_s,ug_primsf_m_s'
  do it=1,3
    th=0.25_wp*pi*(it-1)
    do k=0,80
      fr=3.48_wp+0.0005_wp*k
      j=fr*sqrt(grav*diam);al=0.5_wp
      call cdud_bend(th,j/fj,frl0,cdn,udn)
      call CdUd_drift(al,rf,rg,j,j,th,diam,area,4.6e-5_wp,grav,mf,mg,sig,1.0_wp,1.0_wp,1e-12_wp,cdp,udp,BENDIKSEN,stp)
      write(u,'(f9.6,",",f8.4,5(",",es16.8))',advance='no')th,fr,j,cdn,udn*fj,cdp,udp
      write(u,'(",",i0,2(",",es16.8))')stp,cdn*j+udn*fj,cdp*j+udp
    enddo
  enddo
  close(u)
contains
  subroutine header(un)
    integer,intent(in)::un
    write(un,'(a)')'figure,theta_nemoto_rad,theta_primsf_rad,alpha,j_m_s,'// &
      'nb_cd,nb_ud_m_s,nb_jg_m_s,pb_cd,pb_ud_m_s,pb_jg_m_s,pb_status,'// &
      'nc_cd,nc_ud_m_s,nc_jg_m_s,nc_iterations,nc_status,nc_nroots,nc_njumps,'// &
      'pc_c0_at_nemoto,pc_vgj_at_nemoto_m_s,pc_status_at_nemoto,'// &
      'pc_auto_nroots,pc_auto_jg_m_s,pc_auto_njumps,pc_auto_first_refusal,'// &
      'pc_high_nroots,pc_high_jg_m_s,pc_low_nroots,pc_low_jg_m_s'
  end subroutine
  subroutine row(un,fig,thn,thp,alpha,jj)
    integer,intent(in)::un,fig
    real(wp),intent(in)::thn,thp,alpha,jj
    real(wp)::cdb,udb,jgb,cpb,upb,jpb,cdc,udc,jgc,ugpc,ugn,c0,v,rb(3),dummy(3)
    integer::sb,nit,iter,nst,sc,nr(3),nj(3),rf1(3),nrn,njn,rfn
    call cdud_bend(thn,jj/fj,frl0,cdb,udb)
    jgb=alpha*(cdb*jj+udb*fj)
    call CdUd_drift(alpha,rf,rg,jj,jj,thp,diam,area,4.6e-5_wp,grav,mf,mg,sig,1.0_wp,1.0_wp,1e-12_wp,cpb,upb,BENDIKSEN,sb)
    jpb=alpha*(cpb*jj+upb)
    ! Nemoto / Chexal: fixed point on the gas velocity, as in nemoto_figs.f90
    ugpc=cdb*jj/fj+udb;nit=0
    do iter=1,500
      call cdud_chex(thn,jj/fj,pnd,alpha,ugpc,fj,mg,mf,rf,sig,grav,diam,cdc,udc)
      ugn=cdc*jj/fj+udc;nit=iter
      if(abs(ugn-ugpc)<=epsconv*max(1.0_wp,abs(ugn)))exit
      ugpc=ugpc+0.5_wp*(ugn-ugpc)
    enddo
    nst=istat;if(nit>=500)nst=nst+10
    jgc=alpha*(cdc*jj+udc*fj)
    call scan(0,thn,alpha,jj,0,jgc,nrn,dummy(1),njn,rfn)
    ! PRIMS-F Chexal evaluated at the flow pair of Nemoto
    call chexal_coefficients_si(alpha,rf,rg,jj-jgc,jgc,thp,diam,grav,mf,mg,sig,c0,v,sc,branch=CHEXAL_BRANCH_AUTO)
    ! PRIMS-F Chexal, self-consistent roots
    call scan(1,thp,alpha,jj,CHEXAL_BRANCH_AUTO,jgc,nr(1),rb(1),nj(1),rf1(1))
    nr(2:3)=-1;rb(2:3)=0.0_wp
    if(thp==0.5_wp*pi)then
    call scan(1,thp,alpha,jj,CHEXAL_BRANCH_HIGH,jgc,nr(2),rb(2),nj(2),rf1(2))
    call scan(1,thp,alpha,jj,CHEXAL_BRANCH_LOW,jgc,nr(3),rb(3),nj(3),rf1(3))
    endif
    write(un,'(i0,2(",",f9.6),",",f5.2,",",f7.2,6(",",es16.8),",",i0,3(",",es16.8),4(",",i0),2(",",es16.8),2(",",i0))', &
      advance='no')fig,thn,thp,alpha,jj,cdb,udb*fj,jgb,cpb,upb,jpb,sb,cdc,udc*fj,jgc,nit,nst,nrn,njn,c0,v,sc,nr(1)
    write(un,'(",",es16.8,3(",",i0),",",es16.8,",",i0,",",es16.8)')rb(1),nj(1),rf1(1),nr(2),rb(2),nr(3),rb(3)
  end subroutine
  subroutine resid(kind,theta,alpha,jj,branch,jg,r,st)
    !! residual alpha (C0 j + Vgj) - j_g in m/s; kind 0 Nemoto, 1 PRIMS-F
    integer,intent(in)::kind,branch
    real(wp),intent(in)::theta,alpha,jj,jg
    real(wp),intent(out)::r
    integer,intent(out)::st
    real(wp)::cd,ud
    if(kind==0)then
      call cdud_chex(theta,jj/fj,pnd,alpha,jg/alpha/fj,fj,mg,mf,rf,sig,grav,diam,cd,ud)
      st=0;r=alpha*(cd*jj+ud*fj)-jg
      if(r/=r)st=99
    else
      call chexal_coefficients_si(alpha,rf,rg,jj-jg,jg,theta,diam,grav,mf,mg,sig,cd,ud,st,branch=branch)
      r=0.0_wp;if(st==CHEXAL_OK)r=alpha*(cd*jj+ud)-jg
    endif
  end subroutine
  subroutine scan(kind,theta,alpha,jj,branch,target,nroot,rbest,njump,first_refusal)
    integer,intent(in)::kind,branch
    real(wp),intent(in)::theta,alpha,jj,target
    integer,intent(out)::nroot,njump,first_refusal
    real(wp),intent(out)::rbest
    integer,parameter::n=600
    real(wp)::lim,x0,x1,r0,r1,a,b,ra,rb,m,rm
    integer::i,s0,s1,sm,ib
    logical::ok
    nroot=0;njump=0;first_refusal=0;rbest=huge(1.0_wp)
    lim=1.6_wp*abs(jj)+3.0_wp
    x0=-lim;call resid(kind,theta,alpha,jj,branch,x0,r0,s0)
    if(s0/=0)first_refusal=s0
    do i=1,n
      x1=-lim+2.0_wp*lim*i/n
      call resid(kind,theta,alpha,jj,branch,x1,r1,s1)
      if(s1/=0.and.first_refusal==0)first_refusal=s1
      if(s0==0.and.s1==0)then
        if(r0==0.0_wp.or.(r0<0.0_wp.neqv.r1<0.0_wp))then
          a=x0;b=x1;ra=r0;rb=r1;ok=.true.
          do ib=1,200
            m=0.5_wp*(a+b);call resid(kind,theta,alpha,jj,branch,m,rm,sm)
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
          if(ok.and.max(abs(ra),abs(rb))<=1e-7_wp*max(1.0_wp,abs(jj)))then
            nroot=nroot+1;m=0.5_wp*(a+b)
            if(abs(m-target)<abs(rbest-target))rbest=m
          else
            njump=njump+1
          endif
        endif
      endif
      x0=x1;r0=r1;s0=s1
    enddo
    if(nroot==0)rbest=0.0_wp
  end subroutine
end program compare_primsf
