#!/usr/bin/env python3
"""R27 P2.2 diagnostic copy of module_find.f90: dump of a Bendiksen recovery that ends in PRIMITIVE_ROOT_SEARCH_FAILURE
(env PRIMS_RECOVERY_FAIL_OUT=prefix, at most 8 dumps). Content: inputs, bracket, tolerances, last iterate, and a scan of
the scalar residual over the final bracket (and a wider window)."""
import sys
src, dst = sys.argv[1], sys.argv[2]
s = open(src).read()
def rep(a, b, cnt=1):
    global s
    assert s.count(a) >= 1, a[:90]
    s = s.replace(a, b, cnt)
rep("  logical, save :: requested_unqualified_switch=.false.\n",
    "  logical, save :: requested_unqualified_switch=.false.\n  integer, save :: recfail_count=0\n")
# call sites: not bracketed / collapsed bracket / iterations exhausted
rep("    if (present(status)) status=PRIMITIVE_ROOT_SEARCH_FAILURE\n    if (.not. bracketed) then\n",
    "    if (present(status)) status=PRIMITIVE_ROOT_SEARCH_FAILURE\n    if (.not. bracketed .and. cid==2) call dump_fail(1)\n    if (.not. bracketed) then\n")
rep("      if (xhi-xlo<=xtol) then\n        if (abs(fx)<=ftol) call accept_velocity(x)\n        return\n      end if\n",
    "      if (xhi-xlo<=xtol) then\n        if (abs(fx)<=ftol) call accept_velocity(x)\n        if (abs(fx)>ftol .and. cid==2) call dump_fail(2)\n        return\n      end if\n")
rep("      x=xnew\n      call residual(x,fx,code)\n      if (code/=0) return\n    end do\n  contains\n",
    "      x=xnew\n      call residual(x,fx,code)\n      if (code/=0) return\n    end do\n    if (cid==2) call dump_fail(3)\n  contains\n"
    "    subroutine dump_fail(tag)\n"
    "      integer, intent(in) :: tag\n"
    "      integer :: du, k, cd\n"
    "      character(len=512) :: fn\n"
    "      real(wp) :: v, f, a, b\n"
    "      call get_environment_variable('PRIMS_RECOVERY_FAIL_OUT',fn)\n"
    "      if (len_trim(fn)==0 .or. recfail_count>=8) return\n"
    "      recfail_count=recfail_count+1\n"
    "      open(newunit=du,file=trim(fn)//'_'//achar(48+recfail_count)//'.txt',status='replace')\n"
    "      write(du,'(a,i0,a,i0)') 'tag ',tag,' cid ',cid\n"
    "      write(du,'(a,*(es26.17e3))') 'u ',u1,u2,u3,theta\n"
    "      write(du,'(a,*(es26.17e3))') 'par Cg Cl rho_l0 P_l0 D AREA EPS G MUL MUG sigma njl w_u w_rho tol tola ',Cg,Cl,rho_l0,P_l0,D,AREA,EPS,G,MUL,MUG,sigma,njl_ref,w_u,w_rho,tol,tola\n"
    "      write(du,'(a,*(es26.17e3))') 'prim alpha rhol rhog P ',alpha,rhol,rhog,P\n"
    "      write(du,'(a,l2,a,*(es26.17e3))') 'solve_gas ',solve_gas,' seeds ',ul_seed,ug_seed\n"
    "      write(du,'(a,*(es26.17e3))') 'bracket xlo xhi flo fhi x fx xtol ftol width ',xlo,xhi,flo,fhi,x,fx,xtol,ftol,width\n"
    "      a=min(xlo,xhi); b=max(xlo,xhi)\n"
    "      do k=0,4000\n"
    "        v=a+(b-a)*real(k,wp)/4000.0_wp\n"
    "        call residual(v,f,cd)\n"
    "        write(du,'(a,i0,1x,i0,*(es26.17e3))') 'sb ',k,cd,v,f\n"
    "      end do\n"
    "      a=x-2.0_wp*max(abs(b-a),1e-3_wp); b=x+2.0_wp*max(abs(b-a),1e-3_wp)\n"
    "      do k=0,4000\n"
    "        v=a+(b-a)*real(k,wp)/4000.0_wp\n"
    "        call residual(v,f,cd)\n"
    "        write(du,'(a,i0,1x,i0,*(es26.17e3))') 'sw ',k,cd,v,f\n"
    "      end do\n"
    "      close(du)\n"
    "    end subroutine dump_fail\n")
open(dst, 'w').write(s)
print('patched module_find')
