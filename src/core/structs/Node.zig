const std = @import("std");

pub const Node = @This();

name: []const u8,
node_type: std.Io.File.Kind,
children: ?[]Node
