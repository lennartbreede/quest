const std = @import("std");
const must_not_compile = @import("test/must_not_compile.zig");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const quest = b.addModule("quest", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = optimize,
    });

    const demo = b.addExecutable(.{
        .name = "quest-demo",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{.{ .name = "quest", .module = quest }},
        }),
    });
    b.installArtifact(demo);

    const run_step = b.step("run", "Run the demo");
    run_step.dependOn(&b.addRunArtifact(demo).step);

    const test_step = b.step("test", "Run unit tests and check that forbidden code does not compile");
    const unit_tests = b.addTest(.{ .root_module = quest });
    test_step.dependOn(&b.addRunArtifact(unit_tests).step);

    // The demo has no tests, but it must at least compile.
    test_step.dependOn(&demo.step);

    // Each snippet becomes its own compilation. The step succeeds only if the
    // compiler rejects the snippet with the expected message.
    const sources = b.addWriteFiles();
    for (must_not_compile.cases) |case| {
        const snippet = b.addObject(.{
            .name = case.name,
            .root_module = b.createModule(.{
                .root_source_file = sources.add(
                    b.fmt("{s}.zig", .{case.name}),
                    b.fmt(must_not_compile.template, .{case.body}),
                ),
                .target = target,
                .optimize = optimize,
                .imports = &.{.{ .name = "quest", .module = quest }},
            }),
        });
        if (case.expected_error) |message| snippet.expect_errors = .{ .contains = message };
        test_step.dependOn(&snippet.step);
    }
}
