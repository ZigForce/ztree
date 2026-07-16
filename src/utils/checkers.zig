const std = @import("std");

pub fn flagEquals(potential_flag: []const u8, flags: []const []const u8) bool {
    for (flags) |flag| {
        if (std.mem.eql(u8, potential_flag, flag)) return true;
    }

    return false;
}

test "`flagEquals` returns true for accepted flags" {
    const expect = std.testing.expect;

    const flags = .{ "-a", "--all", "-V", "--version", "-h", "--help" };

    // `all` flags
    try expect(flagEquals("-a", &flags));
    try expect(flagEquals("--all", &flags));

    // `version` flags
    try expect(flagEquals("-V", &flags));
    try expect(flagEquals("--version", &flags));

    // `help` flags
    try expect(flagEquals("-h", &flags));
    try expect(flagEquals("--help", &flags));
}
