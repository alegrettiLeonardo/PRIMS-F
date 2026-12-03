#!/usr/bin/env python3
"""R27.8 P2: patch of a COPY of module_simulate_pipe_riser.f90 for the diagnostic build prims_f_r278_fdiag.

Never applied to the repository sources. Two diagnostic hooks, both inert unless their environment variable is set:
 1. PRIMS_PD_FAIL_OUT: when prepare_dissipation fails at a face, write the face pair (ua, ub, closure ids, status),
    the record junction_seal_inner_last of the failing inner solve, and re-evaluate the SAME face with the g(z)
    sampling of t1s_face switched on (junction_seal_gscan, 201 points on [0, 1]); the original status is returned.
 2. PRIMS_PD_H7SCAN_OUT (only during that re-evaluation): when the H7 inner Newton (t1s_solve2, cfgn = 7) ends with
    1623, write the scaled H7 residual r/sc on two 61 x 61 grids around the failing iterate q = (p_L1, p_M):
    +-2 %, +-30 %, +-1e-4 and +-1e-6 (relative) in each component.
usage: r278_fdiag_patch.py module_simulate_pipe_riser.f90   (in place)
"""
import sys

p = sys.argv[1]
s = open(p).read()

old = """      call this%face_pair(ua,ub,this%cfg%thetav(i),this%cfg%thetav(i+1),fm,fp,status,used_dissipation=dmat,left_cell=i,force_ids=fid)
      if(status/=0)return
      this%lagged_dissipation(:,:,i)=dmat"""
new = """      call this%face_pair(ua,ub,this%cfg%thetav(i),this%cfg%thetav(i+1),fm,fp,status,used_dissipation=dmat,left_cell=i,force_ids=fid)
      if(status/=0)then
        block
          character(len=512)::pth
          integer::pu,pst,kk,st2
          call get_environment_variable('PRIMS_PD_FAIL_OUT',pth,status=pst)
          if(pst==0.and.len_trim(pth)>0)then
            open(newunit=pu,file=trim(pth),status='replace',action='write')
            write(pu,'(a,i0,a,i0,a,*(i0,1x))')'# face ',i,' status ',status,' fid ',fid
            write(pu,'(a,6(1x,es24.16))')'# ua ub ',ua,ub
            write(pu,'(a,8(1x,es24.16))')'# inner_last it rnow smin smax flag z q1 q2 ',junction_seal_inner_last
            call get_environment_variable('PRIMS_PD_H7SCAN_OUT',fdiag_h7path,status=pst)
            fdiag_h7scan=(pst==0.and.len_trim(fdiag_h7path)>0)
            junction_seal_gscan_on=.true.
            call this%face_pair(ua,ub,this%cfg%thetav(i),this%cfg%thetav(i+1),fm,fp,st2,used_dissipation=dmat,left_cell=i,force_ids=fid)
            junction_seal_gscan_on=.false.;fdiag_h7scan=.false.
            write(pu,'(a,i0)')'# status with sampling ',st2
            write(pu,'(a)')'z,g,inner_status,fail_stage,fail_code,fail_U2'
            do kk=0,200
              write(pu,'(es24.16,",",es24.16,",",i0,",",i0,",",i0,",",es24.16)')junction_seal_gscan_z(1)+real(kk,wp)/200.0_wp* &
                (junction_seal_gscan_z(2)-junction_seal_gscan_z(1)),junction_seal_gscan(1,kk),nint(junction_seal_gscan(2,kk)), &
                nint(junction_seal_gscan(3,kk)),nint(junction_seal_gscan(4,kk)),junction_seal_gscan(5,kk)
            enddo
            close(pu)
          endif
        end block
        return
      endif
      this%lagged_dissipation(:,:,i)=dmat"""
assert s.count(old) == 1
s = s.replace(old, new)

old2 = "  logical,save,public :: junction_seal_gscan_on=.false.\n"
assert s.count(old2) == 1
s = s.replace(old2, old2 + "  logical,save,public :: fdiag_h7scan=.false.\n"
                            "  character(len=512),save,public :: fdiag_h7path=''\n")

old3 = """          junction_seal_inner_last=[real(it,wp),rnow,sv,0.0_wp,z,q]
          istat=1623;return"""
