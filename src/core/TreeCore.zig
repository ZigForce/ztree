const std = @import("std");
const IoManger = @import("../utils/IoManager.zig");
const ProcessFlags = @import("../utils/ProcessFlags.zig");

const Node = @import("structs/Node.zig");

pub const WalkerError = error{
    Handled,
};

pub fn tree(allocator: std.mem.Allocator, io_manager: IoManger, process_flag: ProcessFlags, node_tree: *std.ArrayList(Node), path: []const u8) !void {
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

    // create tree
    while (try iter.next(io_manager.io)) |entry| {
        if (!process_flag.show_all and std.mem.startsWith(u8, entry.name, ".")) continue;

        if (entry.kind == .directory) {
            var sub_node_tree = std.ArrayList(Node).empty;
            var buf: [std.fs.max_path_bytes]u8 = undefined;
            const child_path = try std.fmt.bufPrint(&buf, "{s}/{s}", .{ path, entry.name });
            tree(allocator, io_manager, process_flag, &sub_node_tree, child_path) catch |err| {
                if (err != WalkerError.Handled) return err;
                // se foi Handled, sub_node_tree pode estar parcialmente preenchida; segue com o que tem
            };

            try node_tree.append(allocator, .{
                .name = try allocator.dupe(u8, entry.name),
                .node_type = entry.kind,
                .children = try sub_node_tree.toOwnedSlice(allocator),
            });
        } else {
            try node_tree.append(allocator, .{
                .name = try allocator.dupe(u8, entry.name),
                .node_type = entry.kind,
                .children = null,
            });
        }
    }
}

pub fn walk(io_manager: IoManger, node_tree: []const Node, ident_level: *usize) !void {
    for (node_tree) |node| {
        try ident(io_manager, ident_level.*);
        if (node.node_type == .directory) {
            try io_manager.stdout.print("└── {s}\n", .{node.name});
            if (node.children) |children| {
                ident_level.* += 1;
                try walk(io_manager, children, ident_level);
                ident_level.* -= 1;
            }
        } else {
            try io_manager.stdout.print("├── {s}\n", .{node.name});
        }
    }
}

fn ident(io_manager: IoManger, ident_level: usize) !void {
    for (0..ident_level) |_| {
        try io_manager.stdout.print("    ", .{});
    }
}
