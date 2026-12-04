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
          if(fdiag_h7scan.and.(cfgn==7.or.cfgn==4))then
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

# 7. INTEGRAL curve audit (B): branch counters of t1s_curve_int, M override, and at the H7 failure a 1-D sweep of the
#    pipe 1-wave curve and of the H7 residual in p_L1 for M = 2..64 and a reference M = 4096 (file <H7SCAN>.curve).
s = open(p).read()
s = s.replace("  integer,save :: fdiag_u=0\n",
              "  integer,save :: fdiag_u=0\n  integer,save :: fdiag_ns=0,fdiag_nend=0,fdiag_nscr=0,fdiag_nconf=0,fdiag_npart=0\n")
a = """      ns=this%cfg%junction_t1_acoustic_substeps
      if(ns<=1)ns=2"""
assert s.count(a) >= 1
s = s.replace(a, a + """
      if(fdiag_ns>0)ns=fdiag_ns""")
a = """          cross=any(ea*eb<0.0_wp)
          shi=1.0_wp"""
assert s.count(a) >= 1
s = s.replace(a, a + """
          if(cross)fdiag_nend=fdiag_nend+1""")
a = """            call t1s_regime(uh,th,cid,em,code);if(code/=0)return
            if(any(ea*em<0.0_wp))then
              call t1s_rk4p(ua,0.5_wp*sleft*h,th,cid,fam,uh,code);if(code/=0)return"""
assert s.count(a) >= 1
s = s.replace(a, a.replace("            if(any(ea*em<0.0_wp))then", "            if(any(ea*em<0.0_wp))then\n              fdiag_nscr=fdiag_nscr+1"))
a = """              if(any(ea*em<0.0_wp))then
                cross=.true.;shi=0.5_wp"""
assert s.count(a) >= 1
s = s.replace(a, a + """
                fdiag_nconf=fdiag_nconf+1""")
a = """          if(.not.cross)exit
          curve_int_events=curve_int_events+1"""
assert s.count(a) >= 1
s = s.replace(a, a + """
          fdiag_npart=fdiag_npart+1""")
a = """            end block
            fdiag_h7scan=.false.
          endif"""
assert s.count(a) >= 1
b = """            block
              integer::uu,im,ip,cc
              integer,parameter::mlist(7)=[2,4,8,16,32,64,4096]
              real(wp)::pp,ux(3),fx(3),vx_(6),rg(2),og(12),ug(3,3)
              open(newunit=uu,file=trim(fdiag_h7path)//'.curve',status='replace',action='write')
              write(uu,'(a)')'M,p1,u1_1,u1_2,u1_3,u_l,u_g,alpha,n_end,n_screen,n_confirmed,n_parts,r1s,r2s,code'
              do im=1,7
                fdiag_ns=mlist(im)
                do ip=-200,200
                  pp=q(1)*(1+1e-6_wp*ip/200.0_wp)
                  fdiag_nend=0;fdiag_nscr=0;fdiag_nconf=0;fdiag_npart=0
                  call t1s_curvep(x,thl_,id_left,1,pp,ux,cc)
                  vx_=0
                  if(cc==0)call t1_flux(ux,thl_,id_left,fx,vx_,cc)
                  write(uu,'(i0,",",es24.16,6(",",es24.16),4(",",i0))',advance='no')mlist(im),pp,ux,vx_(5),vx_(6), &
                    vx_(1),fdiag_nend,fdiag_nscr,fdiag_nconf,fdiag_npart
                  call t1s_res(cfgn,z,x,y,thl_,thr_,[pp,q(2)],rg,og,ug,cc)
                  write(uu,'(2(",",es24.16),",",i0)')rg/sc2,cc
                enddo
              enddo
              fdiag_ns=0
              close(uu)
            end block
"""
s = s.replace(a, a.replace('            fdiag_h7scan=.false.', b + '            fdiag_h7scan=.false.'))
open(p, 'w').write(s)
print('INTEGRAL audit hooks added')

