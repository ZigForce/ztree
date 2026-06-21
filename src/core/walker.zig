const std = @import("std");
const IoManger = @import("../utils/IoManager.zig");

pub const WalkerError = error{
    Handled,
};

pub fn walk(io_manager: IoManger, process_flag: anytype, path: []const u8) !void {
    // always a good idea to seperate the handler from the dir.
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
