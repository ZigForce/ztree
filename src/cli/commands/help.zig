pub fn help(writer: anytype) !void {
    try writer.print("Usage: ztree [commands|flags]\n\n", .{});

    try writer.print("Flags:\n", .{});
    try writer.print("  -a, --all        show hidden files.\n", .{});
    try writer.print("  -h, --help       Show this help log.\n", .{});
    try writer.print("  -V, --version    Show ztree version.\n\n", .{});

    _ = writer.flush() catch {};
}

test "`help` writes usage string, flag descriptions, and trailing newline to writer" {
    const std = @import("std");

    var buffer: [1024]u8 = undefined;
    var writer: std.Io.Writer = .fixed(&buffer);

    try help(&writer);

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

    try std.testing.expectEqualStrings(expected, writer.buffered());
}
