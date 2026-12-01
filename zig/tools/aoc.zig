//! Shared by `zig build fetch` and `zig build submit`: the adventofcode.com
//! client, the .env file and the puzzle text in Markdown.
//!
//! Needs AOC_COOKIE (your adventofcode.com session cookie) in the environment or in .env.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Io = std.Io;
const fatal = std.process.fatal;

const default_user_agent = "advent-of-code-zig";

/// A puzzle and its folder, src/<year>/<day>/.
pub const Day = struct {
    year: u16,
    day: u8,
    path: []const u8,
    dir: Io.Dir,

    /// Reads `--year=<year>` and `--day=<day>` from the command line, defaulting
    /// to today's puzzle, and opens src/<year>/<day>/ (creating it if needed).
    pub fn fromArgs(io: Io, arena: Allocator, args: []const []const u8) !Day {
        const today = adventToday(io);
        var year = today.year;
        var opt_day = today.day;
        for (args[1..]) |arg| {
            if (std.mem.cutPrefix(u8, arg, "--year=")) |value| {
                year = std.fmt.parseInt(u16, value, 10) catch fatal("invalid year: {s}", .{value});
            } else if (std.mem.cutPrefix(u8, arg, "--day=")) |value| {
                opt_day = std.fmt.parseInt(u8, value, 10) catch fatal("invalid day: {s}", .{value});
            }
        }
        const day = opt_day orelse fatal("Advent of Code is not running today, pass -Dyear=<year> -Dday=<day>", .{});
        if (day < 1 or day > 25) fatal("invalid day: {d}", .{day});

        const path = try std.fmt.allocPrint(arena, "src/{d}/{d:0>2}", .{ year, day });
        try Io.Dir.cwd().createDirPath(io, path);
        const dir = try Io.Dir.cwd().openDir(io, path, .{});
        return .{ .year = year, .day = day, .path = path, .dir = dir };
    }

    pub fn exists(d: Day, io: Io, name: []const u8) bool {
        d.dir.access(io, name, .{}) catch return false;
        return true;
    }

    pub fn url(d: Day, arena: Allocator, suffix: []const u8) ![]const u8 {
        return std.fmt.allocPrint(arena, "https://adventofcode.com/{d}/day/{d}{s}", .{ d.year, d.day, suffix });
    }
};

/// Puzzles unlock at midnight EST (UTC-5). Outside December there is no "today".
fn adventToday(io: Io) struct { year: u16, day: ?u8 } {
    const now = Io.Clock.real.now(io).toSeconds();
    const est: u64 = @intCast(now - 5 * std.time.s_per_hour);
    const date = (std.time.epoch.EpochSeconds{ .secs = est }).getEpochDay().calculateYearDay();
    const month_day = date.calculateMonthDay();
    if (month_day.month != .dec) return .{ .year = date.year - 1, .day = null };
    const day = month_day.day_index + 1;
    return .{ .year = date.year, .day = if (day <= 25) day else null };
}

