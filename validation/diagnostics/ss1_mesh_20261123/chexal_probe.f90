program chexal_probe
  !! Round 15 (P0.1/P0.2): thin read-only driver of module_chexal_1992 for audits.
  !! stdin, one request per line (SI; theta in radians FROM THE HORIZONTAL, PRIMS-F convention):
  !!   C alpha rhol rhog jl jg theta D g mul mug sigma branch   -> c0 vgj status signature
  !!   R alpha rhol rhog momentum theta D g mul mug sigma branch -> ul ug status
  !!   H alpha rhol rhog momentum theta D g mul mug sigma branch ulh ugh -> ul ug status (with hints)
  !!   F jg rhol rhog D g mul mug sigma -> jl_ccfl alpha_ccfl status
  use mod_kinds, only: wp
  use module_chexal_1992
  implicit none
  character(len=1) :: mode
  real(wp) :: a,rl,rg,jl,jg,th,d,g,ml,mg,sg,c0,v,mom,ul,ug,ulh,ugh,jls,as
  integer :: b,st,sig,ios
  character(len=600) :: line
  do
    read(*,"(a)",iostat=ios) line
    if(ios/=0)exit
    read(line,*,iostat=ios) mode
    if(ios/=0)exit
    select case(mode)
    case('C')
      read(line,*) mode,a,rl,rg,jl,jg,th,d,g,ml,mg,sg,b
      call chexal_coefficients_si(a,rl,rg,jl,jg,th,d,g,ml,mg,sg,c0,v,st,branch=b,signature=sig)
      write(*,'(2es26.17e3,2i12)') c0,v,st,sig
    case('R')
      read(line,*) mode,a,rl,rg,mom,th,d,g,ml,mg,sg,b
      call chexal_recover_velocities(a,rl,rg,mom,th,d,g,ml,mg,sg,ul,ug,st,branch=b)
      write(*,'(2es26.17e3,i12)') ul,ug,st
    case('H')
      read(line,*) mode,a,rl,rg,mom,th,d,g,ml,mg,sg,b,ulh,ugh
      call chexal_recover_velocities(a,rl,rg,mom,th,d,g,ml,mg,sg,ul,ug,st,branch=b,ul_hint=ulh,ug_hint=ugh)
      write(*,'(2es26.17e3,i12)') ul,ug,st
    case('F')
      read(line,*) mode,jg,rl,rg,d,g,ml,mg,sg
      call chexal_ccfl(jg,rl,rg,d,g,ml,mg,sg,jls,as,st)
      write(*,'(2es26.17e3,i12)') jls,as,st
    case default
      exit
    end select
  enddo
end program chexal_probe
