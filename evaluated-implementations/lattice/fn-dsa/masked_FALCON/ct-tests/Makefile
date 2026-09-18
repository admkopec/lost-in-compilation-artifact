CC ?= cc
OPT ?= -O1
BUILD ?= build
MASKORDER ?= 1
POISON_INCLUDE ?= ../../pqdss-toolchain/ct-tools/timecop/src
CT ?= 0
EXTRA_DEFS ?=

WARN = -W -Wextra -Wundef -Wshadow
PORTABLE = -DFNDSA_AVX2=0 -DFNDSA_SSE2=0 -DFNDSA_NEON=0 -DFNDSA_RV64D=0
CPPFLAGS = -I../c-fn-dsa-main -I../include $(PORTABLE) \
	-DFNDSA_MASKED_FALCON=1 -DMASKORDER=$(MASKORDER) $(EXTRA_DEFS)
CFLAGS = $(OPT) $(WARN) -fno-strict-aliasing
LDLIBS = -lm

ifeq ($(CT),1)
CPPFLAGS += -DFNDSA_CT_TESTING=1 -DMASKED_FALCON_CT_TESTING=1 \
	-I$(POISON_INCLUDE)
endif

COMMON = ../c-fn-dsa-main/codec.c ../c-fn-dsa-main/mq.c \
	../c-fn-dsa-main/sha3.c ../c-fn-dsa-main/sysrng.c \
	../c-fn-dsa-main/util.c
KGEN = ../c-fn-dsa-main/kgen.c ../c-fn-dsa-main/kgen_fxp.c \
	../c-fn-dsa-main/kgen_gauss.c ../c-fn-dsa-main/kgen_mp31.c \
	../c-fn-dsa-main/kgen_ntru.c ../c-fn-dsa-main/kgen_poly.c \
	../c-fn-dsa-main/kgen_zint31.c
SIGN = ../c-fn-dsa-main/sign.c ../c-fn-dsa-main/sign_core.c \
	../c-fn-dsa-main/sign_fpoly.c ../c-fn-dsa-main/sign_fpr.c \
	../c-fn-dsa-main/sign_sampler.c
MASKED = ../src/utils.c ../src/gadgets.c ../src/fpr_gadgets.c \
	../src/fpr_modify.c ../src/secfpr.c ../src/fndsa_masked_sampler.c

.PHONY: all functional clean
all: $(BUILD)/ct_keygen $(BUILD)/ct_masked_sign
functional: all

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/ct_keygen: test_ct_keygen.c ct_annotations.h \
		$(COMMON) $(KGEN) | $(BUILD)
	$(CC) $(CPPFLAGS) $(CFLAGS) -o $@ test_ct_keygen.c \
		$(COMMON) $(KGEN)

$(BUILD)/ct_masked_sign: test_ct_masked_sign.c ct_annotations.h \
		$(COMMON) $(KGEN) $(SIGN) $(MASKED) | $(BUILD)
	$(CC) $(CPPFLAGS) $(CFLAGS) -o $@ test_ct_masked_sign.c \
		$(COMMON) $(KGEN) $(SIGN) $(MASKED) $(LDLIBS)

clean:
	rm -rf $(BUILD)