pub const Client = struct {
    http: std.http.Client,
    arena: Allocator,
    cookie: []const u8,
    user_agent: []const u8,

    pub fn init(process: std.process.Init) !Client {
        const arena = process.arena.allocator();
        const env = try loadEnv(process.io, arena, process.environ_map);
        const cookie = env.get("AOC_COOKIE") orelse
            fatal("AOC_COOKIE is not set: copy .env-template to .env and paste your adventofcode.com session cookie", .{});
        return .{
            .http = .{ .allocator = arena, .io = process.io },
            .arena = arena,
            .cookie = try std.fmt.allocPrint(arena, "session={s}", .{cookie}),
            .user_agent = env.get("AOC_USER_AGENT") orelse default_user_agent,
        };
    }

    pub fn deinit(c: *Client) void {
        c.http.deinit();
    }

    pub fn get(c: *Client, url: []const u8) ![]u8 {
        return c.request(url, null);
    }

    /// POSTs an `application/x-www-form-urlencoded` body.
    pub fn post(c: *Client, url: []const u8, form: []const u8) ![]u8 {
        return c.request(url, form);
    }

    fn request(c: *Client, url: []const u8, form: ?[]const u8) ![]u8 {
        var body: Io.Writer.Allocating = .init(c.arena);
        const result = try c.http.fetch(.{
            .location = .{ .url = url },
            .method = if (form != null) .POST else .GET,
            .payload = form,
            .response_writer = &body.writer,
            // Without a valid session some pages redirect: report it instead of following.
            .redirect_behavior = .unhandled,
            .headers = .{
                .user_agent = .{ .override = c.user_agent },
                .content_type = if (form != null) .{ .override = "application/x-www-form-urlencoded" } else .default,
            },
            // Not `privileged_headers`: std.http.Client (0.17.1) never writes those
            // to the request. Redirects aren't followed, so the cookie can't leak.
            .extra_headers = &.{.{ .name = "cookie", .value = c.cookie }},
        });
        switch (result.status) {
            .ok => return body.written(),
            .not_found => fatal("{s}: not available yet (puzzles unlock at midnight EST)", .{url}),
            .bad_request, .internal_server_error, .found, .see_other, .moved_permanently, .temporary_redirect => fatal("{s}: {d}, check that AOC_COOKIE is valid and not expired", .{ url, @backingInt(result.status) }),
            else => fatal("{s}: unexpected HTTP status {d}", .{ url, @backingInt(result.status) }),
        }
    }

    /// Saves each part of the puzzle text as part_N.md in the day's folder.
    pub fn fetchPuzzleText(c: *Client, io: Io, day: Day) !void {
        const url = try day.url(c.arena, "");
        var articles = Articles{ .html = try c.get(url), .open = "<article class=\"day-desc\">" };
        var part: u8 = 0;
        while (articles.next()) |article| {
            part += 1;
            var md: Io.Writer.Allocating = .init(c.arena);
            try htmlToMarkdown(&md.writer, article);
            const name = try std.fmt.allocPrint(c.arena, "part_{d}.md", .{part});
            try day.dir.writeFile(io, .{ .sub_path = name, .data = md.written() });
            std.debug.print("  {s}\n", .{name});
        }
        if (part == 0) fatal("no puzzle text found in {s}", .{url});
    }
};

/// Environment variables, falling back to KEY=value lines from .env.
fn loadEnv(io: Io, arena: Allocator, environ: *std.process.Environ.Map) !std.StringHashMapUnmanaged([]const u8) {
    var env: std.StringHashMapUnmanaged([]const u8) = .empty;
    if (Io.Dir.cwd().readFileAlloc(io, ".env", arena, .limited(64 * 1024))) |contents| {
        var it = std.mem.tokenizeAny(u8, contents, "\r\n");
        while (it.next()) |line| {
            const eq = std.mem.findScalar(u8, line, '=') orelse continue;
            const key = std.mem.trim(u8, line[0..eq], " \t");
            const value = std.mem.trim(u8, line[eq + 1 ..], " \t\"'");
            if (key.len == 0 or key[0] == '#' or value.len == 0) continue;
            try env.put(arena, key, value);
        }
    } else |err| switch (err) {
        error.FileNotFound => {},
        else => return err,
    }
    for ([_][]const u8{ "AOC_COOKIE", "AOC_USER_AGENT" }) |key| {
        if (environ.get(key)) |value| try env.put(arena, key, value);
    }
    return env;
}

/// Iterates over the contents of the `<article>` blocks of a page: one per part
/// on a puzzle page (`<article class="day-desc">`), one with the verdict after
/// submitting an answer (`<article>`).
pub const Articles = struct {
    html: []const u8,
    open: []const u8 = "<article>",
    pos: usize = 0,

    const close = "</article>";

    pub fn next(it: *Articles) ?[]const u8 {
        const start = std.mem.findPos(u8, it.html, it.pos, it.open) orelse return null;
        const body = start + it.open.len;
        const end = std.mem.findPos(u8, it.html, body, close) orelse return null;
        it.pos = end + close.len;
        return it.html[body..end];
    }
};

