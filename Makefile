# Builds both crates with their proofs, and runs the tests.
#
#   make RATTLE=PATH/TO/rattle/rattle
#
# RATTLE is the rattle/ folder of a checkout of anthropics/rattle, with the compiler at build/rattle.
# It needs Bazelisk as `bazel`. The crates are copied to projects/automata and projects/tinyvm
# there, as Rattle's Bazel rules only build crates of their own module.

RATTLE ?= ../rattle/rattle

test: build
	cd $(RATTLE) && bazel-bin/projects/automata/automata | diff - $(CURDIR)/output.txt
	cd $(RATTLE) && bazel-bin/projects/tinyvm/tinyvm | diff - $(CURDIR)/tinyvm/output.txt
	tests/parser/run.sh $(RATTLE)

build:
	mkdir -p $(RATTLE)/projects/automata
	cp -r BUILD.bazel src specs proofs $(RATTLE)/projects/automata/
	mkdir -p $(RATTLE)/projects/tinyvm
	cp -r tinyvm/BUILD.bazel tinyvm/src tinyvm/specs tinyvm/proofs $(RATTLE)/projects/tinyvm/
	cd $(RATTLE) && bazel build //projects/automata:automata //projects/tinyvm:tinyvm

.PHONY: test build
