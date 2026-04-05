export PHC_HOME  := $(realpath $(dir $(lastword $(MAKEFILE_LIST)))/..)
export CMSDK_DIR ?= $(ARM_IP_LIBRARY_PATH)/Corstone-101/BP210-r1p1-00rel0/BP210-BU-00000-r1p1-00rel0

# ── SpyGlass tool ────────────────────────────────────────────────────────────
SPYGLASS_HOME ?= /eda/synopsys/2022-23/RHELx86/SPYGLASS_2022.06-SP2/SPYGLASS_HOME
SPYGLASS      := $(SPYGLASS_HOME)/bin/spyglass

# ── Target module (override: make cdc MODULE=phc) ────────────────────────────
MODULE ?= phc_ahb

# ── Module-to-top mapping ────────────────────────────────────────────────────
# phc_ahb top-level module name is PHC_AHB (capitalised)
TOP_phc_ahb = PHC_AHB
TOP ?= $(or $(TOP_$(MODULE)),$(MODULE))

# ── All CDC-lintable modules ─────────────────────────────────────────────────
CDC_MODULES = phc_ahb phc

# ── Paths ────────────────────────────────────────────────────────────────────
export FLIST  := $(PHC_HOME)/flist/$(MODULE).flist
export SGDC   := $(PHC_HOME)/cdc/$(MODULE).sgdc
export SWL    := $(PHC_HOME)/cdc/waiver.swl
export SG_TOP := $(TOP)
PRJ           := $(PHC_HOME)/cdc/phc.prj

# SpyGlass output directory
SG_WORK := $(MODULE)_spyglass
RPTDIR  := $(SG_WORK)/cdc_verify/spyglass_reports

# Report files
RPT_SUMMARY := $(MODULE)_cdc_summary.rpt

# ── SpyGlass flags ───────────────────────────────────────────────────────────
SG_FLAGS := -batch \
            -project $(PRJ) \
            -reportdir $(RPTDIR) \
            -work_dir $(SG_WORK)

.PHONY: cdc cdc-each cdc-report clean help

# ── Default target: run CDC analysis ─────────────────────────────────────────
cdc:
	@echo "══════════════════════════════════════════════════════════"
	@echo "  SpyGlass CDC: $(MODULE)  (top = $(TOP))"
	@echo "══════════════════════════════════════════════════════════"
	$(SPYGLASS) $(SG_FLAGS)
	@echo ""
	@echo "CDC analysis complete. Results in $(RPTDIR)/"
	@$(MAKE) --no-print-directory cdc-report

# ── Run CDC on all modules ───────────────────────────────────────────────────
cdc-each:
	@for mod in $(CDC_MODULES); do \
		echo "══════════════════════════════════════════════════════════"; \
		echo "  CDC: $$mod"; \
		echo "══════════════════════════════════════════════════════════"; \
		$(MAKE) cdc MODULE=$$mod || exit 1; \
	done

# ── Extract summary report ───────────────────────────────────────────────────
cdc-report:
	@{ \
	echo "══════════════════════════════════════════════════════════"; \
	echo "  SpyGlass CDC Report: $(MODULE)"; \
	echo "══════════════════════════════════════════════════════════"; \
	echo ""; \
	echo "── Violation Summary ─────────────────────────────────────"; \
	if ls $(RPTDIR)/*summary* 1>/dev/null 2>&1; then \
		cat $(RPTDIR)/*summary*; \
	elif ls $(RPTDIR)/*.rpt 1>/dev/null 2>&1; then \
		grep -h -E '(Error|Warning|Info|Total)' $(RPTDIR)/*.rpt 2>/dev/null || echo "  (no summary lines found)"; \
	else \
		echo "  (no report files found — run 'make cdc' first)"; \
	fi; \
	echo ""; \
	echo "── CDC Crossings (PHC RTL) ──────────────────────────────"; \
	if ls $(RPTDIR)/*.rpt 1>/dev/null 2>&1; then \
		grep -h -E 'phc_|PHC_' $(RPTDIR)/*.rpt 2>/dev/null | head -50 || echo "  (none found)"; \
	else \
		echo "  (no report files)"; \
	fi; \
	echo ""; \
	} | tee $(RPT_SUMMARY)
	@echo "Report saved to: $(RPT_SUMMARY)"

# ── Clean ────────────────────────────────────────────────────────────────────
clean:
	rm -rf *_spyglass *_cdc_summary.rpt \
	       spyglass_output spyglass.log sg_shell.log

# ── Help ─────────────────────────────────────────────────────────────────────
help:
	@echo "PTP Hardware Clock SpyGlass CDC Flow"
	@echo ""
	@echo "Usage:"
	@echo "  make cdc                       - Run CDC analysis (default: $(MODULE))"
	@echo "  make cdc MODULE=phc            - Run CDC for APB top-level only"
	@echo "  make cdc-each                  - Run CDC on all modules"
	@echo "  make cdc-report                - Re-extract summary from last run"
	@echo "  make clean                     - Remove SpyGlass work directories"
	@echo ""
	@echo "CDC modules:"
	@echo "  $(CDC_MODULES)"
	@echo ""
	@echo "Prerequisites:"
	@echo "  SPYGLASS_HOME: $(SPYGLASS_HOME)"
	@echo "  CMSDK_DIR:     $(CMSDK_DIR)"
	@echo ""
	@echo "Note: PHC is a single-clock-domain design. CDC lint validates"
	@echo "that no accidental async paths exist."
