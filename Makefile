# Build trigger-pull, trigger-wait and trigger-listen from src/ into bin/.
# Objects and generated headers go to build/; nothing is written in src/.
# The old build is in Makefile.djb:  gmake -f Makefile.djb
#
# Works with GNU make and BSD make.

# The compiler is CC of the command line or of the environment, else gcc,
# which the old build's compile and load have from src/conf-cc and
# src/conf-ld.  Not ?=, which make's built-in CC would defeat.
CC != echo "$${CC:-gcc}"
# The old build's flags; set CFLAGS on the command line for others.
CFLAGS = -O2 -fomit-frame-pointer -Wimplicit -Wunused -Wcomment \
	-Wchar-subscripts -Wuninitialized -Wshadow -Wcast-qual -Wcast-align \
	-Wwrite-strings
LDFLAGS =
AR = ar
RANLIB = ranlib

PROGS = bin/trigger-pull bin/trigger-wait bin/trigger-listen

# The members of unix.a, in the order of src/unix=l.
LIBOBJS = build/alloc.o build/alloc_re.o build/buffer.o build/buffer_2.o \
	build/buffer_put.o build/buffer_write.o build/byte_copy.o \
	build/byte_diff.o build/env.o build/error.o build/error_str.o \
	build/fifo.o build/fmt_ulong.o build/iopause.o build/lock_ex.o \
	build/lock_exnb.o build/ndelay_off.o build/ndelay_on.o \
	build/open_append.o build/open_read.o build/open_write.o \
	build/pathexec_env.o build/pathexec_run.o build/prot.o \
	build/scan_uint.o build/scan_ulong.o build/sgetopt.o build/sig.o \
	build/sig_block.o build/sig_catch.o build/sig_pause.o build/str_chr.o \
	build/str_len.o build/str_start.o build/str_diff.o \
	build/stralloc_cat.o build/stralloc_catb.o build/stralloc_cats.o \
	build/stralloc_eady.o build/stralloc_opyb.o build/stralloc_opys.o \
	build/stralloc_pend.o build/strerr.o build/strerr_die.o \
	build/strerr_sys.o build/subgetopt.o build/taia_add.o \
	build/taia_approx.o build/taia_frac.o build/taia_less.o \
	build/taia_now.o build/taia_sub.o build/taia_uint.o \
	build/wait_nohang.o build/wait_pid.o

OBJS = $(LIBOBJS) build/trigger-pull.o build/trigger-wait.o \
	build/trigger-listen.o build/chkshsgr.o

# Headers chosen for this system by a probe, as the old build does.
GENHDRS = build/hasflock.h build/hasmkffo.h build/hassgact.h \
	build/hassgprm.h build/hasshsgr.h build/haswaitp.h build/iopause.h \
	build/select.h build/uint64.h

# The sources, by name in src/.  No wildcard: an old in-tree build leaves
# its own generated headers in src/, and they must not be taken.
SRCS = alloc.c alloc_re.c buffer.c buffer_2.c buffer_put.c buffer_write.c \
	byte_copy.c byte_diff.c chkshsgr.c env.c error.c error_str.c fifo.c \
	fmt_ulong.c iopause.c lock_ex.c lock_exnb.c ndelay_off.c ndelay_on.c \
	open_append.c open_read.c open_write.c pathexec_env.c pathexec_run.c \
	prot.c scan_uint.c scan_ulong.c sgetopt.c sig.c sig_block.c \
	sig_catch.c sig_pause.c str_chr.c str_diff.c str_len.c str_start.c \
	stralloc_cat.c stralloc_catb.c stralloc_cats.c stralloc_eady.c \
	stralloc_opyb.c stralloc_opys.c stralloc_pend.c strerr.c strerr_die.c \
	strerr_sys.c subgetopt.c taia_add.c taia_approx.c taia_frac.c \
	taia_less.c taia_now.c taia_sub.c taia_uint.c trigger-listen.c \
	trigger-pull.c trigger-wait.c wait_nohang.c wait_pid.c \
	alloc.h buffer.h byte.h env.h error.h exit.h fifo.h fmt.h gen_alloc.h \
	gen_allocdefs.h lock.h ndelay.h open.h pathexec.h prot.h scan.h \
	sgetopt.h sig.h str.h stralloc.h strerr.h subgetopt.h tai.h taia.h \
	wait.h \
	tryflock.c trymkffo.c trypoll.c trysgact.c trysgprm.c tryshsgr.c \
	trysysel.c tryulong64.c trywaitp.c \
	hasflock.h1 hasflock.h2 hasmkffo.h1 hasmkffo.h2 hassgact.h1 \
	hassgact.h2 hassgprm.h1 hassgprm.h2 hasshsgr.h1 hasshsgr.h2 \
	haswaitp.h1 haswaitp.h2 iopause.h1 iopause.h2 select.h1 select.h2 \
	uint64.h1 uint64.h2

