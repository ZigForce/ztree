const std = @import("std");
const IoManger = @import("../utils/IoManager.zig");

pub const WalkerError = error{
    Handled,
};

pub fn walk(io_manager: IoManger, process_flag: anytype, path: []const u8) !void {
    // always a good idea to separate the handler from the dir.
    var cwd = std.Io.Dir.cwd();
    var dir = cwd.openDir(io_manager.io, path, .{ .iterate = true }) catch |err| switch (err) {
        error.FileNotFound => {
            try io_manager.stderr.print("ztree: '{s}': no such file or directory\n", .{path});
            return WalkerError.Handled;
        },
        error.NotDir => {
            try io_manager.stderr.print("ztree: '{s}': this is not a directory\n", .{path});
            return WalkerError.Handled;
        },
        error.AccessDenied => {
            try io_manager.stderr.print("ztree: '{s}': unable to acces the directory\n", .{path});
            return WalkerError.Handled;
        },
        error.PermissionDenied => {
            try io_manager.stderr.print("ztree: '{s}': you do not have permissions to acces the directory\n", .{path});
            return WalkerError.Handled;
        },
        else => return err,
    };
    defer dir.close(io_manager.io);

    var iter = dir.iterate();

    while (try iter.next(io_manager.io)) |entry| {
        if (process_flag.show_all) {
            try io_manager.stdout.print("{s}\n", .{entry.name});
        } else {
            if (std.mem.startsWith(u8, entry.name, ".")) continue;
            try io_manager.stdout.print("{s}\n", .{entry.name});
        }

        if (entry.kind == .directory) {
            // assemble the child path and descend
            var buf: [std.fs.max_path_bytes]u8 = undefined;
            const child_path = try std.fmt.bufPrint(&buf, "{s}/{s}", .{ path, entry.name });
            walk(io_manager, process_flag, child_path) catch |err| {
                std.log.info("There was an issue trying to walk the directory.", .{});
                return err;
            };
        }
    }
}

const io = std.testing.io;
const allocator = std.testing.allocator;
const fmt = std.fmt;

const expectEqual = std.testing.expectEqual;
const expectError = std.testing.expectError;
const expectEqualStrings = std.testing.expectEqualStrings;
const tmpDir = std.testing.tmpDir;

const TestContext = @import("../tests/TestContext.zig");

test "walk recursively prints directory entries, descending into subdirectories" {
    var ctx: TestContext = undefined;
    ctx.init(io, allocator, tmpDir(.{}));
    defer ctx.deinit();

    try ctx.createBasicTree();

    try walk(ctx.io_manager, .{ .show_all = false }, ctx.path.?);

    var list = try ctx.tokenizeOutput();
    defer list.deinit(ctx.allocator);

    const expected_items = [_][]const u8{ "bar.txt", "baz.txt", "empty_dir", "foo" };
    try expectEqual(@as(usize, expected_items.len), list.items.len);
    for (expected_items, 0..) |expected_item, i| {
        try expectEqualStrings(expected_item, list.items[i]);
    }
}

test "walk prints hidden files when `show_all` is true" {
    var ctx: TestContext = undefined;
    ctx.init(io, allocator, tmpDir(.{}));
    defer ctx.deinit();

    try ctx.createBasicTree();

    try walk(ctx.io_manager, .{ .show_all = true }, ctx.path.?);

    var list = try ctx.tokenizeOutput();
    defer list.deinit(ctx.allocator);

    const expected_items = [_][]const u8{ ".hidden_file", "bar.txt", "baz.txt", "empty_dir", "foo" };
    try expectEqual(@as(usize, expected_items.len), list.items.len);
    for (expected_items, 0..) |expected_item, i| {
        try expectEqualStrings(expected_item, list.items[i]);
    }
}

test "walk prints nothing for an empty directory" {
    var ctx: TestContext = undefined;
    ctx.init(io, allocator, tmpDir(.{}));
    defer ctx.deinit();

    try ctx.createBasicTree();

    const file_path = try fmt.allocPrint(allocator, "{s}/foo/empty_dir", .{ctx.path.?});
    defer allocator.free(file_path);

    try walk(ctx.io_manager, .{ .show_all = true }, file_path);

    try expectEqualStrings("", ctx.stdout.buffered());
}

test "walk prints `no such file or directory` when path does not exist" {
    var ctx: TestContext = undefined;
    ctx.init(io, allocator, tmpDir(.{}));
    defer ctx.deinit();

    try ctx.createBasicTree();

    try expectError(
        WalkerError.Handled,
        walk(ctx.io_manager, .{ .show_all = false }, "nonexistent"),
    );

    const expected = "ztree: 'nonexistent': no such file or directory\n";
    try expectEqualStrings(expected, ctx.stderr.buffered());
}

test "walk prints `this is not a directory` when path is a file" {
    var ctx: TestContext = undefined;
    ctx.init(io, allocator, tmpDir(.{}));
    defer ctx.deinit();

    try ctx.createBasicTree();

    const file_path = try fmt.allocPrint(allocator, "{s}/baz.txt", .{ctx.path.?});
    defer allocator.free(file_path);

    try expectError(
        WalkerError.Handled,
        walk(ctx.io_manager, .{ .show_all = false }, file_path),
    );

    const expected = try fmt.allocPrint(allocator, "ztree: '{s}': this is not a directory\n", .{file_path});
    defer allocator.free(expected);

    try expectEqualStrings(expected, ctx.stderr.buffered());
}

test "walk prints `unable to acces the directory` when directory has zero read permissions" {
    var ctx: TestContext = undefined;
    ctx.init(io, allocator, tmpDir(.{}));
    defer ctx.deinit();

    try ctx.createDirWithPermission(0o000);

    const file_path = try fmt.allocPrint(allocator, "{s}/foo", .{ctx.path.?});
    defer allocator.free(file_path);

    try expectError(
        WalkerError.Handled,
        walk(ctx.io_manager, .{ .show_all = true }, file_path),
    );

    const expected = try fmt.allocPrint(allocator, "ztree: '{s}': unable to acces the directory\n", .{file_path});
    defer allocator.free(expected);

    try expectEqualStrings(expected, ctx.stderr.buffered());
}
