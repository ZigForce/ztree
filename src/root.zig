const std = @import("std");

pub fn entry(writer: *std.Io.Writer) !void {
    try writer.print("ztree v0.0.1-dev\n", .{});
}
