const std = @import("std");

const Day = struct { year: u16, day: u8 };

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const opt_year = b.option(u16, "year", "Puzzle year (default: latest day in src/, or the current event for fetch)");
    const opt_day = b.option(u8, "day", "Puzzle day (default: latest day in src/, or today for fetch)");

    const util = b.createModule(.{
        .root_source_file = b.path("src/util.zig"),
        .target = target,
        .optimize = optimize,
    });

    // zig build fetch: input + puzzle text + solution.zig from the template.
    // Today's date is resolved by the tool when it runs, not here, so the
    // cached build configuration doesn't get stuck on the day it was made.
    const fetch = addTool(b, "fetch");
    fetch.root_module.addAnonymousImport("template", .{ .root_source_file = b.path("template/solution.zig") });
    b.step("fetch", "Download input and puzzle text, create solution.zig from template/")
        .dependOn(&runTool(b, fetch, opt_year, opt_day).step);

    // zig build run / test / submit: one day, defaulting to the latest one in src/
    const days = findDays(b);
    const run_step = b.step("run", "Run a day (-Dyear, -Dday)");
    const test_step = b.step("test", "Test a day (-Dyear, -Dday)");
    const submit_step = b.step("submit", "Submit the answer of a day (-Dyear, -Dday)");

    if (selectDay(days, opt_year, opt_day)) |day| {
        if (dayExists(b, day)) {
            const exe = addDay(b, day, target, optimize, util);
            b.installArtifact(exe);
            run_step.dependOn(&b.addRunArtifact(exe).step);
            test_step.dependOn(&b.addRunArtifact(b.addTest(.{ .root_module = exe.root_module })).step);

            const run_submit = runTool(b, addTool(b, "submit"), day.year, day.day);
            run_submit.addArtifactArg(exe);
            run_submit.stdio = .inherit; // asks for confirmation
            submit_step.dependOn(&run_submit.step);
        } else {
            const msg = b.fmt("{s} does not exist, run: zig build fetch -Dyear={d} -Dday={d}", .{ solutionPath(b, day), day.year, day.day });
            for ([_]*std.Build.Step{ run_step, test_step, submit_step }) |step| step.dependOn(&b.addFail(msg).step);
        }
    } else {
        const msg = "No solutions in src/ yet, run: zig build fetch";
        for ([_]*std.Build.Step{ run_step, test_step, submit_step }) |step| step.dependOn(&b.addFail(msg).step);
    }

    // zig build test-all: every day in src/, plus util and the tools
    const test_all = b.step("test-all", "Test every day in src/");
    test_all.dependOn(&b.addRunArtifact(b.addTest(.{ .root_module = util })).step);
    test_all.dependOn(&b.addRunArtifact(b.addTest(.{ .root_module = addTool(b, "submit").root_module })).step);
    for (days) |day| {
        const exe = addDay(b, day, target, optimize, util);
        test_all.dependOn(&b.addRunArtifact(b.addTest(.{ .name = exe.name, .root_module = exe.root_module })).step);
    }
}

/// tools/<name>.zig, built for the machine running the build.
fn addTool(b: *std.Build, name: []const u8) *std.Build.Step.Compile {
    return b.addExecutable(.{
        .name = name,
        .root_module = b.createModule(.{
            .root_source_file = b.path(b.fmt("tools/{s}.zig", .{name})),
            .target = b.graph.host,
        }),
    });
}

/// Runs a tool from this directory with `--year=<year>` and `--day=<day>` when known.
fn runTool(b: *std.Build, tool: *std.Build.Step.Compile, year: ?u16, day: ?u8) *std.Build.Step.Run {
    const run = b.addRunArtifact(tool);
    run.setCwd(b.path("."));
    if (year) |y| run.addArg(b.fmt("--year={d}", .{y}));
    if (day) |d| run.addArg(b.fmt("--day={d}", .{d}));
    run.has_side_effects = true;
    return run;
}

fn solutionPath(b: *std.Build, day: Day) []const u8 {
    return b.fmt("src/{d}/{d:0>2}/solution.zig", .{ day.year, day.day });
}

/// Each day is its own executable, so `@embedFile("input.txt")` works from its folder.
fn addDay(b: *std.Build, day: Day, target: std.Build.ResolvedTarget, optimize: std.builtin.OptimizeMode, util: *std.Build.Module) *std.Build.Step.Compile {
    return b.addExecutable(.{
        .name = b.fmt("{d}-{d:0>2}", .{ day.year, day.day }),
        .root_module = b.createModule(.{
            .root_source_file = b.path(solutionPath(b, day)),
            .target = target,
            .optimize = optimize,
            .imports = &.{.{ .name = "util", .module = util }},
        }),
    });
}

fn dayExists(b: *std.Build, day: Day) bool {
    b.root.access(b.graph.io, solutionPath(b, day), .{}) catch return false;
    return true;
}

/// -Dyear/-Dday when given, otherwise the latest day found in src/.
fn selectDay(days: []const Day, opt_year: ?u16, opt_day: ?u8) ?Day {
    const year = opt_year orelse if (days.len > 0) days[days.len - 1].year else return null;
    if (opt_day) |day| return .{ .year = year, .day = day };
    var latest: ?Day = null;
    for (days) |d| {
        if (d.year == year) latest = d;
    }
    return latest;
}

/// Finds every src/<year>/<day>/solution.zig, sorted by date.
///
/// The build configuration is cached, so every folder read here is declared
/// as a dependency: adding a year or a day makes `zig build` configure again.
fn findDays(b: *std.Build) []const Day {
    const io = b.graph.io;
    var days: std.ArrayList(Day) = .empty;

    b.dependOnDirectoryContents(b.path("src"));
    var src = b.root.openDir(io, "src", .{ .iterate = true }) catch return &.{};
    defer src.close(io);

    var years = src.iterate();
    while (years.next(io) catch null) |year_entry| {
        if (year_entry.kind != .directory) continue;
        const year = std.fmt.parseInt(u16, year_entry.name, 10) catch continue;
        b.dependOnDirectoryContents(b.path(b.fmt("src/{s}", .{year_entry.name})));

        var year_dir = src.openDir(io, year_entry.name, .{ .iterate = true }) catch continue;
        defer year_dir.close(io);

        var day_entries = year_dir.iterate();
        while (day_entries.next(io) catch null) |day_entry| {
            if (day_entry.kind != .directory) continue;
            const day = std.fmt.parseInt(u8, day_entry.name, 10) catch continue;
            b.dependOnDirectoryContents(b.path(b.fmt("src/{s}/{s}", .{ year_entry.name, day_entry.name })));
            const d: Day = .{ .year = year, .day = day };
            if (dayExists(b, d)) days.append(b.allocator, d) catch @panic("OOM");
        }
    }

    std.mem.sort(Day, days.items, {}, struct {
        fn lessThan(_: void, l: Day, r: Day) bool {
            return if (l.year != r.year) l.year < r.year else l.day < r.day;
        }
    }.lessThan);
    return days.items;
}
