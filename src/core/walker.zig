const std = @import("std");

pub fn walk(io_manager: anytype, path: []const u8) !void {
    var dir = try std.Io.Dir.cwd().openDir(io_manager.io, path, .{ .iterate = true });
    defer dir.close(io_manager.io);

    var iter = dir.iterate();

    while (try iter.next(io_manager.io)) |entry| {
        try io_manager.stdout.print("{s}\n", .{entry.name});
    }
}
