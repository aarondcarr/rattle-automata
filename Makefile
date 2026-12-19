# Builds the crate with its proofs, and runs the tests.
#
#   make RATTLE=PATH/TO/rattle/rattle
#
# RATTLE is the rattle/ folder of a checkout of anthropics/rattle, with the compiler at build/rattle.
# It needs Bazelisk as `bazel`. The crate is copied to projects/automata there, as Rattle's
# Bazel rules only build crates of their own module.

RATTLE ?= ../rattle/rattle

test: build
	cd $(RATTLE) && bazel-bin/projects/automata/automata | diff - $(CURDIR)/output.txt
	tests/parser/run.sh $(RATTLE)

build:
	mkdir -p $(RATTLE)/projects/automata
	cp -r BUILD.bazel src specs proofs $(RATTLE)/projects/automata/
	cd $(RATTLE) && bazel build //projects/automata:automata

.PHONY: test build
