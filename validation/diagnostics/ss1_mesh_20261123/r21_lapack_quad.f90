! Round 21 (P0.5, diagnostic build only): quadruple-precision replacements of the three LAPACK routines used by
! PRIMS-F (DGEEV for 3x3 matrices, DGESV, DGBSV), for the build compiled with -freal-8-real-16 in which every
! REAL(wp) is IEEE binary128. They are never linked into the production solver.
!  * dgesv: Gaussian elimination with partial pivoting (row interchanges recorded in ipiv as in LAPACK).
!  * dgbsv: band LU with partial pivoting on the LAPACK band storage (KL+KU superdiagonals of fill), followed by
!           forward and backward substitution; same storage and ipiv convention as LAPACK (unblocked DGBTF2).
!  * dgeev: n = 3 only, JOBVL='N', JOBVR='V'. Eigenvalues: one real root of the characteristic cubic by safeguarded
!           Newton/bisection, deflation, stable quadratic formula, then Newton polishing of every real root on
!           det(A - lambda I) evaluated directly. Right eigenvectors: largest cross product of two rows of
!           A - lambda I (complex for a complex pair, stored as LAPACK does: VR(:,j) real part, VR(:,j+1)
!           imaginary part), unit Euclidean norm, largest component real. Accuracy ~1e-30 relative for distinct
!           eigenvalues, which is the case of the strictly hyperbolic Roe matrices audited here.
subroutine dgesv(n, nrhs, a, lda, ipiv, b, ldb, info)
  use, intrinsic :: iso_fortran_env, only: qp => real128
  implicit none
  integer, intent(in) :: n, nrhs, lda, ldb
  real(qp), intent(inout) :: a(lda,*), b(ldb,*)
  integer, intent(out) :: ipiv(*), info
  integer :: j, i, p
  real(qp) :: t, rowt(n)
  real(qp) :: rb(nrhs)
  info = 0
  do j = 1, n
    p = j - 1 + maxloc(abs(a(j:n,j)), 1)
    ipiv(j) = p
    if (a(p,j) == 0.0_qp) then
      info = j; return
    end if
    if (p /= j) then
      rowt = a(j,1:n); a(j,1:n) = a(p,1:n); a(p,1:n) = rowt
      rb = b(j,1:nrhs); b(j,1:nrhs) = b(p,1:nrhs); b(p,1:nrhs) = rb
    end if
    do i = j + 1, n
      t = a(i,j) / a(j,j)
      a(i,j) = t
      a(i,j+1:n) = a(i,j+1:n) - t * a(j,j+1:n)
      b(i,1:nrhs) = b(i,1:nrhs) - t * b(j,1:nrhs)
    end do
  end do
  do j = n, 1, -1
    b(j,1:nrhs) = b(j,1:nrhs) / a(j,j)
    do i = 1, j - 1
      b(i,1:nrhs) = b(i,1:nrhs) - a(i,j) * b(j,1:nrhs)
    end do
  end do
end subroutine dgesv

