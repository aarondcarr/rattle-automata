# rattle-automata

A cellular automaton written in [Rattle](https://github.com/anthropics/rattle), with a machine-checked proof that it follows its rule. The [release](../../releases) also has a prebuilt Rattle compiler for x86-64 Linux.

**This is unofficial. It is not made, sponsored or endorsed by Anthropic.** Rattle is Copyright 2026 Anthropic PBC, under the Apache License 2.0.

## The program

[`src/main.rt`](src/main.rt) runs Wolfram's elementary cellular automata. A row is a line of cells, each on or off. Every generation, a cell looks at itself and its two neighbours, and the rule's number says what it becomes. It draws Rule 90 (the Sierpiński triangle), Rule 30 and Rule 110. [`output.txt`](output.txt) has what it prints:

```
|                                       #                                       |
|                                      # #                                      |
|                                     #   #                                     |
|                                    # # # #                                    |
|                                   #       #                                   |
|                                  # #     # #                                  |
|                                 #   #   #   #                                 |
|                                # # # # # # # #                                |
```

## What is proved

`step` computes one generation. Its contract says that the result is exactly [`specs.row`](specs/Lib.antt), the definition of a generation, for all 256 rules and a row of any length:

```rattle
#[total]
pub fn step(rule: u8, cells: &[u8]) -> Vec<u8>
    ensures { result ≡ specs.row rule cells.now (length cells.now) }
```

`#[total]` adds that it never panics and always terminates. Rattle has no run-time checks for indices, overflows or shifts, so each of those in `step` is proved as well.

The proof is small. [`proofs/Invariants.antt`](proofs/Invariants.antt) gives the loop's invariant and the number that decreases, and [`proofs/Lib.antt`](proofs/Lib.antt) has one lemma. The compiler's default tactic proves the rest. `bazel build` reported no axioms.

Swapping two numbers in `step` (`left * 2 + centre * 4` for `left * 4 + centre * 2`) makes the compiler's trial check refuse the crate.

## What isn't proved

- `main` and `draw` print, so they are `#[unconfined]` and promise nothing. The rows come from the proved `step`, but the choice of `#` and spaces doesn't.
- Rattle is a research preview with [known holes](https://github.com/anthropics/rattle/blob/main/rattle/docs/THREAT_MODEL.md). Its front end and AnTT, its proof checker, are trusted.

## Running it

[`bin/automata`](bin/automata) is the executable from the verified build, for x86-64 Linux with AVX2:

```sh
chmod +x bin/automata && ./bin/automata
```

## Building it

You need a checkout of Rattle at commit `3237c1496` with the compiler at `rattle/build/rattle`, and [Bazelisk](https://bazel.build/install/bazelisk) as `bazel`. Copy this folder to `rattle/projects/automata` in the checkout. Then, from `rattle/`:

```sh
bazel run //projects/automata:automata.dev   # a quick check of the proofs, in seconds
bazel build //projects/automata:automata     # the verdict and the executable, in a few minutes
```

## The compiler

The release has `build/rattle`, the result of Rattle's stock `bootstrap.sh` on unmodified source at commit [`3237c1496`](https://github.com/anthropics/rattle/commit/3237c1496bb7566637d2bacf51c67d8c984d4e56), on Ubuntu 26.04. It took three hours on 16 cores. Unpack it into the checkout's `rattle/build/` folder.

```
f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0  rattle
```

- **It needs** x86-64 Linux with AVX2. It also ran under Rosetta in an amd64 container on an Apple silicon Mac, where the build above took five minutes.
- **The same hash** is published by [Decryptu/rattle-prebuilt](https://github.com/Decryptu/rattle-prebuilt), built separately, so the bootstrap is reproducible across machines. Bootstrapping it yourself and comparing the hash is the way to not trust either of us.
- **It is a binary from a stranger.** Anthropic's README says Rattle isn't security audited. No theorem covers the compiler itself.
- **The licenses** of everything linked into it are in the archive's `notices/` folder, from Rattle's `bootstrap/notices.sh`. That script stopped at a crate version that crates.io has since yanked, so I ran it with one line changed to read the crate's license from Cargo's local copy.

## License

Apache License 2.0, the same as Rattle. See [LICENSE](LICENSE).
