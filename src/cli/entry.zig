const std = @import("std");

const Checker = @import("../utils/checkers.zig");

// commands
// help is treated as `type` here because in the future it is interesting to create sub-helps for ztree commands
const Help = @import("commands/help.zig");
const version = @import("commands/version.zig").version;

const walk = @import("../core/walker.zig").walk;
const ProcessFlags = @import("../utils/ProcessFlags.zig");
const IoManager = @import("../utils/IoManager.zig").IoManager;

pub fn entry(io_manager: IoManager, args: *std.process.Args.Iterator, path: []const u8) !u8 {
    var path_clone: []const u8 = path;

    var process_flags: ProcessFlags = .{
        .show_all = false,
    };

    _ = args.skip(); // the executable path

    while (args.next()) |arg| {
        // -h, --help
        if (Checker.flagEquals(arg, &.{ "-h", "--help" })) {
            Help.help(io_manager.stdout) catch |err| {
                std.log.info("The command you used: < -h | --help > encountered an issue", .{});
                return err;
            };
            return 0;
        }

        // -V, --version
        // the version command is treated as '-V' in uppercase because '-v' is already reserved for the future for '--verbose'
        if (Checker.flagEquals(arg, &.{ "-V", "--version" })) {
            version(io_manager.stdout) catch |err| {
                std.log.info("The command you used: < -v| --version > encountered an issue.", .{});
                return err;
            };
            return 0;
        }

        // -a, --all
        // decide whether or not to show hidden files
        if (Checker.flagEquals(arg, &.{ "-a", "--all" })) {
            process_flags.show_all = true;
            continue;
        }

        // if it doesn't match any command or flag, assume it's the path
        path_clone = arg;
        break;
    }

    try walk(io_manager, process_flags, path_clone);
    return 0;
}

const io = std.testing.io;
const allocator = std.testing.allocator;

const expectEqual = std.testing.expectEqual;
const expectEqualStrings = std.testing.expectEqualStrings;

const TestContext = @import("../tests/TestContext.zig");

test "entry walks path and prints non-hidden files and directories" {
    var ctx: TestContext = undefined;
    ctx.init(io, allocator, std.testing.tmpDir(.{}));
    defer ctx.deinit();

    try ctx.createBasicTree();
    try ctx.createNoFlagArgs();

    const exit_code = try entry(ctx.io_manager, &ctx.args_iter.?, ctx.path.?);
    try expectEqual(@as(u8, 0), exit_code);

    var list: std.ArrayList([]const u8) = try ctx.tokenizeOutput();
    defer list.deinit(ctx.allocator);

    const expected_items = [_][]const u8{ "bar.txt", "baz.txt", "empty_dir", "foo" };
    try expectEqual(@as(usize, expected_items.len), list.items.len);
    for (expected_items, 0..) |expected_item, i| {
        try expectEqualStrings(expected_item, list.items[i]);
    }
}

test "entry prints help text with `-h` argument" {
    var ctx: TestContext = undefined;
    ctx.init(io, allocator, std.testing.tmpDir(.{}));
    defer ctx.deinit();

    try ctx.createBasicTree();
    try ctx.createArgs(&.{ "ztree".ptr, "-h".ptr });

    const exit_code = try entry(ctx.io_manager, &ctx.args_iter.?, ".");
    const expected =
        \\Usage: ztree [commands|flags]
        \\
        \\Flags:
        \\  -a, --all        show hidden files.
        \\  -h, --help       Show this help log.
        \\  -V, --version    Show ztree version.
        \\
        \\
    ;

    try expectEqual(@as(u8, 0), exit_code);
    try expectEqualStrings(expected, ctx.stdout.buffered());
}

test "entry prints help text with `--help` argument" {
    var ctx: TestContext = undefined;
    ctx.init(io, allocator, std.testing.tmpDir(.{}));
    defer ctx.deinit();

    try ctx.createBasicTree();
    try ctx.createArgs(&.{ "ztree".ptr, "--help".ptr });

    const exit_code = try entry(ctx.io_manager, &ctx.args_iter.?, ".");
    const expected =
        \\Usage: ztree [commands|flags]
        \\
        \\Flags:
        \\  -a, --all        show hidden files.
        \\  -h, --help       Show this help log.
        \\  -V, --version    Show ztree version.
        \\
        \\
    ;

    try expectEqual(@as(u8, 0), exit_code);
    try expectEqualStrings(expected, ctx.stdout.buffered());
}

test "entry prints version text with `-V` argument" {
    var ctx: TestContext = undefined;
    ctx.init(io, allocator, std.testing.tmpDir(.{}));
    defer ctx.deinit();

    try ctx.createBasicTree();
    try ctx.createArgs(&.{ "ztree".ptr, "-V".ptr });

    const exit_code = try entry(ctx.io_manager, &ctx.args_iter.?, ".");
    const expected = "ztree v0.0.1-dev\n";

    try expectEqual(@as(u8, 0), exit_code);
    try expectEqualStrings(expected, ctx.stdout.buffered());
}

test "entry prints version text with `--version` argument" {
    var ctx: TestContext = undefined;
    ctx.init(io, allocator, std.testing.tmpDir(.{}));
    defer ctx.deinit();

    try ctx.createBasicTree();
    try ctx.createArgs(&.{ "ztree".ptr, "--version".ptr });

    const exit_code = try entry(ctx.io_manager, &ctx.args_iter.?, ".");
    const expected = "ztree v0.0.1-dev\n";

    try expectEqual(@as(u8, 0), exit_code);
    try expectEqualStrings(expected, ctx.stdout.buffered());
}

test "entry prints all files and folders with `-a` argument" {
    var ctx: TestContext = undefined;
    ctx.init(io, allocator, std.testing.tmpDir(.{}));
    defer ctx.deinit();

    try ctx.createBasicTree();
    try ctx.createArgs(&.{ "ztree".ptr, "-a".ptr });

    const exit_code = try entry(ctx.io_manager, &ctx.args_iter.?, ctx.path.?);
    try expectEqual(@as(u8, 0), exit_code);

    var list: std.ArrayList([]const u8) = try ctx.tokenizeOutput();
    defer list.deinit(ctx.allocator);

    const expected_items = [_][]const u8{ ".hidden_file", "bar.txt", "baz.txt", "empty_dir", "foo" };
    try expectEqual(@as(usize, expected_items.len), list.items.len);
    for (expected_items, 0..) |expected_item, i| {
        try expectEqualStrings(expected_item, list.items[i]);
    }
}

test "entry prints all files and folders with `--all` argument" {
    var ctx: TestContext = undefined;
    ctx.init(io, allocator, std.testing.tmpDir(.{}));
    defer ctx.deinit();

    try ctx.createBasicTree();
    try ctx.createArgs(&.{ "ztree".ptr, "--all".ptr });

    const exit_code = try entry(ctx.io_manager, &ctx.args_iter.?, ctx.path.?);
    try expectEqual(@as(u8, 0), exit_code);

    var list: std.ArrayList([]const u8) = try ctx.tokenizeOutput();
    defer list.deinit(ctx.allocator);

    const expected_items = [_][]const u8{ ".hidden_file", "bar.txt", "baz.txt", "empty_dir", "foo" };
    try expectEqual(@as(usize, expected_items.len), list.items.len);
    for (expected_items, 0..) |expected_item, i| {
        try expectEqualStrings(expected_item, list.items[i]);
    }
}
