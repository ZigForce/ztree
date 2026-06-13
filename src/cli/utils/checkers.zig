const std = @import("std");

pub fn flagEquals(potential_flag: []const u8, flags: []const []const u8) bool {
    for (flags) |flag| {
        if (std.mem.eql(u8, potential_flag, flag)) return true;
    }

    return false;
}

pub fn commandEquals(potential_command: []const u8, command: []const []const u8) bool {
    return std.mem.eql(u8, potential_command, command);
}
