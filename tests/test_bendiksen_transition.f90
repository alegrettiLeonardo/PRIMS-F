program test_bendiksen_transition
  !! Round 26 (P1.3/P1.5): Bendiksen drift closure across Fr_j = 3.5 (module_closure_law, closure id BENDIKSEN).
  !!  1. default 'STEP' (bendiksen_linear_transition = .false.): coefficients equal the printed Balino, Burr & Nemoto
  !!     (2010) eqs. 32-36 on both sides of Fr = 3.5 (bitwise);
  !!  2. 'LINEAR' (original code, Nemoto 2008 App. B): identical to STEP outside (3.495, 3.505), linear inside, exact
  !!     midpoint, continuous at the band ends;
  !!  3. conservative recovery H(j) = rho_l j - alpha (rho_l - rho_g)(C0 j + Vgj): with STEP it jumps UP at Fr = 3.5 by
  !!     alpha (rho_l - rho_g) sqrt(gD) [0.54 cos th - 0.525 (1 - sin th)] (closed form) = band of U3 with no root;
  !!     with LINEAR it is strictly increasing through the band for alpha < alpha_c (unique recovery);
  !!  4. derivatives of the nondimensional residual inside the band equal central differences of the residual;
  !!     outside the band they equal the STEP derivatives; the kinks Fr = 3.495, 3.505 refuse (CLOSURE_DERIVATIVE).
  use mod_kinds,only:wp
  use module_closure_law
  implicit none
  real(wp),parameter::PI=acos(-1.0_wp),G=9.81_wp,D=0.05254_wp,RL=997.0_wp,RG=2.5_wp,MUL=0.89e-3_wp,MUG=1.85e-5_wp
  real(wp)::area,vref,th,cd,ud,cs,us,cl,ch,ulo,uhi,fr,j,a,h0,h1,jump,ref,w_u,w_rho,ul,ug,f0,fp,fm,hstep
  real(wp)::da,drg,drl,dug,dul,sa,srg,srl,sug,sul,x(3),dfd(3)
  real(wp)::thetas(4)=[10.0_wp,45.0_wp,70.0_wp,89.0_wp],alphas(4)=[0.1_wp,0.3_wp,0.5_wp,0.7_wp]
  real(wp)::fr1(4)=[3.4_wp,3.4999_wp,3.5001_wp,3.6_wp],fr2(5)=[3.0_wp,3.495_wp,3.505_wp,3.51_wp,4.0_wp]
  real(wp)::fr3(3)=[3.497_wp,3.5_wp,3.503_wp]
  integer::n,st,i,k,m,q
  n=0;area=PI*D*D/4;vref=sqrt(G*D)
  ! ---------------- 1. STEP = printed equations ----------------
  bendiksen_linear_transition=.false.
  do i=1,4
    th=thetas(i)*PI/180
    cl=1.05_wp+0.15_wp*sin(th);ulo=vref*(0.35_wp*sin(th)+0.54_wp*cos(th));ch=1.2_wp;uhi=0.35_wp*vref*sin(th)
    do k=1,4
      fr=fr1(k)
      call coef(0.3_wp,fr*vref,th,cd,ud,st)
      call check(st==0,'STEP coefficients evaluated')
      if(fr<3.5_wp)then
        call check(cd==cl.and.ud==ulo,'STEP low branch = printed eqs')
      else
        call check(cd==ch.and.ud==uhi,'STEP high branch = printed eqs')
      endif
    enddo
  enddo
  ! ---------------- 2. LINEAR ----------------
  do i=1,4
    th=thetas(i)*PI/180
    cl=1.05_wp+0.15_wp*sin(th);ulo=vref*(0.35_wp*sin(th)+0.54_wp*cos(th));ch=1.2_wp;uhi=0.35_wp*vref*sin(th)
    do k=1,5
      fr=fr2(k)
      bendiksen_linear_transition=.false.;call coef(0.3_wp,fr*vref,th,cs,us,st)
      bendiksen_linear_transition=.true.;call coef(0.3_wp,fr*vref,th,cd,ud,st)
      call check(st==0.and.cd==cs.and.ud==us,'LINEAR = STEP outside the band (and at its ends)')
    enddo
    call coef(0.3_wp,3.5_wp*vref,th,cd,ud,st)
    call close(cd,0.5_wp*(cl+ch),4*epsilon(1.0_wp),'LINEAR midpoint C0')
    call close(ud,0.5_wp*(ulo+uhi),64*epsilon(1.0_wp),'LINEAR midpoint Vgj')
    call coef(0.3_wp,(3.495_wp+1e-9_wp)*vref,th,cd,ud,st)
    call close(cd,cl,1e-6_wp,'LINEAR continuous at Fr = 3.495')
    call coef(0.3_wp,(3.505_wp-1e-9_wp)*vref,th,cd,ud,st)
    call close(cd,ch,1e-6_wp,'LINEAR continuous at Fr = 3.505')
  enddo
  ! ---------------- 3. recovery H(j) ----------------
  do i=1,4
    th=thetas(i)*PI/180
    do k=1,4
      a=alphas(k)
      ! STEP: jump at j* = 3.5 vref, closed form
      bendiksen_linear_transition=.false.
      j=3.5_wp*vref*(1-1e-12_wp);call coef(a,j,th,cd,ud,st);h0=RL*j-a*(RL-RG)*(cd*j+ud)
      j=3.5_wp*vref*(1+1e-12_wp);call coef(a,j,th,cd,ud,st);h1=RL*j-a*(RL-RG)*(cd*j+ud)
      jump=h1-h0;ref=a*(RL-RG)*vref*(0.54_wp*cos(th)-0.525_wp*(1-sin(th)))
      call close(jump,ref,1e-6_wp,'STEP: jump of H at Fr = 3.5 (closed form)')
      call check(jump>=0.0_wp,'STEP: H jumps up (no-root band of U3)')
      ! LINEAR: strictly increasing through the band (alpha < alpha_c)
      bendiksen_linear_transition=.true.
      call coef(a,3.40_wp*vref,th,cd,ud,st);h0=RL*3.40_wp*vref-a*(RL-RG)*(cd*3.40_wp*vref+ud)
      do m=1,2000
        j=(3.40_wp+0.2_wp*m/2000)*vref
        call coef(a,j,th,cd,ud,st);h1=RL*j-a*(RL-RG)*(cd*j+ud)
        if(.not.(h1>h0))exit
        h0=h1
      enddo
      call check(m>2000,'LINEAR: H strictly increasing across the band (unique recovery)')
    enddo
  enddo
  ! ---------------- 4. derivatives ----------------
  w_u=0.53_wp;w_rho=997.05_wp
  do i=1,3
    th=thetas(i)*PI/180
    do k=1,4
      a=alphas(k)
      do q=1,3
        fr=fr3(q)
        ! nondimensional state with j_SI = fr vref; u_g = u_l + 0.3 (slip) keeps j
        ul=(fr*vref/w_u)-a*0.3_wp;ug=ul+0.3_wp
        bendiksen_linear_transition=.true.
        call Dlei_fechamento_or_ndim_simp(a,1.0_wp,RG/w_rho,ul,ug,th,D,area,4.6e-5_wp,G,MUL,MUG,0.07_wp,w_u,w_rho, &
          1e-12_wp,da,drg,drl,dug,dul,BENDIKSEN,st)
        call check(st==0,'LINEAR derivative evaluated inside the band')
        x=[a,ul,ug];hstep=1e-7_wp
        do m=1,3
          call res(x+hstep*e3(m),fp);call res(x-hstep*e3(m),fm);dfd(m)=(fp-fm)/(2*hstep)
        enddo
        call close(da,dfd(1),2e-6_wp,'LINEAR d/dalpha = central difference')
        call close(dul,dfd(2),2e-6_wp,'LINEAR d/du_l = central difference')
        call close(dug,dfd(3),2e-6_wp,'LINEAR d/du_g = central difference')
        call check(drg==0.0_wp.and.drl==0.0_wp,'no density dependence')
      enddo
      ! outside the band LINEAR derivative == STEP derivative (bitwise)
      fr=3.2_wp;ul=(fr*vref/w_u)-a*0.3_wp;ug=ul+0.3_wp
      bendiksen_linear_transition=.false.
      call Dlei_fechamento_or_ndim_simp(a,1.0_wp,RG/w_rho,ul,ug,th,D,area,4.6e-5_wp,G,MUL,MUG,0.07_wp,w_u,w_rho, &
        1e-12_wp,sa,srg,srl,sug,sul,BENDIKSEN,st)
      bendiksen_linear_transition=.true.
      call Dlei_fechamento_or_ndim_simp(a,1.0_wp,RG/w_rho,ul,ug,th,D,area,4.6e-5_wp,G,MUL,MUG,0.07_wp,w_u,w_rho, &
        1e-12_wp,da,drg,drl,dug,dul,BENDIKSEN,st)
      call check(da==sa.and.dul==sul.and.dug==sug,'LINEAR derivative = STEP derivative outside the band')
      ! kink refusal
      ul=(3.495_wp*vref/w_u)-a*0.3_wp;ug=ul+0.3_wp
      call Dlei_fechamento_or_ndim_simp(a,1.0_wp,RG/w_rho,ul,ug,th,D,area,4.6e-5_wp,G,MUL,MUG,0.07_wp,w_u,w_rho, &
        1e-12_wp,da,drg,drl,dug,dul,BENDIKSEN,st)
      call check(st==CLOSURE_DERIVATIVE,'kink at Fr = 3.495 refuses the derivative')
    enddo
  enddo
  bendiksen_linear_transition=.false.
  write(*,'(a,i0,a)')'PASS ',n,' checks'
