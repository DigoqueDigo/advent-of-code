//! zig build submit [-Dyear=<year>] [-Dday=<day>]
//!
//! Like aoc_rb's `aoc exec`: submits part 2 if part_2.md exists, part 1 otherwise.
//! Runs the solution, asks for confirmation and posts the answer. If the answer
//! is right and it was part 1, downloads the text of part 2. If an answer was
//! given too recently, waits and tries again.

const std = @import("std");
const Io = std.Io;
const fatal = std.process.fatal;
const aoc = @import("aoc.zig");

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();

    const args = try init.minimal.args.toSlice(arena);
    const exe = args[args.len - 1];
    if (args.len < 2 or std.mem.startsWith(u8, exe, "--")) fatal("usage: submit [--year=<year>] [--day=<day>] <solution executable>", .{});
    const day = try aoc.Day.fromArgs(io, arena, args);
    defer day.dir.close(io);

    const part: u8 = if (day.exists(io, "part_2.md")) 2 else 1;
    const answer = try solve(io, arena, exe, part);

    std.debug.print("{d} day {d}, part {d}: {s}\nSubmit? [y/N] ", .{ day.year, day.day, part, answer });
    if (!try confirm(io)) return;

    var client = try aoc.Client.init(init);
    defer client.deinit();

    const url = try day.url(arena, "/answer");
    const form = try std.fmt.allocPrint(arena, "level={d}&answer={s}", .{ part, try formEncode(arena, answer) });

    while (true) {
        const html = try client.post(url, form);
        var articles = aoc.Articles{ .html = html };
        const article = articles.next() orelse fatal("unexpected response from {s}", .{url});

        var message: Io.Writer.Allocating = .init(arena);
        try aoc.htmlToMarkdown(&message.writer, article);
        const text = std.mem.trim(u8, message.written(), " \n");
        std.debug.print("{s}\n", .{text});

        if (std.mem.find(u8, text, "That's the right answer") != null) {
            if (part == 1) {
                std.debug.print("Downloading part 2:\n", .{});
                try client.fetchPuzzleText(io, day);
            }
            return;
        }
        // Wrong answers lock submissions for a while: wait it out and retry.
        const seconds = waitSeconds(text) orelse return;
        std.debug.print("Waiting {d}s to submit again...\n", .{seconds + 1});
        try io.sleep(.fromSeconds(@intCast(seconds + 1)), .awake);
    }
}

/// Runs `<exe> <part>`, which makes util.run print only that part's answer.
fn solve(io: Io, arena: std.mem.Allocator, exe: []const u8, part: u8) ![]const u8 {
    const part_arg = try std.fmt.allocPrint(arena, "{d}", .{part});
    const result = try std.process.run(arena, io, .{ .argv = &.{ exe, part_arg } });
    if (!result.term.success()) fatal("the solution failed:\n{s}", .{result.stderr});
    const answer = std.mem.trim(u8, result.stdout, " \r\n");
    if (answer.len == 0) fatal("the solution printed no answer", .{});
    return answer;
}

fn confirm(io: Io) !bool {
    var buffer: [64]u8 = undefined;
    var stdin = Io.File.stdin().reader(io, &buffer);
    const line = stdin.interface.takeDelimiter('\n') catch return false;
    const reply = std.mem.trim(u8, line orelse return false, " \r\t");
    return std.ascii.eqlIgnoreCase(reply, "y") or std.ascii.eqlIgnoreCase(reply, "yes");
}

fn formEncode(gpa: std.mem.Allocator, value: []const u8) ![]u8 {
    var out: Io.Writer.Allocating = .init(gpa);
    errdefer out.deinit();
    for (value) |c| {
        if (std.ascii.isAlphanumeric(c) or c == '-' or c == '_' or c == '.' or c == '~') {
            try out.writer.writeByte(c);
        } else {
            try out.writer.print("%{X:0>2}", .{c});
        }
    }
    return out.toOwnedSlice();
}

/// "... You have 1m 23s left to wait." -> 83
fn waitSeconds(text: []const u8) ?u64 {
    const start_marker = "You have ";
    const start = (std.mem.find(u8, text, start_marker) orelse return null) + start_marker.len;
    const end = std.mem.findPos(u8, text, start, " left to wait") orelse return null;
    var seconds: u64 = 0;
    var parts = std.mem.tokenizeScalar(u8, text[start..end], ' ');
    while (parts.next()) |amount| {
        const value = std.fmt.parseInt(u64, amount[0 .. amount.len - 1], 10) catch return null;
        seconds += value * switch (amount[amount.len - 1]) {
            'h' => std.time.s_per_hour,
            'm' => std.time.s_per_min,
            's' => @as(u64, 1),
            else => return null,
        };
    }
    return seconds;
}

test waitSeconds {
    try std.testing.expectEqual(83, waitSeconds("You gave an answer too recently. You have 1m 23s left to wait."));
    try std.testing.expectEqual(39, waitSeconds("You have 39s left to wait. [Return to Day 1]"));
    try std.testing.expectEqual(null, waitSeconds("That's not the right answer; your answer is too low."));
}

test formEncode {
    const encoded = try formEncode(std.testing.allocator, "1,2 a+b");
    defer std.testing.allocator.free(encoded);
    try std.testing.expectEqualStrings("1%2C2%20a%2Bb", encoded);
}

test "verdict article" {
    const html =
        \\<main>
        \\<article><p>That's the right answer!  You are <span class="day-success">one gold star</span> closer. <a href="/2025/day/1#part2">[Continue to Part Two]</a></p></article>
        \\</main>
    ;
    var articles = aoc.Articles{ .html = html };
    var out: Io.Writer.Allocating = .init(std.testing.allocator);
    defer out.deinit();
    try aoc.htmlToMarkdown(&out.writer, articles.next().?);
    try std.testing.expectEqualStrings(
        "That's the right answer!  You are one gold star closer. [Continue to Part Two]\n\n",
        out.written(),
    );
}
