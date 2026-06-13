const builtin = @import("build_options");

pub fn version(writer: anytype) !void {
    try writer.print("ztree v{s}\n", .{builtin.ztree_version});
    _ = writer.flush() catch {};
}