all: $(PROGS)

# build/ holds a link to each source, and each is compiled by that name, so
# that "..." includes are searched in build/, where the generated headers
# are, and never in src/, where an old in-tree build may have left others.
build/.links: Makefile
	mkdir -p build
	(cd build && for f in $(SRCS); do ln -sf ../src/$$f . || exit 1; done)
	touch $@

bin/trigger-pull: build/trigger-pull.o build/unix.a
	mkdir -p bin
	$(CC) $(LDFLAGS) -o $@ build/trigger-pull.o build/unix.a

bin/trigger-wait: build/trigger-wait.o build/unix.a
	mkdir -p bin
	$(CC) $(LDFLAGS) -o $@ build/trigger-wait.o build/unix.a

bin/trigger-listen: build/trigger-listen.o build/unix.a
	mkdir -p bin
	$(CC) $(LDFLAGS) -o $@ build/trigger-listen.o build/unix.a

build/unix.a: $(LIBOBJS)
	rm -f $@
	$(AR) cr $@ $(LIBOBJS)
	$(RANLIB) $@

$(OBJS): build/.links
	$(CC) $(CFLAGS) -c -o $@ $(@:.o=.c)

# The probes.  src/choose.sh, run in build/, compiles (c), links (l) and
# runs (r) a try*.c with ./compile and ./load, and prints the .h2 where all
# of that succeeds, else the .h1.
build/compile: build/.links
	printf '%s\n' '#!/bin/sh' 'exec $(CC) $(CFLAGS) -c -o "$$@"' >$@
	chmod 755 $@

build/load: build/.links
	printf '%s\n' '#!/bin/sh' 'output="$$1"; shift' 'main="$$1"; shift' \
	  'exec $(CC) $(LDFLAGS) -o "$$output" "$$main".o "$$@"' >$@
	chmod 755 $@

# In a shell of its own: BSD make -j runs a recipe in one shell, where a
# cd would carry to the lines after it.
CHOOSE = sh -c 'cd build && sh ../src/choose.sh "$$@" >$(@F).tmp && \
	mv $(@F).tmp $(@F)' choose

$(GENHDRS): build/.links build/compile build/load src/choose.sh

build/hasflock.h: src/tryflock.c src/hasflock.h1 src/hasflock.h2
	$(CHOOSE) cl tryflock hasflock.h1 hasflock.h2

build/hasmkffo.h: src/trymkffo.c src/hasmkffo.h1 src/hasmkffo.h2
	$(CHOOSE) cl trymkffo hasmkffo.h1 hasmkffo.h2

build/hassgact.h: src/trysgact.c src/hassgact.h1 src/hassgact.h2
	$(CHOOSE) cl trysgact hassgact.h1 hassgact.h2

build/hassgprm.h: src/trysgprm.c src/hassgprm.h1 src/hassgprm.h2
	$(CHOOSE) cl trysgprm hassgprm.h1 hassgprm.h2

