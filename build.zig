const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const opts = b.addOptions();
    opts.addOption([]const u8, "ztree_version", "0.1.0-dev");


    const opts_mod = opts.createModule();

    const mod = b.addModule("ztree", .{
        .root_source_file = b.path("src/cli/entry.zig"),
        .target = target,
        .imports = &.{
            .{ .name = "build_options", .module = opts_mod },
        },
    });

    const exe = b.addExecutable(.{
        .name = "ztree",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "ztree", .module = mod },
                .{ .name = "build_options", .module = opts_mod },
            },
        }),
    });

    b.installArtifact(exe);

    const run_step = b.step("run", "Run the app");
    const run_cmd = b.addRunArtifact(exe);
    run_step.dependOn(&run_cmd.step);
    run_cmd.step.dependOn(b.getInstallStep());

    if (b.args) |args| {
        run_cmd.addArgs(args);
    }
}