assert s.count(old3) == 1
new3 = """          junction_seal_inner_last=[real(it,wp),rnow,sv,0.0_wp,z,q]
          if(fdiag_h7scan.and.cfgn==7)then
            block
              integer::uu,a1,a2,cc,gsz
              real(wp)::qq(2),rg(2),og(12),ug(3,3),span
              real(wp),parameter::spans(4)=[0.02_wp,0.30_wp,1e-4_wp,1e-6_wp]
              open(newunit=uu,file=trim(fdiag_h7path),status='replace',action='write')
              write(uu,'(a,2(1x,es24.16),a,2(1x,es24.16))')'# q_fail ',q,' sc ',sc2
              write(uu,'(a)')'grid,q1,q2,r1s,r2s,code,sfront'
              do gsz=1,4
                span=spans(gsz)
                do a1=-30,30
                  do a2=-30,30
                    qq=[q(1)*(1+span*a1/30.0_wp),q(2)*(1+span*a2/30.0_wp)]
                    call t1s_res(cfgn,z,x,y,thl_,thr_,qq,rg,og,ug,cc)
                    write(uu,'(i0,4(",",es24.16),",",i0,",",es24.16)')gsz,qq,rg/sc2,cc,og(6)
                  enddo
                enddo
              enddo
              close(uu)
            end block
            fdiag_h7scan=.false.
          endif
          istat=1623;return"""
s = s.replace(old3, new3)

# 3. PRIMS_PD_H7R_OUT: every h7r_solve that ends with 1623/1624 appends iterate, scaled residual and iteration count
old4 = """        if(k>40)then
          if(rnow<this%cfg%junction_seal_face_tol)then
            istat=0;return
          endif
          istat=1623;return
        endif
        rprev=rnow;vv=vn;r=rn;sc=scn;fa=fan;uls=un
      enddo
      istat=1624
    end subroutine h7r_solve"""
assert s.count(old4) == 1
new4 = """        if(k>40)then
          if(rnow<this%cfg%junction_seal_face_tol)then
            istat=0;return
          endif
          block
            character(len=512)::pth
            integer::uu,pst
            call get_environment_variable('PRIMS_PD_H7R_OUT',pth,status=pst)
            if(pst==0.and.len_trim(pth)>0)then
              open(newunit=uu,file=trim(pth),position='append',action='write')
              write(uu,'(i0,",",i0,",",es24.16,18(",",es24.16))')1623,it,rnow,vv,r/sc,sc
              close(uu)
            endif
          end block
          istat=1623;return
        endif
        rprev=rnow;vv=vn;r=rn;sc=scn;fa=fan;uls=un
      enddo
      block
            character(len=512)::pth
            integer::uu,pst
            call get_environment_variable('PRIMS_PD_H7R_OUT',pth,status=pst)
            if(pst==0.and.len_trim(pth)>0)then
              open(newunit=uu,file=trim(pth),position='append',action='write')
              write(uu,'(i0,",",i0,",",es24.16,18(",",es24.16))')1624,it,rnow,vv,r/sc,sc
              close(uu)
            endif
          end block
      istat=1624
    end subroutine h7r_solve"""
s = s.replace(old4, new4)
open(p, 'w').write(s)
print('patched', p)

# 4. face trace (only during the diagnostic re-evaluation, gated by fdiag_h7scan): z_c solve and the INTEGRAL G0 rescue
s = open(p).read()
old5 = """      zhi=min(sqrt(max(vy(1),1e-30_wp)),0.999_wp)
      call t1s_solve2r(zhi,q,qg0,x,y,thl_,thr_,qs,o,ust,istat)
"""
assert s.count(old5) == 1
new5 = old5 + """      if(fdiag_h7scan)then
        block
          integer::uu
          open(newunit=uu,file=trim(fdiag_h7path)//'.trace',position='append',action='write')
          write(uu,'(a,es24.16,a,i0,a,8(1x,es24.16))')'zc ',zhi,' istat ',istat,' inner_last ',junction_seal_inner_last
          write(uu,'(a,l1,a,2(1x,es24.16))')'curve_int_on ',curve_int_on,' q ',q
          close(uu)
        end block
      endif
"""
s = s.replace(old5, new5)
old6 = """        call t1s_solve2r(0.0_wp,q,q,x,y,thl_,thr_,qs,o,ust,code)
        if(code==0)then
          g0=o(2);qg0=qs
          if(g0<0.0_wp.and.trim(this%cfg%junction_seal)/='H4_ONLY'.and. &"""
assert s.count(old6) == 1
new6 = """        call t1s_solve2r(0.0_wp,q,q,x,y,thl_,thr_,qs,o,ust,code)
        if(fdiag_h7scan)then
          block
            integer::uu
            open(newunit=uu,file=trim(fdiag_h7path)//'.trace',position='append',action='write')
            write(uu,'(a,i0,a,4(1x,es24.16),a,es24.16)')'G0 rescue code ',code,' o(1:2),o(5),tol ',o(1),o(2),o(5), &
              this%cfg%junction_seal_face_tol,' seal ',0.0_wp
            write(uu,'(a,a)')'junction_seal ',trim(this%cfg%junction_seal)
            close(uu)
          end block
        endif
        if(code==0)then
          g0=o(2);qg0=qs
          if(g0<0.0_wp.and.trim(this%cfg%junction_seal)/='H4_ONLY'.and. &"""
