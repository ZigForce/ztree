const std = @import("std");

const Checker = @import("../utils/checkers.zig");

// commands
// help is treated as `type` here because in the future it is interesting to create sub-helps for ztree commands
const Help = @import("commands/help.zig");
const version = @import("commands/version.zig").version;

const ProcessFlags = @import("../utils/ProcessFlags.zig");
const IoManager = @import("../utils/IoManager.zig").IoManager;

const Node = @import("../core/structs/Node.zig");
const TreeCore = @import("../core/TreeCore.zig");

pub fn entry(allocator: std.mem.Allocator, io_manager: IoManager, args: *std.process.Args.Iterator) !u8 {
    var path: []const u8 = ".";

    var process_flags: ProcessFlags = .{
        .show_all = false,
    };

    _ = args.skip(); // the executable path

    while (args.next()) |arg| {
        // -h, --help
        if (Checker.flagEquals(arg, &.{ "-h", "--help" })) {
            Help.help(io_manager.stdout) catch |err| {
                std.log.info("The command you used: < -h | --help > encountered an issue", .{});
                return err;
            };
            return 0;
        }

        // -V, --version
        // the version command is treated as '-V' in uppercase because '-v' is already reserved for the future for '--verbose'
        if (Checker.flagEquals(arg, &.{ "-V", "--version" })) {
            version(io_manager.stdout) catch |err| {
                std.log.info("The command you used: < -v| --version > encountered an issue.", .{});
                return err;
            };
            return 0;
        }

        // -a, --all
        // decide whether or not to show hidden files
        if (Checker.flagEquals(arg, &.{ "-a", "--all" })) {
            process_flags.show_all = true;
            continue;
        }

        // if it doesn't match any command or flag, assume it's the path
        path = arg;
        break;
    }

    var node_tree = std.ArrayList(Node).empty;
    defer {
        for (node_tree.items) |node| {
            freeNode(allocator, node);
        }
        node_tree.deinit(allocator);
    }

    try TreeCore.tree(allocator, io_manager, process_flags, &node_tree, path);
    try io_manager.stdout.print(".\n", .{});
    var ident_level: usize = 0;
    try TreeCore.walk(io_manager, node_tree.items, &ident_level);
    try io_manager.stdout.flush();
    return 0;
}

fn freeNode(allocator: std.mem.Allocator, node: Node) void {
    allocator.free(node.name);
    if (node.children) |children| {
        for (children) |child| {
            freeNode(allocator, child);
        }
        allocator.free(children);
    }
}