build/hasshsgr.h: src/tryshsgr.c src/hasshsgr.h1 src/hasshsgr.h2 \
		build/chkshsgr src/warn-shsgr
	build/chkshsgr || { cat src/warn-shsgr >&2; exit 1; }
	$(CHOOSE) clr tryshsgr hasshsgr.h1 hasshsgr.h2

build/haswaitp.h: src/trywaitp.c src/haswaitp.h1 src/haswaitp.h2
	$(CHOOSE) cl trywaitp haswaitp.h1 haswaitp.h2

build/iopause.h: src/trypoll.c src/iopause.h1 src/iopause.h2
	$(CHOOSE) clr trypoll iopause.h1 iopause.h2

build/select.h: src/trysysel.c src/select.h1 src/select.h2
	$(CHOOSE) c trysysel select.h1 select.h2

build/uint64.h: src/tryulong64.c src/uint64.h1 src/uint64.h2
	$(CHOOSE) clr tryulong64 uint64.h1 uint64.h2

build/chkshsgr: build/chkshsgr.o
	$(CC) $(LDFLAGS) -o $@ build/chkshsgr.o

# The check of the old build's rts: src/rts.run finds the programs in the
# directory it starts in, and its output is to equal src/rts.exp.
test: all
	rm -rf build/rts
	mkdir build/rts
	(cd build/rts && ln -s ../../bin/trigger-pull ../../bin/trigger-wait \
	  ../../bin/trigger-listen .)
	(cd build/rts && sh ../../src/rts.run 2>&1 | cat -v >../rts.out)
	diff src/rts.exp build/rts.out

clean:
	rm -rf bin build

.PHONY: all clean test

# What each object is made from, as in src/Makefile.
build/alloc.o: src/alloc.c src/alloc.h src/error.h
build/alloc_re.o: src/alloc_re.c src/alloc.h src/byte.h
build/buffer.o: src/buffer.c src/buffer.h
build/buffer_2.o: src/buffer_2.c src/buffer.h
build/buffer_put.o: src/buffer_put.c src/buffer.h src/str.h src/byte.h \
	src/error.h
build/buffer_write.o: src/buffer_write.c src/buffer.h
build/byte_copy.o: src/byte_copy.c src/byte.h
build/byte_diff.o: src/byte_diff.c src/byte.h
build/chkshsgr.o: src/chkshsgr.c
build/env.o: src/env.c src/str.h src/env.h
build/error.o: src/error.c src/error.h
build/error_str.o: src/error_str.c src/error.h
build/fifo.o: src/fifo.c build/hasmkffo.h src/fifo.h
build/fmt_ulong.o: src/fmt_ulong.c src/fmt.h
build/iopause.o: src/iopause.c build/select.h build/uint64.h src/tai.h \
	src/taia.h build/iopause.h
build/lock_ex.o: src/lock_ex.c build/hasflock.h src/lock.h
build/lock_exnb.o: src/lock_exnb.c build/hasflock.h src/lock.h
build/ndelay_off.o: src/ndelay_off.c src/ndelay.h
build/ndelay_on.o: src/ndelay_on.c src/ndelay.h
build/open_append.o: src/open_append.c src/open.h
build/open_read.o: src/open_read.c src/open.h
build/open_write.o: src/open_write.c src/open.h
build/pathexec_env.o: src/pathexec_env.c src/gen_alloc.h src/stralloc.h \
	src/alloc.h src/str.h src/byte.h src/env.h src/pathexec.h
build/pathexec_run.o: src/pathexec_run.c src/error.h src/gen_alloc.h \
	src/stralloc.h src/str.h src/env.h src/pathexec.h
