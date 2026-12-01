"""Round 27.3 (P2): kind-independent TEXT restart for the diagnostic builds.

The native restart file is an unformatted stream of the working real kind (real64). A quadruple-precision diagnostic
build (r21_quad_build.sh, wp = real128) cannot read it, which left the Jacobian audit of states that carry tracked
fronts (riser head cell, R21-R27.2 "column U3 of cell 64") without a quadruple reference. This script rewrites, in a
COPY of the sources, the I/O statements of the restart writer and/or reader to list-directed formatted I/O (strings
delimited, 17 / 36 significant digits written by the compiler for real64 / real128: every real64 value is recovered
exactly by both kinds). The I/O lists themselves are untouched, so the text file carries exactly the fields of the
native format. The byte checksum of the native file is not checked on a text file (diagnostic builds only).

usage: r273_text_restart.py SRC_DIR write|read|both
       r273_text_restart.py TEXT_RESTART_FILE tokens   (rewrite a text restart with one value per record)
  write: the build reads NATIVE restart files and writes TEXT ones (converter, double precision)
  read / both: the build reads TEXT restart files (and writes text with 'both')
The solver sources of the repository are never modified by this script.
"""
import re
import sys

src, mode = sys.argv[1], sys.argv[2]

if mode == 'tokens':
    # One value per record. A list-directed READ starts at a new record and discards what is left of the last record
    # it used, so a text file whose records follow the WRITE statements can only be read by READ statements of the
    # same granularity (the native reader splits the header and some size/array pairs differently). With one value
    # per record the item sequence alone defines the file, exactly as in the native stream.
    text = open(src).read()
    tok = re.findall(r'"(?:[^"]|"")*"|\S+', text)
    if any(re.match(r'^\d+\*', t) for t in tok if not t.startswith('"')):
        sys.exit('text-restart tokens: repeat counts (r*c) are not supported')
    open(src, 'w').write(chr(10).join(tok) + chr(10))
    print('tokens: %d values, one per record' % len(tok))
    sys.exit(0)

path = src.rstrip('/') + '/module_simulate_pipe_riser.f90'
s = open(path).read()


def block(name):
    a = s.index('    subroutine %s()' % name)
    b = s.index('    end subroutine', a)
    return a, b


def must(text, old, new, count=None):
    c = text.count(old)
    if c == 0 or (count is not None and c != count):
        sys.exit('text-restart transformation failed: %r found %d times' % (old[:70], c))
    return text.replace(old, new)


if mode in ('write', 'both'):
    a, b = block('restart_write_file')
    w = s[a:b]
    w = must(w, "open(newunit=un,file=trim(fn),access='stream',form='unformatted',status='replace')",
             "open(newunit=un,file=trim(fn),form='formatted',delim='quote',recl=4000000,status='replace')", 1)
    w = must(w, "open(newunit=un,file=trim(fn),access='stream',form='unformatted',status='old',position='append')",
             "open(newunit=un,file=trim(fn),form='formatted',delim='quote',recl=4000000,status='old',position='append')", 1)
    n = len(re.findall(r'write\(un\)', w))
    w = re.sub(r'write\(un\)', 'write(un,*)', w)
    s = s[:a] + w + s[b:]
    if mode == 'write':
        # converter: the state just read from the native file is written again (as text) before the first step
        s = must(s, "    if(.not.restarted)call write_checkpoint()", "    call write_checkpoint()", 1)
    print('writer: %d write statements made list-directed' % n)

if mode in ('read', 'both'):
    a, b = block('restart_read')
    r = s[a:b]
    r = must(r, "access='stream',form='unformatted',status='old',action='read',iostat=ios)",
             "form='formatted',delim='quote',recl=4000000,status='old',action='read',iostat=ios)", 1)
    n = len(re.findall(r'read\(un,iostat=ios\)', r))
    r = re.sub(r'read\(un,iostat=ios\)', 'read(un,*,iostat=ios)', r)
    r = must(r, "hfile=file_hash(trim(this%cfg%restart_file),sz-16)",
             "hfile=h0   ! text restart (diagnostic build): the byte checksum of the native file does not apply", 1)
    # Scales, tolerance and geometry of the file are real64 values; the same quantities evaluated by a real128 run
    # differ from them in the 17th digit. The bitwise identity test of the native reader becomes a 1e-12 relative one.
    r = must(r, "if(any(rsg0/=rsg))error stop",
             "if(any(abs(rsg0-rsg)>1.0e-12_wp*abs(rsg)))error stop", 1)
    r = must(r, "if(any(cw/=this%cfg%cell_width).or.any(th/=thetav))error stop",
             "if(any(abs(cw-this%cfg%cell_width)>1.0e-12_wp*abs(this%cfg%cell_width)).or. &\n"
             "        any(abs(th-thetav)>1.0e-12_wp))error stop", 1)
    # u1_storage='DELTA': the liquid mass of a real64 state is the pair (U1, low word). Only the pressure uses the low
    # word; the volume-constraint test of the primitive recovery (1024 eps) uses U1 alone and, in real128, refuses the
    # pair (the low word is ~1e-17 U1 >> eps). In a real128 build the pair is summed exactly into U1 (low word 0),
    # the same convention as r21_u_to_quad.py for initial states. A real64 build keeps the pair untouched.
    r = must(r, "      if(f1)read(un,*,iostat=ios)ulo\n",
             "      if(f1)read(un,*,iostat=ios)ulo\n"
             "      if(f1.and.precision(1.0_wp)>30)then\n"
             "        U(:,1)=U(:,1)+ulo;ulo=0.0_wp\n"
             "      endif\n", 1)
    s = s[:a] + r + s[b:]
    print('reader: %d read statements made list-directed' % n)

open(path, 'w').write(s)
