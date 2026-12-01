//! zig build fetch [-Dyear=<year>] [-Dday=<day>]
//!
//! Like aoc_rb's `aoc prep`, for src/<year>/<day>/:
//!   input.txt     downloaded once
//!   part_N.md     puzzle text, refreshed every run (part 2 shows up after solving part 1)
//!   solution.zig  created from template/solution.zig if missing

const std = @import("std");
const aoc = @import("aoc.zig");

const template = @embedFile("template");

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();

    const day = try aoc.Day.fromArgs(io, arena, try init.minimal.args.toSlice(arena));
    defer day.dir.close(io);
    var client = try aoc.Client.init(init);
    defer client.deinit();

    std.debug.print("Advent of Code {d}, day {d} -> {s}/\n", .{ day.year, day.day, day.path });

    if (day.exists(io, "input.txt")) {
        std.debug.print("  input.txt already exists, skipping\n", .{});
    } else {
        const input = try client.get(try day.url(arena, "/input"));
        try day.dir.writeFile(io, .{ .sub_path = "input.txt", .data = input });
        std.debug.print("  input.txt\n", .{});
    }

    try client.fetchPuzzleText(io, day);

    if (day.exists(io, "solution.zig")) {
        std.debug.print("  solution.zig already exists, skipping\n", .{});
    } else {
        const year_str = try std.fmt.allocPrint(arena, "{d}", .{day.year});
        const day_str = try std.fmt.allocPrint(arena, "{d}", .{day.day});
        const with_year = try std.mem.replaceOwned(u8, arena, template, "{{year}}", year_str);
        const solution = try std.mem.replaceOwned(u8, arena, with_year, "{{day}}", day_str);
        try day.dir.writeFile(io, .{ .sub_path = "solution.zig", .data = solution });
        std.debug.print("  solution.zig (from template/solution.zig)\n", .{});
    }
}
