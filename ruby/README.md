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

- Ruby 4.0.9, pinned in `mise.toml` (run `mise install`), and Bundler. The benchmarks below ran on Ruby 3.3.4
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

The following benchmarks show the execution times of each solution, all tests were executed on the same machine to provide a consistent comparison.

- **OS:** Arch Linux x86_64
- **Ruby:** 3.3.4 (2024-07-09 revision be1089c8ec)
- **CPU:** Intel Core i5-10300H (8) @ 4.50 GHz  
- **RAM:**  8 GiB DDR4 @ 2666 MHz, single module  

> **Note:** Times are measured in seconds and may vary slightly depending on system load. This benchmark is meant to give a relative idea of performance between different days and parts.

<table>
<tr>
  <th>Benchmarks 2025 (Days 1–6)</th>
  <th>Benchmarks 2025 (Days 7-12)</th>
</tr>
<tr><td>

| Day   | Part  | Time (seconds)    |
|----:  |:----: |---------------:   |
| 01    | 1     | 0.001949509       |
| 01    | 2     | 0.001954078       |
| 02    | 1     | 1.219171938       |
| 02    | 2     | 1.788692574       |
| 03    | 1     | 0.007145582       |
| 03    | 2     | 0.013183444       |
| 04    | 1     | 0.026450095       |
| 04    | 2     | 0.833295597       |
| 05    | 1     | 0.008772775       |
| 05    | 2     | 0.000102751       |
| 06    | 1     | 0.075060921       |
| 06    | 2     | 0.013302759       |

</td><td>

| Day   | Part  | Time (seconds)    |
|----:  |:----: |---------------:   |
| 07    | 1     | 0.023436648       |
| 07    | 2     | 0.013757250       |
| 08    | 1     | 0.303396815       |
| 08    | 2     | 0.024720051       |
| 09    | 1     | 0.023530296       |
| 09    | 2     | 3.530599651       |
| 10    | 1     | 0.198507486       |
| 10    | 2     | 0.087835427       |
| 11    | 1     | 0.000855921       |
| 11    | 2     | 0.001953254       |
| 12    | 1     | 0.008248848       |
| 12    | 2     | nil               |

</td></tr> </table>
