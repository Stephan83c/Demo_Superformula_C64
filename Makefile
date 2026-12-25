# Demo SUPERFORMULE (C64, Kick Assembler)
KICKASS ?= $(HOME)/KickAssembler/KickAss.jar
CHARGEN ?= $(HOME)/.local/share/vice/C64/chargen-901225-01.bin
# reglages personnels (adresse de l'Ultimate...) : local.mk, non versionne
-include local.mk
ULTIMATE ?= c64-ultimate.local
SRC = $(wildcard src/*.asm)

build/superformula.prg: $(SRC) build/police.bin
	java -jar $(KICKASS) src/demo.asm -o $@ -odir ../build -vicesymbols -libdir build | tail -25
	@test -f $@

build/police.bin: tools/police.py
	@mkdir -p build
	python3 tools/police.py $(CHARGEN) build/police.bin build/police.asm

vice: build/superformula.prg
	x64sc -autostartprgmode 1 -autostart $<

# Envoie et lance la demo sur le C64 Ultimate
deploy: build/superformula.prg
	curl -sS -X POST --data-binary @$< http://$(ULTIMATE)/v1/runners:run_prg

d64: build/superformula.prg
	c1541 -format "superformula,sf" d64 build/superformula.d64 -write $< superformula

clean:
	rm -rf build
.PHONY: vice deploy d64 clean