s = s.replace(old6, new6)
open(p, 'w').write(s)
print('face trace hooks added')

# 6. G0 stage and Illinois trace (re-evaluation only)
s = open(p).read()
TR = ("{ind}if(fdiag_h7scan)then;open(newunit=fdiag_u,file=trim(fdiag_h7path)//'.trace',position='append',action='write');"
      "write(fdiag_u,'(a,a,es24.16,a,i0,a,6(1x,es24.16))')'{tag}',' z ',{z},' istat ',istat,' o1 o2 o5 qs ',o(1),o(2),o(5),qs,"
      "0.0_wp;close(fdiag_u);endif")
old7 = """        call t1s_solve2r(0.0_wp,q,q,x,y,thl_,thr_,qs,o,ust,istat)
        if(istat==0)then
          g0=o(2);qg0=qs"""
assert s.count(old7) == 1
s = s.replace(old7, old7.split(chr(10))[0] + chr(10) + TR.format(ind='        ', tag='G0', z='0.0_wp') + chr(10) +
              chr(10).join(old7.split(chr(10))[1:]))
old8 = """          call t1s_solve2r(zm,q,qg0,x,y,thl_,thr_,qs,o,ust,istat)
          if(istat/=0.and.h7r_on)then"""
assert s.count(old8) == 1
s = s.replace(old8, old8.split(chr(10))[0] + chr(10) + TR.format(ind='          ', tag='ILL', z='zm') + chr(10) +
              old8.split(chr(10))[1])
open(p, 'w').write(s)
print('G0/Illinois trace added')

# 6b. label 700 (H7) and H7R entry/exit trace (re-evaluation only)
s = open(p).read()
T2 = ("{ind}if(fdiag_h7scan)then;open(newunit=fdiag_u,file=trim(fdiag_h7path)//'.trace',position='append',action='write');"
      "write(fdiag_u,'(a,a,i0,a,3(1x,es24.16))')'{tag}',' istat ',istat,' x ',{v};close(fdiag_u);endif")
old9 = """700   continue
      call t1s_solve2(7,0.0_wp,x,y,thl_,thr_,q,o,ust,istat)
"""
assert s.count(old9) == 1
s = s.replace(old9, old9 + T2.format(ind='      ', tag='H7', v='o(6),q(1),q(2)') + chr(10))
old10 = """        call t1s_h7r(x,y,thl_,thr_,q,sfront,ust,v3,flux,istat,spd,trace,info);return"""
assert s.count(old10) == 1
s = s.replace(old10, """        call t1s_h7r(x,y,thl_,thr_,q,sfront,ust,v3,flux,istat,spd,trace,info)
""" + T2.format(ind='        ', tag='H7R_exit', v='sfront,v3(6),0.0_wp') + """
        return""")
old11 = """      if(.not.(l1(1)<0.0_wp.and.l1(2)>sfront.and.seal_riser_ok(l3,v3).and.l3(3)>0.0_wp))then
        junction_seal_wave_last=[3.0_wp,sfront,l1,l3,v1(1),v1(6)]"""
assert s.count(old11) == 1
s = s.replace(old11, T2.format(ind='      ', tag='H7_checks', v='l1(1),l1(2)-sfront,l3(3)') + chr(10) + old11)
open(p, 'w').write(s)
print('H7 trace added')

# 5. site marks: every 'istat=1623' / 'istat=1624' statement of the ORIGINAL source writes its original line number
#    (only during the diagnostic re-evaluation)
import re
s = s.replace("  logical,save,public :: fdiag_h7scan=.false.\n",
              "  logical,save,public :: fdiag_h7scan=.false.\n  integer,save :: fdiag_u=0\n")
L = s.split('\n'); out = []; n = 0
for k, line in enumerate(L):
    m = re.match(r'\s*istat=(1623|1624)\b', line)   # statements only; one-line IFs are left unmarked
    if m:
        n += 1
        ind = line[:len(line) - len(line.lstrip())]
        out.append(ind + "if(fdiag_h7scan)then;open(newunit=fdiag_u,file=trim(fdiag_h7path)//'.sites',position='append',"
                   "action='write');write(fdiag_u,'(a,i0,a,a)')'site ',%d,' code %s';close(fdiag_u);endif" % (n, m.group(1)))
    out.append(line)
s = '\n'.join(out)
open(p, 'w').write(s)
print('site marks', n)
