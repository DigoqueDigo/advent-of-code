//! Advent of Code {{year}}, day {{day}}: https://adventofcode.com/{{year}}/day/{{day}}
//! Puzzle text in part_1.md / part_2.md. `zig build submit` sends the answer
//! (part 2 once part_2.md exists) and downloads part 2 after a right part 1.

const std = @import("std");
const util = @import("util");
const Allocator = std.mem.Allocator;

const data = @embedFile("input.txt");

pub fn main(init: std.process.Init) !void {
    try util.run(init, data, part1, part2);
}

fn part1(gpa: Allocator, input: []const u8) !u64 {
    _ = gpa;
    var lines = util.lines(input);
    while (lines.next()) |line| {
        _ = line;
    }
    return 0;
}

fn part2(gpa: Allocator, input: []const u8) !u64 {
    _ = gpa;
    _ = input;
    return 0;
}

// TODO: paste the example from part_1.md and its expected answers.
const example =
    \\
;

test "part 1" {
    try std.testing.expectEqual(0, try part1(std.testing.allocator, example));
    // Once solved, lock in your answer so refactors can't break it:
    // try std.testing.expectEqual(0, try part1(std.testing.allocator, data));
}

test "part 2" {
    try std.testing.expectEqual(0, try part2(std.testing.allocator, example));
    // try std.testing.expectEqual(0, try part2(std.testing.allocator, data));
}

// Useful std types and functions
const List = std.ArrayList;
const Map = std.AutoHashMap;
const StrMap = std.StringHashMap;
const BitSet = std.DynamicBitSet;

const tokenizeAny = std.mem.tokenizeAny;
const tokenizeSeq = std.mem.tokenizeSequence;
const tokenizeSca = std.mem.tokenizeScalar;
const splitAny = std.mem.splitAny;
const splitSeq = std.mem.splitSequence;
const splitSca = std.mem.splitScalar;
const find = std.mem.find;
const findScalar = std.mem.findScalar;
const findAny = std.mem.findAny;
const findLast = std.mem.findLast;
const findScalarLast = std.mem.findScalarLast;
const trim = std.mem.trim;
const sliceMin = std.mem.min;
const sliceMax = std.mem.max;

const parseInt = std.fmt.parseInt;
const parseFloat = std.fmt.parseFloat;

const print = std.debug.print;
const assert = std.debug.assert;

const sort = std.mem.sort;
const asc = std.sort.asc;
const desc = std.sort.desc;
