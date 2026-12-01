# Advent of Code

Solutions for [Advent of Code](https://adventofcode.com/), each year in a language of choice.

| Year | Language | Solutions |
|-----:|----------|-----------|
| 2026 | <img src="https://cdn.jsdelivr.net/gh/devicons/devicon/icons/zig/zig-original.svg" width="16" /> Zig | [`zig/src/2026`](zig/src/2026) |
| 2025 | <img src="https://cdn.jsdelivr.net/gh/devicons/devicon/icons/ruby/ruby-original.svg" width="16" /> Ruby | [`ruby/challenges/2025`](ruby/challenges/2025) |

## Layout

Each language is a self-contained project with its own toolchain, and every year gets its own folder inside it. Repeating a language in a later year only means adding a new year folder.

```
advent-of-code/
├── ruby/                                    # Ruby + aoc_rb
│   ├── challenges/
│   │   ├── shared/solution.rb
│   │   └── <year>/<day>/solution.rb
│   └── spec/<year>/<day>/solution_spec.rb
└── zig/                                     # Zig
    ├── template/solution.zig
    ├── tools/                               # fetch and submit
    └── src/
        ├── util.zig
        └── <year>/<day>/solution.zig
```

Setup and usage are in each project's README:

- [`ruby/README.md`](ruby/README.md): `cd ruby && bundle exec aoc prep`
- [`zig/README.md`](zig/README.md): `cd zig && zig build fetch`

Puzzle inputs and puzzle text are not committed, as [requested](https://adventofcode.com/about#faq_copying) by the Advent of Code author.
