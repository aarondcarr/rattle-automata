# rattle-automata

Two small programs written in [Rattle](https://github.com/anthropics/rattle), each with a machine-checked proof, compiled to x86-64 Linux executables by Rattle's own backend:

- **A cellular automaton**, proved to follow its rule.
- **[A tiny computer](#a-tiny-computer)**: a language with loops, a stack machine and a compiler between them, with a proof that compiled code does what the source means.

The [release](../../releases) has a prebuilt copy of Anthropic's compiler, so you can rebuild both without the bootstrap.

This is not a new Rattle compiler. The compiler in `tinyvm` is for a toy language, and it is written in Rattle. The Rattle compiler in the release is an unmodified build of `anthropics/rattle`. It is unofficial, and not made or endorsed by Anthropic.

## Quickstart

You need x86-64 Linux with AVX2, `gcc`, `make`, [Bazelisk](https://bazel.build/install/bazelisk) as `bazel`, and a checkout of Rattle at commit `3237c1496` with the release's `rattle` at `rattle/build/rattle`.

```sh
make RATTLE=PATH/TO/rattle/rattle
```

That one command checks the proofs of both crates, builds the executables, compares their output with [`output.txt`](output.txt) and [`tinyvm/output.txt`](tinyvm/output.txt), and runs the parser cases below.

| Run | Wall-clock time |
|---|---|
| Cold: Bazel's outputs and AnTT's cache deleted first | 4 min 11 s |
| Warm: nothing changed | 5 s |
| For contrast, bootstrapping the compiler from source: Rust nightly 1.99, then AnTT, then five stages | 3 h |

- **What was timed:** the automaton alone, before `tinyvm` was added. With the libraries' proofs cached, `tinyvm` adds about 10 s.
- **Where the first two were measured:** an Apple M5 Max under emulation, in an OrbStack `linux/amd64` container (Ubuntu 24.04, 18 cores, 16 GB, Rosetta), with Bazel 9.3.1. Native x86 should be faster: a build of the same crate took 2 min 57 s on the server below, though its caches weren't cleared first.
- **Where the bootstrap was measured:** a 16-core, 32 GB AMD cloud server (Hetzner CPX62, Ubuntu 26.04), with Rattle's stock `bootstrap.sh`. Rattle's README estimates four to six hours on 12 cores.
- **What the cold run spends its time on:** almost all of it checks the proofs of Rattle's `core` and `std`, which every crate does once.

## The automaton: what is proved

[`src/main.rt`](src/main.rt) runs Wolfram's elementary cellular automata, and draws Rule 90, Rule 30 and Rule 110. `step` computes one generation. Its contract says that the result is exactly [`specs.row`](specs/Lib.antt), for all 256 rules and a row of any length:

```rattle
#[total]
pub fn step(rule: u8, cells: &[u8]) -> Vec<u8>
    ensures { result ≡ specs.row rule cells.now (length cells.now) }
```

`#[total]` adds that it never panics and always terminates. Rattle has no run-time checks for indices, overflows or shifts, so each of those in `step` is proved too. The handwritten proof is a loop invariant, a decreasing measure and one lemma ([`proofs/`](proofs)); the compiler's default tactic does the rest. The build reported no axioms.

## A tiny computer

[`tinyvm/`](tinyvm) has four parts, all in [`src/main.rt`](tinyvm/src/main.rt):

- **A language:** 64-bit wrapping arithmetic, numbered variables, `if`, assignment and `while`.
- **A stack machine:** seven instructions. Forward jumps skip `n` instructions, and one backward jump goes back `n`. Each backward jump costs one unit of fuel, so the machine always stops.
- **A compiler** from the language to the machine's code.
- **A direct interpreter**, to compare with.

```
factorial with n = 20
  direct:  finished, result 2432902008176640000
  machine: finished, result 2432902008176640000
a loop that never ends with n = 0
  direct:  out of fuel
  machine: out of fuel
```

The theorem is `agrees` in [`proofs/Lib.antt`](tinyvm/proofs/Lib.antt), and the contract of `execute` states it about the code:

```rattle
#[total]
pub fn execute(program: &Stmt, vars: &mut Vec<u64>, fuel: usize) -> Ending
    ensures means {
        (depth : ℕ) → specs.Agrees (specs.exec depth program.now vars.old) fuel (specs.ending_of result vars.new)
    }
```

In words: if a program ends with some variables, then the machine, on the compiled code and with at least as much fuel as the program has loop rounds, finishes with the same variables. If the program breaks, by using a variable that isn't there, the machine crashes. [`specs/Lib.antt`](tinyvm/specs/Lib.antt) defines what a program means (`exec`) and what the machine does (`machine`).

To test the proofs, 17 bugs were planted, one at a time: in each instruction, in the fuel count, in the compiler's jumps and in the interpreter. The compiler's trial check refused every one.

What it doesn't show:

- **The theorem runs one way.** It says nothing about a program that never ends, and it doesn't rule out a wrong "finished" when the fuel is less than the loop rounds. The "out of fuel" above is observed, not proved.
- **The interpreter's depth and the machine's fuel are separate budgets.**
- **The interpreter recurses** once per loop round, so a long loop can run it out of stack. A proved Rattle program can still abort that way, or by running out of memory.
- **It is a toy.** The language has no functions, no memory beyond its variables, and no input or output.

## Parser cases from anthropics/rattle#53

Modestas Valauskas reported [three snippets](https://github.com/anthropics/rattle/issues/53) that Rattle's parser rejects, each beside a near-identical one that it accepts. [`tests/parser/`](tests/parser) runs all of them through the compiler in the release. All three reproduce.

| Case | Compiler at `3237c1496` | Its control |
|---|---|---|
| A hint before a `char` pattern in a `match` arm ([`arm_hint_char.rt`](tests/parser/arm_hint_char.rt)) | Rejected: `expected a pattern` | The same hint before `1 =>` is accepted |
| A lone supertrait named `spec` ([`supertrait_spec.rt`](tests/parser/supertrait_spec.rt)) | Rejected: ``expected `{` `` | `spec + Copy` is accepted |
| A `for` target clause after `impl Trait` ([`for_after_impl.rt`](tests/parser/for_after_impl.rt)) | Rejected: `expected another token` | `for` after `u8`, and `ensures` after `impl Copy`, are accepted |

These are upstream's bugs, and nothing here fixes them. [`expected.txt`](tests/parser/expected.txt) records today's behavior, so the suite passes while the cases are still rejected and fails when a compiler starts to accept one. Two details differ from the issue's text:

- **The first case** only shows up in a step that parses function bodies (`mir`). The `interface` step accepts the file.
- **The second control** uses `Copy`, since Rattle refuses `Sized` after parsing. The third case uses `asm fn`, the only kind of function that may have a `for` clause.

## Scope and caveats

**Works today**

- The automaton's `step` and the tiny computer's `execute` are proved against their specifications, and the proofs are checked on every build.
- Swapping two numbers in `step` makes the compiler's trial check refuse the crate.
- The compiler's SHA-256 matches [Decryptu/rattle-prebuilt](https://github.com/Decryptu/rattle-prebuilt)'s, which was built separately. So the bootstrap is reproducible across machines.
- The compiler runs under Rosetta on Apple silicon, in an amd64 container.

**Doesn't, or isn't proved**

- `main` and `draw` print, so they are `#[unconfined]` and promise nothing. The choice of `#` and spaces is unproved.
- There is no work on the Rattle compiler here: no new parser, backend or target. The output is x86-64 Linux only, as upstream's is.
- The build isn't standalone. Each crate has to be copied into a Rattle checkout, since Rattle's Bazel rules only build crates of their own module. The `Makefile` does that.
- Rattle is an unmaintained research preview with [known holes](https://github.com/anthropics/rattle/blob/main/rattle/docs/THREAT_MODEL.md). Its front end and AnTT, its proof checker, are trusted, and no theorem covers the `rattle` executable.
- The prebuilt compiler is a binary from a stranger. To not trust it, bootstrap your own and compare the hash.

## The compiler in the release

```
f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0  rattle
```

It is the output of Rattle's stock `bootstrap.sh` on unmodified source at commit [`3237c1496`](https://github.com/anthropics/rattle/commit/3237c1496bb7566637d2bacf51c67d8c984d4e56). Unpack the archive into `rattle/build/` of a checkout. Its `notices/` folder has the licenses of everything linked into it, from Rattle's `bootstrap/notices.sh`. That script stopped at a crate version that crates.io has since yanked, so I ran it with one line changed to read that crate's license from Cargo's local copy.

## License

Apache License 2.0, the same as Rattle. See [LICENSE](LICENSE).
