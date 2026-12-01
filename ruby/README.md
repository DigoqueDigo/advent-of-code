# <img src="https://cdn.jsdelivr.net/gh/devicons/devicon/icons/ruby/ruby-original.svg" width="32" /> Advent of Code in Ruby

Solutions for [Advent of Code](https://adventofcode.com/) in [Ruby](https://docs.ruby-lang.org/en/master/index.html), using [aoc_rb](https://github.com/pacso/aoc_rb) to fetch puzzles, run solutions and submit answers.

## Layout

```
ruby/
├── Gemfile
├── mise.toml                # Ruby version
├── .env                     # AOC_COOKIE, not committed (copy .env-template)
├── challenges/
│   ├── shared/solution.rb   # base class of every solution
│   └── 2025/
│       └── 01/
│           ├── solution.rb
│           ├── input.txt    # not committed
│           ├── part_1.md    # not committed
│           └── part_2.md    # not committed
└── spec/
    └── 2025/
        └── 01/solution_spec.rb
```

## Setup

Requirements:

- Ruby 4.0.9, pinned in `mise.toml` (run `mise install`), and Bundler
- [GLPK](https://www.gnu.org/software/glpk/), only for 2025 day 10 part 2 (`sudo pacman -S glpk` on Arch Linux)

```sh
cd ruby
bundle install
cp .env-template .env
```

Then paste your session cookie into `.env` as `AOC_COOKIE=...`. To get it, log in to [adventofcode.com](https://adventofcode.com), open the browser's developer tools and copy the value of the `session` cookie (Application/Storage → Cookies).

## Usage

All commands run from `ruby/`. Without `-y` and `-d` they use today's date.

```sh
bundle exec aoc prep -y 2025 -d 1     # download input.txt and part_1.md, create solution.rb and its spec
bundle exec aoc output -y 2025 -d 1   # run both parts and show the answers and times
bundle exec aoc exec -y 2025 -d 1     # run the current part and offer to submit it
bundle exec aoc spec -y 2025 -d 1     # run the day's specs
bundle exec aoc spec --all            # run every spec
bundle exec aoc help                  # list every command
```

`exec` runs part 2 if `part_2.md` exists, part 1 otherwise. After a right answer to part 1 it downloads `part_2.md`.

### Writing a solution

Each day is a class (`Year2025::Day01`) that inherits from `challenges/shared/solution.rb` and implements `part_1` and `part_2`:

- `data` returns the input as an array of lines, or a single string for one-line inputs
- override `process_input(line)` to parse each line, and `process_dataset(set)` to transform the whole array
- `@input` holds the raw input

Use the examples from `part_1.md` in the spec, and once a part is solved, add a test for your answer so refactors can't break it.

## Benchmarks

Time each solution takes to parse the input and compute the answer, as reported by `bundle exec aoc output` (one run per day, all on the same machine).

| | |
|---|---|
| **OS** | EndeavourOS x86_64, Linux 6.18.65-1-lts |
| **Ruby** | 4.0.9 (2026-10-23 revision 3e93b23afc) +PRISM |
| **CPU** | Intel Core i5-10300H (8) @ 4.50 GHz |
| **RAM** | 8 GiB DDR4 @ 2666 MHz, single module |

### 2025

| Day | Part 1 | Part 2 | Total |
|:---:|-------:|-------:|------:|
| [01](https://adventofcode.com/2025/day/1) | 🟢 2.19 ms | 🟢 1.54 ms | 3.74 ms |
| [02](https://adventofcode.com/2025/day/2) | 🔴 1.29 s | 🔴 2.01 s | 3.31 s |
| [03](https://adventofcode.com/2025/day/3) | 🟢 10.17 ms | 🟢 15.84 ms | 26.00 ms |
| [04](https://adventofcode.com/2025/day/4) | 🟢 31.74 ms | 🟡 898.64 ms | 930.38 ms |
| [05](https://adventofcode.com/2025/day/5) | 🟢 9.46 ms | 🟢 71 µs | 9.54 ms |
| [06](https://adventofcode.com/2025/day/6) | 🟢 79.09 ms | 🟢 11.13 ms | 90.21 ms |
| [07](https://adventofcode.com/2025/day/7) | 🟢 15.58 ms | 🟢 11.15 ms | 26.73 ms |
| [08](https://adventofcode.com/2025/day/8) | 🟡 336.59 ms | 🟢 21.45 ms | 358.04 ms |
| [09](https://adventofcode.com/2025/day/9) | 🟢 35.62 ms | 🔴 3.44 s | 3.48 s |
| [10](https://adventofcode.com/2025/day/10) | 🟡 220.05 ms | 🟡 114.99 ms | 335.03 ms |
| [11](https://adventofcode.com/2025/day/11) | 🟢 2.63 ms | 🟢 3.95 ms | 6.59 ms |
| [12](https://adventofcode.com/2025/day/12) | 🟢 4.94 ms | — | 4.94 ms |
| **All** | **2.04 s** | **6.53 s** | **8.57 s** |

🟢 under 100 ms · 🟡 under 1 s · 🔴 1 s or more · Day 12 has no part 2 puzzle

> [!NOTE]
> Times vary with system load, so read them as a comparison between days and parts rather than exact values.
