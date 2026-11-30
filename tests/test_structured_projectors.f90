program test_structured_projectors
  !! Round 23 (P0.4): eigen_gas_row='STRUCTURED' — left/right biorthogonality, spectral projectors and the
  !! limit lambda -> A22, complementing test_structured_gas_row (round 22).
  !!
  !! Matrices with the exact structure of the drift-flux Jacobian gas row, A(2,:) = u_g e2 + U2 g
  !! (U2 = gas content, g = gradient of the gas velocity), and an acoustic pair from rows 1 and 3:
  !!     A = [ 0        a12            1    ]
  !!         [ U2 g1    u_g + U2 g2    U2 g3 ]
  !!         [ c2-u2    a32            2u   ]
  !! For U2 -> 0 the eigenvalues are u_g (void wave) and u +- c (acoustic). Checked for U2 = 1e-36 ... 1e-2,
  !! STRUCTURED and LAPACK (reported), through roe_eigenstructure and roe_absA_from_A of the solver:
  !!  1. L R = I and sum_k r_k l_k = I to 64 eps (absolute, unit-scale entries);
  !!  2. the gas column of L R and of sum r_k l_k relative to the gas scale: |(L R - I)(2,j)|, |(P - I)(2,j)| for
  !!     j /= 2 divided by U2 <= 64 eps * scale (the gas row of the identity is resolved relative to the gas mass);
  !!  3. the off-diagonal gas row of |A| is O(U2): |absA(2,1)|+|absA(2,3)| <= C U2 with C independent of U2
  !!     (ratio at U2 = 1e-36 and 1e-8 agree to 1e-6);
  !!  4. lambda_acoustic -> A22: u_g = u - c + delta, delta = 1e-1 ... 1e-9. Either the eigenstructure is accepted
  !!     and satisfies A R = R Lambda (relative 1e-10) with finite r2, or it is refused (ok = .false.) by the
  !!     conditioning test; never an accepted non-finite or inconsistent vector. Reported per delta.
  use mod_kinds, only: wp
  use module_lapack_small, only: structured_gas_row
  use module_roe_solver, only: roe_eigenstructure, roe_absA_from_A
  implicit none
  real(wp), parameter :: lev(9)=[1e-36_wp,1e-30_wp,1e-24_wp,1e-18_wp,1e-12_wp,1e-8_wp,1e-5_wp,1e-3_wp,1e-2_wp]
  real(wp), parameter :: dl(9)=[1e-1_wp,1e-2_wp,1e-3_wp,1e-4_wp,1e-5_wp,1e-6_wp,1e-7_wp,1e-8_wp,1e-9_wp]
  real(wp) :: a(3,3),wr(3),wi(3),r(3,3),l(3,3),lr(3,3),p(3,3),ab(3,3),amax,e1,e2,e3,ratio(2),res(3,3),rel,eps
  real(wp) :: c,u,ug,g(3),a12,a32
  integer :: i,j,k,m,st,info,fails,nacc,nref
  logical :: ok
  eps=epsilon(1.0_wp); fails=0
  c=1.2_wp; u=0.3_wp; ug=0.45_wp; g=[0.7_wp,-0.4_wp,1.3_wp]; a12=0.2_wp; a32=-0.6_wp
  do m=0,1
    structured_gas_row = (m==1)
    write(*,'(a,a)') 'mode ', merge('STRUCTURED','LAPACK    ',m==1)
    do i=1,size(lev)
      call build(lev(i),ug,a)
      call roe_eigenstructure(a,wr,wi,r,l,ok,st)
      if(.not.ok)then
        write(*,'(a,es9.1,a,i3)') '  U2=',lev(i),' refused, status',st
        if(m==1)fails=fails+1
        cycle
      endif
      lr=matmul(l,r); p=0.0_wp
      do k=1,3
        do j=1,3
          p(:,j)=p(:,j)+r(:,k)*l(k,j)
        enddo
      enddo
      e1=max(maxval(abs(lr-eye())),maxval(abs(p-eye())))
      e2=max(abs(p(2,1)),abs(p(2,3)),abs(lr(2,1)),abs(lr(2,3)))/lev(i)
      call roe_absA_from_A(a,ab,amax,info)
      e3=(abs(ab(2,1))+abs(ab(2,3)))/lev(i)
      if(i==1)ratio(1)=e3
      if(lev(i)==1e-8_wp)ratio(2)=e3
      write(*,'(a,es9.1,a,es10.2,a,es10.2,a,es12.4)') '  U2=',lev(i),'  |LR-I|,|P-I| ',e1,'  gas col/U2 ',e2,'  |A|gas/U2 ',e3
      if(m==1)then
        if(e1>64*eps)fails=fails+1
        if(e2>64*eps*maxval(abs(a)))fails=fails+1
      endif
    enddo
    if(m==1)then
      write(*,'(a,2es14.6)') '  |A| gas-row ratio at U2=1e-36 and 1e-8: ',ratio
      if(abs(ratio(1)-ratio(2))>1e-6_wp*abs(ratio(2)))fails=fails+1
    else
      write(*,'(a,2es14.6,a)') '  |A| gas-row ratio at U2=1e-36 and 1e-8: ',ratio,' (LAPACK: reported)'
    endif
  enddo
  structured_gas_row=.true.; nacc=0; nref=0
  write(*,'(a)') 'limit lambda_acoustic -> A22 (STRUCTURED, U2 = 1e-12 and 1e-3)'
  do k=1,2
    do i=1,size(dl)
      call build(merge(1e-12_wp,1e-3_wp,k==1),u-c+dl(i),a)
      call roe_eigenstructure(a,wr,wi,r,l,ok,st)
      if(ok)then
        res=matmul(a,r)
        do j=1,3
          res(:,j)=res(:,j)-wr(j)*r(:,j)
        enddo
        rel=maxval(abs(res))/(maxval(abs(a))*maxval(abs(r)))
        write(*,'(a,es9.1,a,es9.1,a,es10.2,a,es10.2)') '  U2=',merge(1e-12_wp,1e-3_wp,k==1),' delta=',dl(i), &
             ' accepted  residual ',rel,'  max|r2| ',maxval(abs(r(2,:)))
        nacc=nacc+1
        if(.not.(rel<=1e-10_wp).or..not.all(abs(r)<huge(1.0_wp)))fails=fails+1
      else
        write(*,'(a,es9.1,a,es9.1,a,i3)') '  U2=',merge(1e-12_wp,1e-3_wp,k==1),' delta=',dl(i),' refused, status ',st
        nref=nref+1
      endif
    enddo
  enddo
  write(*,'(a,i3,a,i3,a)') '  ',nacc,' accepted, ',nref,' refused'
  if(fails==0)then
    write(*,'(a)') 'PASS test_structured_projectors'
  else
    write(*,'(a,i4)') 'FAIL test_structured_projectors: ',fails
    error stop 1
  endif
contains
  subroutine build(u2,ugv,am)
    real(wp),intent(in)::u2,ugv
    real(wp),intent(out)::am(3,3)
    am(1,:)=[0.0_wp,a12,1.0_wp]
    am(2,:)=[u2*g(1),ugv+u2*g(2),u2*g(3)]
    am(3,:)=[c*c-u*u,a32,2.0_wp*u]
  end subroutine build
  pure function eye() result(e)
    real(wp)::e(3,3)
    integer::q
    e=0.0_wp
    do q=1,3
      e(q,q)=1.0_wp
    enddo
  end function eye
end program test_structured_projectors