# 8. event-mode override for the sweep: fdiag_evf = 1 LEGACY, 2 FROZEN, 0 deck value; the sweep runs both modes
s = open(p).read()
s = s.replace("  integer,save :: fdiag_u=0\n", "  integer,save :: fdiag_u=0\n  integer,save :: fdiag_evf=0\n")
a = "      if(trim(this%cfg%junction_t1_curve_events)=='FROZEN')then\n"
assert s.count(a) == 1
s = s.replace(a, "      if((trim(this%cfg%junction_t1_curve_events)=='FROZEN'.and.fdiag_evf/=1).or.fdiag_evf==2)then\n")
a = "              write(uu,'(a)')'M,p1,u1_1,u1_2,u1_3,u_l,u_g,alpha,n_end,n_screen,n_confirmed,n_parts,r1s,r2s,code'\n              do im=1,7\n"
assert s.count(a) == 1
s = s.replace(a, "              write(uu,'(a)')'M,p1,u1_1,u1_2,u1_3,u_l,u_g,alpha,n_end,n_screen,n_confirmed,n_parts,r1s,r2s,code'\n"
                 "              do kev=1,2\n              fdiag_evf=kev\n              do im=1,7\n")
a = "              fdiag_ns=0\n              close(uu)\n"
assert s.count(a) == 1
s = s.replace(a, "              enddo\n              fdiag_evf=0\n              fdiag_ns=0\n              close(uu)\n")
a = "write(uu,'(i0,\",\",es24.16,6(\",\",es24.16),4(\",\",i0))',advance='no')mlist(im),"
assert s.count(a) == 1
s = s.replace(a, "write(uu,'(i0,\",\",es24.16,6(\",\",es24.16),4(\",\",i0))',advance='no')mlist(im)+100000*(kev-1),")
a = "              integer::uu,im,ip,cc\n              integer,parameter::mlist(7)"
assert s.count(a) == 1
s = s.replace(a, "              integer::uu,im,ip,cc,kev\n              integer,parameter::mlist(7)")
open(p, 'w').write(s)
print('event-mode sweep added')

# 9. FROZEN event log during the sweep (re-evaluation only): sub-step, part, crossing component, bracket, indicators
s = open(p).read()
a = "          ! just beyond the first event with the frozen (pre-event) branch; the closure is C0 there\n"
assert s.count(a) == 1
s = s.replace(a, a + "          if(fdiag_h7scan)then;open(newunit=fdiag_u,file=trim(fdiag_h7path)//'.frz',position='append',action='write');"
                 "write(fdiag_u,'(i0,1x,i0,1x,i0,3(1x,i0),2(1x,es12.4),10(1x,es12.4))')m,npart,kc,strat_piece_freeze,slo,shi,ea,ehi;"
                 "close(fdiag_u);endif\n")
open(p, 'w').write(s)
print('frz log added')

# 10. FROZEN direction decisions (PRIMS_FRZ_DECISIONS=<file>): every single-switch event with its two rates
s = open(p).read()
a = "            if(rb*sb>0.0_wp)then\n              ! transversal: new side\n"
assert s.count(a) == 1
blk = """            block
              integer,save::udec=0
              logical,save::dinit=.false.,don=.false.
              character(len=512)::pdec
              integer::pst2
              if(.not.dinit)then
                dinit=.true.
                call get_environment_variable('PRIMS_FRZ_DECISIONS',pdec,status=pst2)
                don=pst2==0.and.len_trim(pdec)>0
                if(don)open(newunit=udec,file=trim(pdec),status='replace',action='write')
              endif
              if(don)write(udec,'(i0,1x,i0,1x,i0,6(1x,i0),12(1x,es14.6))')m,npart,kcs,pza,pzb,sb,ra,rb,slo,shi,pa,pe, &
                ea(kcs),ehi(kcs),dl,abs(pe-pa),real(cid,wp)
            end block
"""
s = s.replace(a, blk + a)
open(p, 'w').write(s)
print('decision log added')

