const std = @import("std");

const Checker = @import("utils/checkers.zig");

// commands
const version = @import("commands/version.zig").version;

// help is treated as `type` here because in the future it is interesting to create sub-helps for ztree commands
const Help = @import("commands/help.zig");

pub fn entry(writer: *std.Io.Writer, args: *std.process.Args.Iterator) !u8 {
    _ = args.skip(); // the executable path

    while (args.next()) |arg| {
        // -h, --help
        if (Checker.flagEquals(arg, &.{ "-h", "--help" })) {
            try Help.help(writer);
            return 0;
        }

        // -V, --version
        // the version command is treated as '-V' in uppercase because '-v' is already reserved for the future for '--verbose'
        if (Checker.flagEquals(arg, &.{ "-V", "--version" })) {
            try version(writer);
            return 0;
        }

        // unknow command
        try Help.help(writer);
        try writer.print("Unknow command: '{s}'\n", .{arg});
        return 1;
    }

    try Help.help(writer);
    return 0;
}
