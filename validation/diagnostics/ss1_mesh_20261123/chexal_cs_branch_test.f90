program chexal_cs_branch_test
  !! Round 11 P0.2: complex-step derivatives of the cocurrent Chexal residual, per input line
  !!   a rho_l rho_g u_l u_g theta D G mu_l mu_g sigma d1 d2 d3 d4 d5   (SI, theta from horizontal)
  !! Output line: status_cs signature f_cs f_real status_real dcs(1:5) dcs_dir dfd(1:5) dfd_dir status_fd
  !!  dcs: Im f(x + i h e_k)/h (h = 1e-30 |x_k|), dcs_dir: Im f(x + i h d)/h (h = 1e-30)
  !!  dfd: Richardson of central differences of the REAL routine chexal_residual_si
  !!       (steps 1e-5|x_k| and 5e-6|x_k|), only where both samples keep the branch signature.
  use mod_kinds, only: wp
  use module_chexal_1992, only: chexal_residual_cocurrent_cs, chexal_residual_si, CHEXAL_OK
  use module_closure_law, only: chexal_derivatives_si, chexal_derivative_complex_step, chexal_branch_id, CHEXAL_1992
  implicit none
  real(wp)::x(5),d(5),th,dd,g,mul,mug,sig,f_real,dcs(5),dcsd,dfd(5),dfdd,h,fp,fm,fp2,fm2,dsol(5),dsolfd(5)
  complex(wp)::xc(5),fc
  integer::ios,st,sg,str,stf,k,s0,s1,s2,s3,s4,ssol,ssolfd
  do
    read(*,*,iostat=ios)x,th,dd,g,mul,mug,sig,d
    if(ios/=0)exit
    xc=cmplx(x,0.0_wp,wp)
    call chexal_residual_cocurrent_cs(xc,th,dd,g,mul,mug,sig,fc,st,sg)
    call realres(x,f_real,str,s0)
    dcs=0;dcsd=0
    if(st==CHEXAL_OK)then
      do k=1,5
        h=1e-30_wp*max(abs(x(k)),1e-300_wp)
        xc=cmplx(x,0.0_wp,wp);xc(k)=cmplx(x(k),h,wp)
        call chexal_residual_cocurrent_cs(xc,th,dd,g,mul,mug,sig,fc,st,sg)
        dcs(k)=aimag(fc)/h
      enddo
      xc=cmplx(x,1e-30_wp*d,wp)
      call chexal_residual_cocurrent_cs(xc,th,dd,g,mul,mug,sig,fc,st,sg)
      dcsd=aimag(fc)/1e-30_wp
      xc=cmplx(x,0.0_wp,wp)
      call chexal_residual_cocurrent_cs(xc,th,dd,g,mul,mug,sig,fc,st,sg)
    endif
    stf=0;dfd=0;dfdd=0
    do k=1,6
      call fd(k,h)
      if(k<=5)dfd(k)=h
      if(k==6)dfdd=h
    enddo
    ! the SOLVER path (chexal_derivatives_si) with complex step on and off
    chexal_derivative_complex_step=.true.
    call chexal_derivatives_si(x,th,dd,g,mul,mug,sig,chexal_branch_id(CHEXAL_1992),dsol,ssol)
    chexal_derivative_complex_step=.false.
    call chexal_derivatives_si(x,th,dd,g,mul,mug,sig,chexal_branch_id(CHEXAL_1992),dsolfd,ssolfd)
    write(*,'(2(i0,1x),2(es24.16,1x),i0,1x,12(es24.16,1x),i0,1x,i0,1x,5(es24.16,1x),i0,1x,5(es24.16,1x))') &
      st,sg,real(fc),f_real,str,dcs,dcsd,dfd,dfdd,stf,ssol,dsol,ssolfd,dsolfd
  enddo
contains
  subroutine realres(y,f,s,signature)
    real(wp),intent(in)::y(5)
    real(wp),intent(out)::f
    integer,intent(out)::s,signature
    call chexal_residual_si(y(1),y(2),y(3),(1-y(1))*y(4),y(1)*y(5),th,dd,g,mul,mug,sig,f,s,signature=signature)
  end subroutine
  subroutine fd(k,der)
    integer,intent(in)::k
    real(wp),intent(out)::der
    real(wp)::e(5),y(5),hh,dh(2)
    integer::j,s(4),sgn(4)
    e=0
    if(k<=5)then
      e(k)=max(abs(x(k)),1e-300_wp)
    else
      e=d*max(maxval(abs(x)),1e-300_wp)
    endif
    do j=1,2
      hh=1e-5_wp/real(j,wp)
      y=x+hh*e;call realres(y,fp,s(1),sgn(1))
      y=x-hh*e;call realres(y,fm,s(2),sgn(2))
      if(any(s(1:2)/=CHEXAL_OK).or.any(sgn(1:2)/=s0))then
        stf=ior(stf,ishft(1,k-1));der=0;return
      endif
      dh(j)=(fp-fm)/(2*hh)
    enddo
    der=(4*dh(2)-dh(1))/3
    if(k<=5)der=der/max(abs(x(k)),1e-300_wp)
    if(k==6)der=der/max(maxval(abs(x)),1e-300_wp)
  end subroutine
end program