# 11. assembly FACE failure hook (PRIMS_AS_FAIL_OUT=<file>, first failure only): the Newton trial state of KE_T3C11 at
#     47.136 s fails at the junction face with 1623 for every backtrack. Dump the face pair and re-evaluate the SAME
#     face with the H7 scan of sections 2/7/8 (PRIMS_PD_H7SCAN_OUT) switched on; the original status is returned.
s = open(p).read()
hook = """      if(code/=0)then
        block
          character(len=512)::pth
          integer::pu,pst,st2
          logical,save::asdone=.false.
          if(.not.asdone)then
            call get_environment_variable('PRIMS_AS_FAIL_OUT',pth,status=pst)
            if(pst==0.and.len_trim(pth)>0)then
              asdone=.true.
              open(newunit=pu,file=trim(pth),status='replace',action='write')
              write(pu,'(a,i0,a,i0,a,*(i0,1x))')'# assembly face ',i,' status ',code,' fid ',fid
              write(pu,'(a,6(1x,es24.16))')'# ua ub ',ua,ub
              write(pu,'(a,8(1x,es24.16))')'# inner_last it rnow smin smax flag z q1 q2 ',junction_seal_inner_last
              call get_environment_variable('PRIMS_PD_H7SCAN_OUT',fdiag_h7path,status=pst)
              fdiag_h7scan=(pst==0.and.len_trim(fdiag_h7path)>0)
              if(allocated(this%lagged_dissipation))then
                call this%face_pair(ua,ub,this%cfg%thetav(i),this%cfg%thetav(i+1),fm,fp,st2, &
                  dissipation_matrix=this%lagged_dissipation(:,:,i),left_cell=i,u1_lo_pair=lopair,force_ids=fid)
              else
                call this%face_pair(ua,ub,this%cfg%thetav(i),this%cfg%thetav(i+1),fm,fp,st2,left_cell=i, &
                  u1_lo_pair=lopair,force_ids=fid)
              endif
              fdiag_h7scan=.false.
              write(pu,'(a,i0)')'# status of the re-evaluation (same call without jacobians) ',st2
              close(pu)
            endif
          endif
        end block
        call failure(2000+code,i,'FACE');return
      endif"""
a = """      if(code/=0)then
        call failure(2000+code,i,'FACE');return
      endif"""
n11 = s.count(a)
assert n11 == 2, n11
s = s.replace(a, hook)
open(p, 'w').write(s)
print('assembly face hook added', n11)

# 12. FROZEN first-step failure trace (only while the H7/H4 scan of section 11 is on, first 60 cases): the state, the
#     indicators, the frozen pieces, the failing code and, for a step 1e-9 of the sub-step, the code with all pieces
#     frozen and with each piece released (-1) in turn: which frozen piece leaves its domain of definition.
s = open(p).read()
a = "            code0=code\n"
assert s.count(a) == 1, s.count(a)
blk = """            if(fdiag_h7scan)then
              block
                integer,save::ufz=0,nfz=0
                integer::jj,cj(4),pz0(3)
                real(wp)::ut(3),vt(6),ft(3)
                if(nfz<60)then
                  nfz=nfz+1
                  if(ufz==0)open(newunit=ufz,file=trim(fdiag_h7path)//'.frzfail',status='replace',action='write')
                  pz0=strat_piece_freeze
                  call t1s_rk4p(ua,1e-9_wp*dp,th,cid,fam,ut,cj(4))
                  do jj=1,3
                    strat_piece_freeze=pz0;strat_piece_freeze(jj)=-1
                    call t1s_rk4p(ua,1e-9_wp*dp,th,cid,fam,ut,cj(jj))
                  enddo
                  strat_piece_freeze=-1
                  call t1_flux(ua,th,cid,ft,vt,jj)
                  strat_piece_freeze=pz0
                  write(ufz,'(i0,1x,i0,1x,i0,3(1x,i0),4(1x,i0),4(1x,es16.8),3(1x,es16.8),5(1x,es14.6),6(1x,es16.8))') &
                    m,npart,code,pz0,cj,pa,pe,dp,p0,ua,ea,vt
                endif
              end block
            endif
"""
s = s.replace(a, blk + a)
open(p, 'w').write(s)
print('frozen first-step failure trace added')