subroutine dgbsv(n, kl, ku, nrhs, ab, ldab, ipiv, b, ldb, info)
  use, intrinsic :: iso_fortran_env, only: qp => real128
  implicit none
  integer, intent(in) :: n, kl, ku, nrhs, ldab, ldb
  real(qp), intent(inout) :: ab(ldab,*), b(ldb,*)
  integer, intent(out) :: ipiv(*), info
  integer :: kv, j, i, k, p, ju, km
  real(qp) :: t, rb(nrhs)
  info = 0
  if (ldab < 2*kl + ku + 1) then
    info = -6; return
  end if
  kv = ku + kl
  ! A(i,j) is stored at ab(kv+1+i-j, j); rows 1..kl of the band are the fill-in of the factorization
  ! the band of A occupies ab(kl+1:2kl+ku+1, :); rows 1..kl receive the fill-in and start at zero
  do j = 1, n
    ab(1:kl, j) = 0.0_qp
  end do
  ju = 1
  do j = 1, n
    km = min(kl, n - j)
    p = 0; t = -1.0_qp
    do i = j, j + km
      if (abs(ab(kv+1+i-j, j)) > t) then
        t = abs(ab(kv+1+i-j, j)); p = i
      end if
    end do
    ipiv(j) = p
    if (ab(kv+1+p-j, j) == 0.0_qp) then
      info = j; return
    end if
    ju = max(ju, min(j + ku + p - j, n))
    if (p /= j) then
      do k = j, ju
        t = ab(kv+1+j-k, k); ab(kv+1+j-k, k) = ab(kv+1+p-k, k); ab(kv+1+p-k, k) = t
      end do
    end if
    do i = j + 1, j + km
      ab(kv+1+i-j, j) = ab(kv+1+i-j, j) / ab(kv+1, j)
      do k = j + 1, ju
        ab(kv+1+i-k, k) = ab(kv+1+i-k, k) - ab(kv+1+i-j, j) * ab(kv+1+j-k, k)
      end do
    end do
  end do
  ! forward substitution with the row interchanges
  do j = 1, n
    km = min(kl, n - j)
    p = ipiv(j)
    if (p /= j) then
      rb = b(j,1:nrhs); b(j,1:nrhs) = b(p,1:nrhs); b(p,1:nrhs) = rb
    end if
    do i = j + 1, j + km
      b(i,1:nrhs) = b(i,1:nrhs) - ab(kv+1+i-j, j) * b(j,1:nrhs)
    end do
  end do
  ! back substitution, U has kv superdiagonals
  do j = n, 1, -1
    b(j,1:nrhs) = b(j,1:nrhs) / ab(kv+1, j)
    do i = max(1, j - kv), j - 1
      b(i,1:nrhs) = b(i,1:nrhs) - ab(kv+1+i-j, j) * b(j,1:nrhs)
    end do
  end do
end subroutine dgbsv

subroutine dgeev(jobvl, jobvr, n, a, lda, wr, wi, vl, ldvl, vr, ldvr, work, lwork, info)
  use, intrinsic :: iso_fortran_env, only: qp => real128
  implicit none
  character(len=1), intent(in) :: jobvl, jobvr
  integer, intent(in) :: n, lda, ldvl, ldvr, lwork
  real(qp), intent(inout) :: a(lda,*), work(*)
  real(qp), intent(out) :: wr(*), wi(*), vl(ldvl,*), vr(ldvr,*)
  integer, intent(out) :: info
  real(qp) :: m(3,3), c2, c1, c0, r, lo, hi, f, df, sc, b1, b0, disc, q, x1, x2, lam(3)
  complex(qp) :: z, mc(3,3), v(3), cand(3,3)
  integer :: it, j, k, kb
  info = 0
  if (lwork == -1) then
    work(1) = 64.0_qp; return
  end if
  if (n /= 3 .or. jobvl /= 'N' .or. jobvr /= 'V') then
    info = -3; return
  end if
  m = a(1:3,1:3)
  c2 = -(m(1,1) + m(2,2) + m(3,3))
  c1 = m(1,1)*m(2,2) - m(1,2)*m(2,1) + m(1,1)*m(3,3) - m(1,3)*m(3,1) + m(2,2)*m(3,3) - m(2,3)*m(3,2)
  c0 = -det3(m)
  sc = 1.0_qp + max(abs(c2), abs(c1), abs(c0))
  ! one real root of p(x) = x^3 + c2 x^2 + c1 x + c0 in [-sc, sc]: bisection safeguarded Newton
  lo = -sc; hi = sc
  if (cub(lo) > 0.0_qp) then
    r = lo; lo = hi; hi = r
  end if
  r = 0.5_qp*(lo + hi)
  do it = 1, 2000
    f = cub(r); df = 3.0_qp*r*r + 2.0_qp*c2*r + c1
    if (f == 0.0_qp) exit
    if (f < 0.0_qp) then
      lo = r
    else
      hi = r
    end if
    if (df /= 0.0_qp) then
      q = r - f/df
    else
      q = 0.5_qp*(lo + hi)
    end if
    if ((q - lo)*(q - hi) >= 0.0_qp) q = 0.5_qp*(lo + hi)
    if (abs(q - r) <= 4.0_qp*epsilon(1.0_qp)*max(abs(q), tiny(1.0_qp))) then
      r = q; exit
    end if
    r = q
  end do
  ! deflation: p(x) = (x - r)(x^2 + b1 x + b0)
  b1 = c2 + r; b0 = c1 + r*b1
  disc = b1*b1 - 4.0_qp*b0
  wr(1) = r; wi(1) = 0.0_qp
  if (disc >= 0.0_qp) then
    q = -0.5_qp*(b1 + sign(sqrt(disc), b1))
    if (q /= 0.0_qp) then
      x1 = q; x2 = b0/q
    else
      x1 = 0.0_qp; x2 = 0.0_qp
    end if
    lam = [r, x1, x2]
    do j = 1, 3
      lam(j) = polish(lam(j))
    end do
    ! LAPACK returns no particular order; keep ascending order for reproducibility
    call sort3(lam)
    wr(1:3) = lam; wi(1:3) = 0.0_qp
    do j = 1, 3
      mc = cmplx(m, 0.0_qp, qp)
      do k = 1, 3
        mc(k,k) = mc(k,k) - lam(j)
      end do
      v = nullvec(mc)
      vr(1:3,j) = real(v, qp)
    end do
  else
    lam(1) = polish(r)
    wr(1) = lam(1); wi(1) = 0.0_qp
    wr(2) = -0.5_qp*b1; wi(2) = 0.5_qp*sqrt(-disc)
    wr(3) = wr(2); wi(3) = -wi(2)
    mc = cmplx(m, 0.0_qp, qp)
    do k = 1, 3
      mc(k,k) = mc(k,k) - lam(1)
    end do
    v = nullvec(mc); vr(1:3,1) = real(v, qp)
    z = cmplx(wr(2), wi(2), qp)
    mc = cmplx(m, 0.0_qp, qp)
    do k = 1, 3
      mc(k,k) = mc(k,k) - z
    end do
    v = nullvec(mc)
    vr(1:3,2) = real(v, qp); vr(1:3,3) = aimag(v)
  end if
