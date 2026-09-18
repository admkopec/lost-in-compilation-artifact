CT_DIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
CT_CPPFLAGS := -DSLH_CT_TESTING -DPARAMS=$(PARAMS) -I. -I$(CT_DIR) -I$(TIMECOP_INCLUDE_DIR) \
	$(CT_EXTRA_CPPFLAGS) -include $(CT_DIR)/ct_annotations.h

.PHONY: ct_build
ct_build: $(SOURCES)
	$(CC) $(CFLAGS) $(CT_CPPFLAGS) -D$(CT_MODE) -o $(CT_OUT) \
		$(SOURCES) $(CT_DIR)/ct_random.c $(CT_DIR)/ct_harness.c $(LDLIBS)