# 13. third sweep mode: FROZEN + junction_t1_curve_step='ADAPTIVE' (M code 200000 + M), for the continuity of the
#     error-controlled curve at the same state (fdiag_evf = 3)
s = open(p).read()
a = "      if((trim(this%cfg%junction_t1_curve_events)=='FROZEN'.and.fdiag_evf/=1).or.fdiag_evf==2)then\n"
assert s.count(a) == 1
s = s.replace(a, "      if((trim(this%cfg%junction_t1_curve_events)=='FROZEN'.and.fdiag_evf/=1).or.fdiag_evf>=2)then\n")
a = "      adapt=trim(this%cfg%junction_t1_curve_step)=='ADAPTIVE'\n"
assert s.count(a) == 1
s = s.replace(a, "      adapt=(trim(this%cfg%junction_t1_curve_step)=='ADAPTIVE'.and.fdiag_evf/=2).or.fdiag_evf==3\n")
a = "              do kev=1,2\n"
assert s.count(a) == 1
s = s.replace(a, "              do kev=1,3\n")
open(p, 'w').write(s)
print('adaptive sweep mode added')

# 14. (T4C18 start-up stall) for the FIRST frozen first-step failure only: dyadic fraction scan s = 2^-k (k = 0..34) of
#     the failing sub-step: per-stage codes of the RK4 step with the frozen pieces, gas Reynolds indicator and u_g at the
#     end state (frozen), and the same with the natural pieces (LEGACY). Written to <H7SCAN>.frzscan.
s = open(p).read()
a = """                    m,npart,code,pz0,cj,pa,pe,dp,p0,ua,ea,vt
"""
assert s.count(a) == 1, s.count(a)
blk = """                  if(nfz==1)then
                    block
                      integer::us,kk,cs(4),cl,ce,cle
                      real(wp)::sf,k1(3),k2(3),k3(3),k4(3),uf(3),ul_(3),ef(5),el(5),vf(6),vl(6),fz(3)
                      open(newunit=us,file=trim(fdiag_h7path)//'.frzscan',status='replace',action='write')
                      write(us,'(a)')'k s c1 c2 c3 c4 code_end_frozen Reg_m2000_frozen ug_frozen alpha_frozen code_legacy code_end_legacy Reg_m2000_legacy ug_legacy alpha_legacy'
                      do kk=0,34
                        sf=0.5_wp**kk;cs=99;ce=99;ef=0;vf=0
                        strat_piece_freeze=pz0
                        call t1s_fieldp(ua,th,cid,fam,k1,cs(1))
                        if(cs(1)==0)call t1s_fieldp(ua+0.5_wp*sf*dp*k1,th,cid,fam,k2,cs(2))
                        if(cs(2)==0)call t1s_fieldp(ua+0.5_wp*sf*dp*k2,th,cid,fam,k3,cs(3))
                        if(cs(3)==0)call t1s_fieldp(ua+sf*dp*k3,th,cid,fam,k4,cs(4))
                        if(cs(4)==0)then
                          uf=ua+sf*dp*(k1+2*k2+2*k3+k4)/6.0_wp
                          call t1s_regime(uf,th,cid,ef,ce)
                          if(ce==0)call t1_flux(uf,th,cid,fz,vf,ce)
                        endif
                        strat_piece_freeze=-1;el=0;vl=0
                        call t1s_rk4p(ua,sf*dp,th,cid,fam,ul_,cl)
                        cle=99
                        if(cl==0)then
                          call t1s_regime(ul_,th,cid,el,cle)
                          if(cle==0)call t1_flux(ul_,th,cid,fz,vl,cle)
                        endif
                        write(us,'(i0,1x,es12.4,5(1x,i0),3(1x,es16.8),2(1x,i0),3(1x,es16.8))')kk,sf,cs,ce,ef(1),vf(6),vf(1), &
                          cl,cle,el(1),vl(6),vl(1)
                      enddo
                      close(us)
                      strat_piece_freeze=pz0
                    end block
                  endif
"""
s = s.replace(a, a + blk)
open(p, 'w').write(s)
print('frozen fraction scan added')
