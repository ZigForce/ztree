const entry = @import("cli/entry.zig");
const help = @import("cli/commands/help.zig");
const version = @import("cli/commands/version.zig");
const walker = @import("core/walker.zig");
const checkers = @import("utils/checkers.zig");

comptime {
    _ = entry;
    _ = checkers;
    _ = walker;
    _ = help;
    _ = version;
}