build/prot.o: src/prot.c build/hasshsgr.h src/prot.h
build/scan_uint.o: src/scan_uint.c src/scan.h
build/scan_ulong.o: src/scan_ulong.c src/scan.h
build/sgetopt.o: src/sgetopt.c src/buffer.h src/sgetopt.h src/subgetopt.h
build/sig.o: src/sig.c src/sig.h
build/sig_block.o: src/sig_block.c src/sig.h build/hassgprm.h
build/sig_catch.o: src/sig_catch.c src/sig.h build/hassgact.h
build/sig_pause.o: src/sig_pause.c src/sig.h build/hassgprm.h
build/str_chr.o: src/str_chr.c src/str.h
build/str_diff.o: src/str_diff.c src/str.h
build/str_len.o: src/str_len.c src/str.h
build/str_start.o: src/str_start.c src/str.h
build/stralloc_cat.o: src/stralloc_cat.c src/byte.h src/gen_alloc.h \
	src/stralloc.h
build/stralloc_catb.o: src/stralloc_catb.c src/gen_alloc.h src/stralloc.h \
	src/byte.h
build/stralloc_cats.o: src/stralloc_cats.c src/byte.h src/str.h \
	src/gen_alloc.h src/stralloc.h
build/stralloc_eady.o: src/stralloc_eady.c src/alloc.h src/gen_alloc.h \
	src/stralloc.h src/gen_allocdefs.h
build/stralloc_opyb.o: src/stralloc_opyb.c src/gen_alloc.h src/stralloc.h \
	src/byte.h
build/stralloc_opys.o: src/stralloc_opys.c src/byte.h src/str.h \
	src/gen_alloc.h src/stralloc.h
build/stralloc_pend.o: src/stralloc_pend.c src/alloc.h src/gen_alloc.h \
	src/stralloc.h src/gen_allocdefs.h
build/strerr.o: src/strerr.c src/gen_alloc.h src/stralloc.h src/strerr.h
build/strerr_die.o: src/strerr_die.c src/buffer.h src/strerr.h
build/strerr_sys.o: src/strerr_sys.c src/error.h src/strerr.h
build/subgetopt.o: src/subgetopt.c src/subgetopt.h
build/taia_add.o: src/taia_add.c build/uint64.h src/tai.h src/taia.h
build/taia_approx.o: src/taia_approx.c build/uint64.h src/tai.h src/taia.h
build/taia_frac.o: src/taia_frac.c build/uint64.h src/tai.h src/taia.h
build/taia_less.o: src/taia_less.c build/uint64.h src/tai.h src/taia.h
build/taia_now.o: src/taia_now.c build/uint64.h src/tai.h src/taia.h
build/taia_sub.o: src/taia_sub.c build/uint64.h src/tai.h src/taia.h
build/taia_uint.o: src/taia_uint.c build/uint64.h src/tai.h src/taia.h
build/trigger-listen.o: src/trigger-listen.c src/str.h src/byte.h src/fmt.h \
	src/scan.h src/exit.h src/prot.h src/open.h src/wait.h \
	src/gen_alloc.h src/stralloc.h src/alloc.h src/buffer.h src/error.h \
	src/strerr.h src/subgetopt.h src/sgetopt.h src/pathexec.h src/sig.h \
	build/uint64.h src/tai.h src/taia.h build/iopause.h src/env.h \
	src/fifo.h src/ndelay.h
build/trigger-pull.o: src/trigger-pull.c src/strerr.h src/error.h \
	src/ndelay.h src/exit.h src/sig.h src/open.h
build/trigger-wait.o: src/trigger-wait.c src/strerr.h src/open.h src/exit.h \
	src/ndelay.h src/fifo.h build/iopause.h src/sig.h build/uint64.h \
	src/tai.h src/taia.h src/subgetopt.h src/sgetopt.h src/scan.h \
	src/wait.h src/pathexec.h
build/wait_nohang.o: src/wait_nohang.c build/haswaitp.h
build/wait_pid.o: src/wait_pid.c src/error.h build/haswaitp.h