/// Converts the small subset of HTML used in puzzle descriptions to Markdown.
pub fn htmlToMarkdown(w: *Io.Writer, html: []const u8) !void {
    var md: Markdown = .{ .w = w };
    var in_code = false;
    var i: usize = 0;
    while (i < html.len) {
        if (html[i] != '<') {
            const end = std.mem.findScalarPos(u8, html, i, '<') orelse html.len;
            try md.text(html[i..end]);
            i = end;
            continue;
        }

        const end = std.mem.findScalarPos(u8, html, i, '>') orelse break;
        const tag = html[i + 1 .. end];
        i = end + 1;

        const closing = tag.len > 0 and tag[0] == '/';
        const name_start: usize = if (closing) 1 else 0;
        const name_end = std.mem.findAnyPos(u8, tag, name_start, " /") orelse tag.len;
        const name = tag[name_start..name_end];

        if (eql(name, "h2")) {
            try md.write(if (closing) "\n\n" else "## ");
        } else if (eql(name, "p")) {
            if (closing) try md.write("\n\n");
        } else if (eql(name, "ul")) {
            if (closing) try md.write("\n");
        } else if (eql(name, "li")) {
            try md.write(if (closing) "\n" else "- ");
        } else if (eql(name, "pre")) {
            if (closing) {
                md.in_pre = false;
                try md.write("```\n\n");
            } else {
                try md.write("```\n");
                md.in_pre = true;
            }
        } else if (eql(name, "code")) {
            in_code = !closing;
            if (!md.in_pre) try md.write("`");
        } else if (eql(name, "em")) {
            if (!md.in_pre and !in_code) try md.write("**");
        }
        // Other tags (a, span, ...) are dropped, keeping their text.
    }
}

/// Writes Markdown, decoding HTML entities and keeping at most one blank line
/// in a row outside code blocks (the page source has newlines between tags).
const Markdown = struct {
    w: *Io.Writer,
    in_pre: bool = false,
    newlines: u8 = 2,

    const entities = [_]struct { []const u8, u8 }{
        .{ "&lt;", '<' }, .{ "&gt;", '>' }, .{ "&amp;", '&' }, .{ "&quot;", '"' }, .{ "&#39;", '\'' }, .{ "&apos;", '\'' },
    };

    fn text(md: *Markdown, s: []const u8) !void {
        var i: usize = 0;
        outer: while (i < s.len) {
            if (s[i] == '&') {
                for (entities) |entity| {
                    if (std.mem.startsWith(u8, s[i..], entity[0])) {
                        try md.byte(entity[1]);
                        i += entity[0].len;
                        continue :outer;
                    }
                }
            }
            try md.byte(s[i]);
            i += 1;
        }
    }

    fn write(md: *Markdown, s: []const u8) !void {
        for (s) |c| try md.byte(c);
    }

    fn byte(md: *Markdown, c: u8) !void {
        if (c == '\n') {
            if (!md.in_pre and md.newlines >= 2) return;
            md.newlines += 1;
        } else {
            md.newlines = 0;
        }
        try md.w.writeByte(c);
    }
};

fn eql(a: []const u8, b: []const u8) bool {
    return std.mem.eql(u8, a, b);
}

test htmlToMarkdown {
    const html =
        \\<h2>--- Day 1: Test ---</h2><p>Find the <em>sum</em> of <code>1 &lt; 2</code>:</p>
        \\<pre><code>1
        \\<em>2</em>
        \\</code></pre>
        \\<ul>
        \\<li><code><em>x</em></code> and <a href="/x">link</a></li>
        \\</ul>
        \\
    ;
    var out: Io.Writer.Allocating = .init(std.testing.allocator);
    defer out.deinit();
    try htmlToMarkdown(&out.writer, html);
    try std.testing.expectEqualStrings(
        \\## --- Day 1: Test ---
        \\
        \\Find the **sum** of `1 < 2`:
        \\
        \\```
        \\1
        \\2
        \\```
        \\
        \\- `x` and link
        \\
        \\
    , out.written());
}
