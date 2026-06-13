pub fn help(writer: anytype) !void {
    try writer.print("Usage: ztree [commands|flags]\n\n", .{});

    try writer.print("Flags:\n", .{});
    try writer.print("  -a, --all        show hidden files.\n", .{});
    try writer.print("  -h, --help       Show this help log.\n", .{});
    try writer.print("  -V, --version    Show ztree version.\n\n", .{});

    _ = writer.flush() catch {};
}