contains
  function e3(m) result(v)
    integer,intent(in)::m
    real(wp)::v(3)
    v=0.0_wp;v(m)=1.0_wp
  end function
  subroutine coef(al,jsi,thv,c0,vg,s)
    !! SI coefficients at mixture flux jsi (u_l = u_g = jsi; C0, Vgj depend on j only)
    real(wp),intent(in)::al,jsi,thv
    real(wp),intent(out)::c0,vg
    integer,intent(out)::s
    call CdUd_drift(al,RL,RG,jsi,jsi,thv,D,area,4.6e-5_wp,G,MUL,MUG,0.07_wp,1.0_wp,1.0_wp,1e-12_wp,c0,vg,BENDIKSEN,s)
  end subroutine
  subroutine res(y,f)
    real(wp),intent(in)::y(3)
    real(wp),intent(out)::f
    integer::s
    call lei_fechamento_or_ndim_simp(y(1),1.0_wp,RG/w_rho,y(2),y(3),th,D,area,4.6e-5_wp,G,MUL,MUG,0.07_wp,w_u,w_rho, &
      1e-12_wp,f,BENDIKSEN,s)
    if(s/=0)error stop 'residual failed in the FD reference'
  end subroutine
  subroutine check(ok,what)
    logical,intent(in)::ok
    character(*),intent(in)::what
    n=n+1
    if(.not.ok)then
      write(*,'(2a)')'FAIL ',what;error stop 1
    endif
  end subroutine
  subroutine close(x,y,tol,what)
    real(wp),intent(in)::x,y,tol
    character(*),intent(in)::what
    n=n+1
    if(.not.(abs(x-y)<=tol*max(abs(x),abs(y),tiny(1.0_wp))))then
      write(*,'(2a,3es24.16)')'FAIL ',what,x,y,abs(x-y)/max(abs(x),abs(y));error stop 1
    endif
  end subroutine
end program
