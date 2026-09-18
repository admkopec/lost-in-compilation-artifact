CC ?= cc
OPT ?= -O2
BUILD ?= build
POISON_INCLUDE ?= ../../pqdss-toolchain/ct-tools/timecop/src
CT ?= 0
EXTRA_DEFS ?=
BACKEND_FLAGS ?= $(PORTABLE_FLAGS)

WARN = -W -Wextra -Wundef -Wshadow
PORTABLE_FLAGS = -DFNDSA_AVX2=0 -DFNDSA_SSE2=0 -DFNDSA_NEON=0 -DFNDSA_RV64D=0
CPPFLAGS = -I.. $(BACKEND_FLAGS) $(EXTRA_DEFS)
CFLAGS = $(OPT) $(WARN)

ifeq ($(CT),1)
CPPFLAGS += -DFNDSA_CT_TESTING=1 -I$(POISON_INCLUDE)
endif

COMMON = ../codec.c ../mq.c ../sha3.c ../sysrng.c ../util.c
KGEN = ../kgen.c ../kgen_fxp.c ../kgen_gauss.c ../kgen_mp31.c \
	../kgen_ntru.c ../kgen_poly.c ../kgen_zint31.c
SIGN = ../sign.c ../sign_core.c ../sign_fpoly.c ../sign_fpr.c ../sign_sampler.c

.PHONY: all functional clean
all: $(BUILD)/ct_keygen $(BUILD)/ct_sign
functional: all

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/ct_keygen: test_ct_keygen.c ct_annotations.h $(COMMON) $(KGEN) | $(BUILD)
	$(CC) $(CPPFLAGS) $(CFLAGS) -o $@ test_ct_keygen.c $(COMMON) $(KGEN)

$(BUILD)/ct_sign: test_ct_sign.c ct_annotations.h $(COMMON) $(KGEN) $(SIGN) | $(BUILD)
	$(CC) $(CPPFLAGS) $(CFLAGS) -o $@ test_ct_sign.c $(COMMON) $(KGEN) $(SIGN)

clean:
	rm -rf $(BUILD)
