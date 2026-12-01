# <img src="https://cdn.jsdelivr.net/gh/devicons/devicon/icons/zig/zig-original.svg" width="32" /> Advent of Code in Zig

Solutions for [Advent of Code](https://adventofcode.com/) in [Zig](https://ziglang.org/) 0.17.1 (pinned in `mise.toml`, run `mise install`).

Inspired by [SpexGuy/Zig-AoC-Template](https://github.com/SpexGuy/Zig-AoC-Template) (one executable per day, embedded input, a template for new days), with fetching like [aoc_rb](https://github.com/pacso/aoc_rb).

## Layout

```
zig/
├── build.zig
├── .env                  # AOC_COOKIE, not committed (copy .env-template)
├── template/solution.zig # template for new days
├── tools/                # zig build fetch / submit
└── src/
    ├── util.zig          # helpers shared by every day, @import("util")
    └── 2026/
        └── 01/
            ├── solution.zig
            ├── input.txt # not committed
            ├── part_1.md # not committed
            └── part_2.md # not committed
```

## Setup

Copy `.env-template` to `.env` and paste your session cookie from adventofcode.com.

## Usage

All commands run from `zig/`. `-Dyear` and `-Dday` are optional.

```sh
zig build fetch                    # today's puzzle: input, puzzle text and solution.zig
zig build fetch -Dyear=2026 -Dday=3

zig build run                      # latest day in src/
zig build run -Dday=3
zig build run -Doptimize=ReleaseFast -Dday=3   # benchmark

zig build test                     # tests of the latest day in src/
zig build test -Dday=3
zig build test-all                 # tests of every day

zig build submit                   # submit the answer of the latest day in src/
zig build submit -Doptimize=ReleaseFast -Dday=3
```

`fetch` downloads `input.txt` once, refreshes `part_N.md` every time (run it again after solving part 1 to get part 2) and only creates `solution.zig` if it doesn't exist yet.

`submit` works like aoc_rb's `aoc exec`: it submits part 2 if `part_2.md` exists and part 1 otherwise, runs the solution (`<exe> 1` or `<exe> 2` prints only that answer), asks for confirmation, and shows the verdict. A right answer to part 1 downloads the text of part 2; if you have to wait after a wrong answer, it waits and submits again.

Since inputs are embedded with `@embedFile`, a day only compiles once its `input.txt` is there: after a fresh clone, run `zig build fetch` for each day first.