contains
  real(qp) function cub(x)
    real(qp), intent(in) :: x
    cub = ((x + c2)*x + c1)*x + c0
  end function
  real(qp) function det3(b)
    real(qp), intent(in) :: b(3,3)
    det3 = b(1,1)*(b(2,2)*b(3,3) - b(2,3)*b(3,2)) - b(1,2)*(b(2,1)*b(3,3) - b(2,3)*b(3,1)) &
         + b(1,3)*(b(2,1)*b(3,2) - b(2,2)*b(3,1))
  end function
  real(qp) function polish(x0)
    ! Newton on d(x) = det(A - x I), d'(x) = -(sum of the principal 2x2 minors of A - x I)
    real(qp), intent(in) :: x0
    real(qp) :: x, b(3,3), d, dd, xn
    integer :: i, kk
    x = x0
    do i = 1, 8
      b = m
      do kk = 1, 3
        b(kk,kk) = b(kk,kk) - x
      end do
      d = det3(b)
      dd = -(b(1,1)*b(2,2) - b(1,2)*b(2,1) + b(1,1)*b(3,3) - b(1,3)*b(3,1) + b(2,2)*b(3,3) - b(2,3)*b(3,2))
      if (dd == 0.0_qp .or. d == 0.0_qp) exit
      xn = x - d/dd
      if (abs(xn - x) <= 2.0_qp*epsilon(1.0_qp)*abs(x)) then
        x = xn; exit
      end if
      x = xn
    end do
    polish = x
  end function
  subroutine sort3(w)
    real(qp), intent(inout) :: w(3)
    real(qp) :: t
    integer :: i, jj
    do i = 1, 2
      do jj = i + 1, 3
        if (w(jj) < w(i)) then
          t = w(i); w(i) = w(jj); w(jj) = t
        end if
      end do
    end do
  end subroutine
  function nullvec(c) result(w)
    ! null vector of a (numerically) rank-2 3x3 matrix: the largest cross product of two of its rows
    complex(qp), intent(in) :: c(3,3)
    complex(qp) :: w(3)
    real(qp) :: nb, nn
    integer :: i, i1, i2, im
    integer, parameter :: pr(2,3) = reshape([1,2, 1,3, 2,3], [2,3])
    nb = -1.0_qp; w = 0
    do i = 1, 3
      i1 = pr(1,i); i2 = pr(2,i)
      cand(:,i) = [c(i1,2)*c(i2,3) - c(i1,3)*c(i2,2), c(i1,3)*c(i2,1) - c(i1,1)*c(i2,3), c(i1,1)*c(i2,2) - c(i1,2)*c(i2,1)]
      nn = sqrt(sum(abs(cand(:,i))**2))
      if (nn > nb) then
        nb = nn; kb = i
      end if
    end do
    w = cand(:,kb)/nb
    im = maxloc(abs(w), 1)
    w = w*conjg(w(im))/abs(w(im))
  end function
end subroutine dgeev
