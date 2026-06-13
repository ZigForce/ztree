const std = @import("std");

pub fn walk(io_manager: anytype, process_flag: anytype, path: []const u8) !void {
    var dir = try std.Io.Dir.cwd().openDir(io_manager.io, path, .{ .iterate = true });
    defer dir.close(io_manager.io);

    var iter = dir.iterate();

    while (try iter.next(io_manager.io)) |entry| {
        if (process_flag.show_all) {
            try io_manager.stdout.print("{s}\n", .{entry.name});
        } else {
            if (std.mem.startsWith(u8, entry.name, ".")) continue;
            try io_manager.stdout.print("{s}\n", .{entry.name});
        }
    }
}
