const builtin = @import("build_options");

pub fn version(writer: anytype) !void {
    try writer.print("ztree v{s}\n", .{builtin.ztree_version});
    _ = writer.flush() catch {};
}

test "`version` writes `ztree v{version}` with build-time version and trailing newline" {
    const std = @import("std");

    var buffer: [64]u8 = undefined;
    var writer: std.Io.Writer = .fixed(&buffer);

    try version(&writer);

    const expected = "ztree v0.0.1-dev\n";
    try std.testing.expectEqualStrings(expected, writer.buffered());
}
