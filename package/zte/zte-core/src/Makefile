# SPDX-License-Identifier: GPL-2.0-only
CC ?= gcc
LD_CC ?= $(CC)
CFLAGS ?= -O2
ENABLE_FWSLOT ?= 0

override CFLAGS += -std=c11 -D_GNU_SOURCE -Wall -Wextra \
	-ffunction-sections -fdata-sections \
	-DZTE_CORE_MULTICALL=1 \
	-DZTE_CORE_ENABLE_FWSLOT=$(ENABLE_FWSLOT)
override LDFLAGS += -Wl,--gc-sections

CORE_OBJS := \
	zte_core_main.o \
	zte_core_common.o \
	npu_qos.o \
	client_limits.o \
	wan_ports.o \
	oaf_db.o \
	sqm_hist.o \
	sqm_ctl.o \
	sqm-npu-autorate.o

ifeq ($(ENABLE_FWSLOT),1)
CORE_OBJS += zte-fwslot.o
endif

all: zte-core

zte-core: $(CORE_OBJS)
	$(LD_CC) $(LDFLAGS) -o $@ $(CORE_OBJS)

%.o: %.c zte_core.h
	$(CC) $(CFLAGS) $(CPPFLAGS) -c -o $@ $<

sqm-npu-autorate.o: sqm_ext/sqm-npu-autorate.c
	$(CC) $(CFLAGS) $(CPPFLAGS) -c -o $@ $<

zte-fwslot.o: fwslot_ext/zte-fwslot.c
	$(CC) $(CFLAGS) $(CPPFLAGS) -c -o $@ $<

clean:
	rm -f *.o zte-core

.PHONY: all clean
