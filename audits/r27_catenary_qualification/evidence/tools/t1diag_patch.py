#!/usr/bin/env python3
"""R27 P1.2 diagnostic copy: dump of the inner T1 seal problem (t1s_solve2) at its first failures (1623/1624).
Env PRIMS_T1_FAIL_OUT=prefix -> prefix_<n>.txt (n <= 6). Context flag: 1 inside prepare_dissipation, 2 inside the
junction-transmission diagnostic record, 0 otherwise (Newton assembly)."""
import sys
src, dst = sys.argv[1], sys.argv[2]
s = open(src).read()
def rep(a, b, count=1):
    global s
    assert s.count(a) >= 1, a[:80]
    s = s.replace(a, b, count)
rep("  real(wp),save,public :: head_alpha=0, head_pref=0, junction_rstar_last=0\n",
    "  real(wp),save,public :: head_alpha=0, head_pref=0, junction_rstar_last=0\n  integer,save :: t1fail_count=0, t1_ctx=0\n")
rep("    do i=lo,hi-1\n      call front_face_states(this,U,i,ua,ub,fid,status)\n      if(status/=0)return\n"
    "      call this%face_pair(ua,ub,this%cfg%thetav(i),this%cfg%thetav(i+1),fm,fp,status,used_dissipation=dmat,left_cell=i,force_ids=fid)\n"
    "      if(status/=0)return\n",
    "    t1_ctx=1\n    do i=lo,hi-1\n      call front_face_states(this,U,i,ua,ub,fid,status)\n      if(status/=0)then;t1_ctx=0;return;endif\n"
    "      call this%face_pair(ua,ub,this%cfg%thetav(i),this%cfg%thetav(i+1),fm,fp,status,used_dissipation=dmat,left_cell=i,force_ids=fid)\n"
    "      if(status/=0)then;t1_ctx=0;return;endif\n")
rep("      this%lagged_dissipation(:,:,i)=dmat\n    enddo\n  end subroutine\n",
    "      this%lagged_dissipation(:,:,i)=dmat\n    enddo\n    t1_ctx=0\n  end subroutine\n")
dump = '''          block
            integer::du_,i1_,i2_,cd_,ks_
            character(len=512)::fn_
            real(wp)::qq_(2),rr2_(2),oo_(12),uu_(3,3),hw_(2)
            call get_environment_variable('PRIMS_T1_FAIL_OUT',fn_)
            if(len_trim(fn_)>0.and.t1fail_count<6)then
              t1fail_count=t1fail_count+1
              open(newunit=du_,file=trim(fn_)//'_'//achar(48+t1fail_count)//'.txt',status='replace')
              write(du_,'(a,i0,a,i0,a,i0)')'status ',ISTATCODE,' cfgn ',cfgn,' ctx ',t1_ctx
              write(du_,'(a,*(es26.17e3))')'z ',z
              write(du_,'(a,*(es26.17e3))')'x ',x
              write(du_,'(a,*(es26.17e3))')'y ',y
              write(du_,'(a,*(es26.17e3))')'th ',thl_,thr_
              write(du_,'(a,*(es26.17e3))')'q ',q
              write(du_,'(a,*(es26.17e3))')'rr ',rr
              write(du_,'(a,*(es26.17e3))')'o ',o
              write(du_,'(a,*(es26.17e3))')'ust ',ust
              write(du_,'(a,*(es26.17e3))')'sc2 ',sc2
              write(du_,'(a,*(es26.17e3))')'jm ',jm
              write(du_,'(a,*(es26.17e3))')'ds ',ds
              write(du_,'(a,*(es26.17e3))')'sv ',sv
              write(du_,'(a,i0,a,es26.17e3,a,es26.17e3)')'it ',it,' rnow ',rnow,' face_tol ',this%cfg%junction_seal_face_tol
              write(du_,'(a,*(es26.17e3))')'scales omega_P omega_rho omega_u nP_l0 nrho_l0 nCl nCg ',this%cfg%omega_P, &
                this%cfg%omega_rho,this%cfg%omega_u,this%cfg%nP_l0,this%cfg%nrho_l0,this%cfg%nCl,this%cfg%nCg
              do i1_=0,50
                qq_=q+2.0_wp**(-i1_)*ds
                call t1s_res(cfgn,z,x,y,thl_,thr_,qq_,rr2_,oo_,uu_,cd_)
                write(du_,'(a,i0,1x,i0,*(es26.17e3))')'ls ',i1_,cd_,rr2_/sc2,qq_,junction_seal_res_fail
              enddo
              do ks_=1,4
                select case(ks_)
                case(1);hw_=2*abs(ds)
                case(2);hw_=1e-9_wp*max(abs(q),1.0_wp)
                case(3);hw_=1e-6_wp*max(abs(q),1.0_wp)
                case default;hw_=1e-3_wp*max(abs(q),1.0_wp)
                end select
                do i1_=-30,30
                  do i2_=-30,30
                    qq_=q+[real(i1_,wp),real(i2_,wp)]/30.0_wp*hw_
                    call t1s_res(cfgn,z,x,y,thl_,thr_,qq_,rr2_,oo_,uu_,cd_)
                    write(du_,'(a,i0,1x,i0,1x,i0,1x,i0,*(es26.17e3))')'sc ',ks_,i1_,i2_,cd_,rr2_/sc2,qq_,oo_(1:8),junction_seal_res_fail
                  enddo
                enddo
              enddo
              close(du_)
            endif
          end block
'''
rep("          junction_seal_inner_last=[real(it,wp),rnow,sv,0.0_wp,z,q]\n          istat=1623;return\n",
    dump.replace('ISTATCODE', '1623') + "          junction_seal_inner_last=[real(it,wp),rnow,sv,0.0_wp,z,q]\n          istat=1623;return\n")
rep("        q=qn;rr=rn;o=on;ust=un\n      enddo\n      istat=1624\n",
    "        q=qn;rr=rn;o=on;ust=un\n      enddo\n" + dump.replace('ISTATCODE', '1624').replace('          ', '      ', 0) + "      istat=1624\n")
open(dst, 'w').write(s)
print('patched')
