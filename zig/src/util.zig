//! Helpers shared by every day, imported as `@import("util")`.

const std = @import("std");

/// Runs both parts on the input, printing each answer and how long it took.
///
/// Answers can be integers or strings; strings returned as `[]u8` are
/// assumed to be allocated with `gpa` and are freed here.
pub fn run(init: std.process.Init, input: []const u8, comptime part1: anytype, comptime part2: anytype) !void {
    var buffer: [1024]u8 = undefined;
    var stdout: std.Io.File.Writer = .init(.stdout(), init.io, &buffer);
    const out = &stdout.interface;

    try runPart(init, out, 1, part1, input);
    try runPart(init, out, 2, part2, input);
    try out.flush();
}

fn runPart(init: std.process.Init, out: *std.Io.Writer, part: u8, comptime solve: anytype, input: []const u8) !void {
    const start = std.Io.Timestamp.now(init.io, .awake);
    const answer = try solve(init.gpa, input);
    const elapsed = start.untilNow(init.io, .awake);

    const T = @TypeOf(answer);
    defer if (T == []u8) init.gpa.free(answer);
    const fmt = if (T == []u8 or T == []const u8) "{s}" else "{d}";

    try out.print("Part {d}: " ++ fmt ++ "  ({f})\n", .{ part, answer, elapsed });
}

/// Iterates over the non-empty lines of the input.
/// For inputs split into blocks by blank lines, use `std.mem.splitSequence(u8, input, "\n\n")`.
pub fn lines(input: []const u8) std.mem.TokenIterator(u8, .scalar) {
    return std.mem.tokenizeScalar(u8, input, '\n');
}

test lines {
    var it = lines("a\nb\n\nc\n");
    try std.testing.expectEqualStrings("a", it.next().?);
    try std.testing.expectEqualStrings("b", it.next().?);
    try std.testing.expectEqualStrings("c", it.next().?);
    try std.testing.expectEqual(null, it.next());
}
