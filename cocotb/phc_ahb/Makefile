SIM             = vcs
TOPLEVEL_LANG   = verilog

PHC_HOME ?= $(realpath $(CURDIR)/../..)
export PHC_HOME
export CMSDK_DIR ?= $(ARM_IP_LIBRARY_PATH)/Corstone-101/BP210-r1p1-00rel0/BP210-BU-00000-r1p1-00rel0

VERILOG_SOURCES = $(CURDIR)/tb_top.sv

TOPLEVEL = tb_top
MODULE   = test_phc_ahb

COMPILE_ARGS += -full64 -sverilog -timescale=1ns/1ps -debug_access+all -kdb
COMPILE_ARGS += -f $(PHC_HOME)/flist/phc_ahb.flist
SIM_ARGS     += +vcs+dumpvars+waves.vcd

ifdef COVERAGE
  CM_METRICS    ?= line+cond+fsm+tgl+branch
  COMPILE_ARGS  += -cm $(CM_METRICS)
  SIM_ARGS      += -cm $(CM_METRICS) -cm_dir $(CURDIR)/coverage.vdb
endif

# ── C Driver Shared Library (for driver-in-the-loop testing) ────────────
PHC_SW       := $(PHC_HOME)/src/sw
CC_HOST      := gcc
CFLAGS_HOST  := -shared -fPIC -DHAL_TEST_MODE -O0 -g -Wall -Wextra

# Default target: just run cocotb simulation (sim is defined by Makefile.sim)
all: sim

# Ensure generated headers exist (from RDL sources) before compiling
.PHONY: generate-headers
generate-headers:
	$(MAKE) -C $(PHC_SW) generate

libphc_driver.so: generate-headers $(PHC_SW)/phc.c phc_test_wrappers.c \
                  $(PHC_SW)/phc.h $(PHC_SW)/hal_io.h
	$(CC_HOST) $(CFLAGS_HOST) -I$(PHC_SW) -include $(PHC_SW)/hal_io.h \
	    $(PHC_SW)/phc.c phc_test_wrappers.c -o $@

.PHONY: driver-so clean-driver
driver-so: libphc_driver.so

clean-driver:
	rm -f libphc_driver.so

include $(shell cocotb-config --makefiles)/Makefile.sim
