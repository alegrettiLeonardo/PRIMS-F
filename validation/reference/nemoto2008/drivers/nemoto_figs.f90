program nemoto_figs
  !! Driver of the independent reference of Nemoto (2008): superficial velocities of gas and liquid
  !! against the total superficial velocity for a horizontal and a vertical pipe and void fractions
  !! 0.25 / 0.50 / 0.75 (Figures 6-11 of the thesis), with the Bendiksen (Appendix B) and Chexal
  !! (Appendix C) routines of ../compilable/nemoto_closures.f. No PRIMS-F routine is used.
  !!
  !! Follows the flowchart of Figure 4 and the listing of Appendix A: nondimensional velocities with
  !! QL0/AREA, FRL0 = QL0/AREA/sqrt(g D), j_g = alpha (C_d j + U_d). For Chexal the gas velocity is an
  !! input of the routine (predictor-corrector): it is iterated with under-relaxation 0.5 until the
  !! change is below EPSCONV (values of Table 2 and Appendix A).
  !!
  !! NOT given in the thesis for this test program (declared assumptions, see README): pressure
  !! (argument: absolute pressure in Pa, default 2.0e5) and surface tension (0.0728 N/m).
  !! "Vertical" is TETA = 1.570796 as in the listing of Appendix A (comment "Graus=90").
  implicit none
  double precision, parameter :: pi=3.141592653589793d0
  double precision :: ql0,diam,grav,epsconv,area,fj,frl0,rf,mg,mf,sig,rgas,tg,pabs,pnd
  double precision :: teta,alfa,aj,ajad,cd,ud,ugpc,ugn,jgb,jgc,cdb,udb,tetas(2),alfas(3)
  integer :: it,ia,k,iter,istat,jfmode,fig,nit
  character(len=64) :: arg
  common /nemst/ istat,jfmode
  ql0=6.49471d-05;diam=5.25018d-02;grav=9.8d0;epsconv=6.d-06
  rf=1.d3;mg=1.8d-5;mf=1.d-3;rgas=287.d0;tg=293.d0;sig=0.0728d0
  pabs=2.0d5;jfmode=0
  if(command_argument_count()>=1)then
    call get_command_argument(1,arg);read(arg,*)pabs
  endif
  if(command_argument_count()>=2)then
    call get_command_argument(2,arg);read(arg,*)jfmode
  endif
  if(command_argument_count()>=3)then
    call get_command_argument(3,arg);read(arg,*)sig
  endif
  area=0.25d0*pi*diam**2
  fj=ql0/area
  frl0=ql0/area/dsqrt(grav*diam)
  pnd=pabs/(rgas*tg)/rf          ! P of Appendix C: RG = P*RF
  tetas=[0.d0,1.570796d0];alfas=[0.25d0,0.50d0,0.75d0]
  write(*,'(a)')'figure,theta_rad,alpha,j_m_s,jg_bendiksen_m_s,jl_bendiksen_m_s,cd_bendiksen,ud_bendiksen_m_s,'// &
    'jg_chexal_m_s,jl_chexal_m_s,cd_chexal,ud_chexal_m_s,ug_chexal_m_s,chexal_iterations,chexal_status'
  do it=1,2
    teta=tetas(it)
    do ia=1,3
      alfa=alfas(ia);fig=5+ia+3*(it-1)
      do k=-60,60
        if(k==0)cycle
        aj=0.5d0*k;ajad=aj/fj
        call cdud_bend(teta,ajad,frl0,cdb,udb)
        jgb=alfa*(cdb*ajad+udb)*fj
        ! Chexal: fixed point on the gas velocity (input of the routine)
        ugpc=cdb*ajad+udb;nit=0
        do iter=1,500
          call cdud_chex(teta,ajad,pnd,alfa,ugpc,fj,mg,mf,rf,sig,grav,diam,cd,ud)
          ugn=cd*ajad+ud;nit=iter
          if(dabs(ugn-ugpc)<=epsconv*max(1.d0,dabs(ugn)))exit
          ugpc=ugpc+0.5d0*(ugn-ugpc)
        enddo
        if(nit>=500)istat=istat+10
        jgc=alfa*(cd*ajad+ud)*fj
        write(*,'(i0,",",f9.6,",",f5.2,",",f7.2,9(",",es16.8),2(",",i0))')fig,teta,alfa,aj,jgb,aj-jgb,cdb,udb*fj, &
          jgc,aj-jgc,cd,ud*fj,(cd*ajad+ud)*fj,nit,istat
      enddo
    enddo
  enddo
end program nemoto_figs
