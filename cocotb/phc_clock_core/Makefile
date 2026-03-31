SIM             = vcs
TOPLEVEL_LANG   = verilog

PHC_HOME ?= $(realpath $(CURDIR)/../..)
export PHC_HOME

VERILOG_SOURCES = $(CURDIR)/tb_top.sv

TOPLEVEL = tb_top
MODULE   = test_phc_clock_core

COMPILE_ARGS += -full64 -sverilog -timescale=1ns/1ps -debug_access+all -kdb
COMPILE_ARGS += -f $(PHC_HOME)/flist/phc_clock_core.flist
SIM_ARGS     += +vcs+dumpvars+waves.vcd

ifdef COVERAGE
  CM_METRICS    ?= line+cond+fsm+tgl+branch
  COMPILE_ARGS  += -cm $(CM_METRICS)
  SIM_ARGS      += -cm $(CM_METRICS) -cm_dir $(CURDIR)/coverage.vdb
endif

include $(shell cocotb-config --makefiles)/Makefile.sim
