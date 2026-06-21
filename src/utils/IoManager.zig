const std = @import("std");

pub const IoManager = @This();

io: std.Io,

stderr: *std.Io.Writer,
stdout: *std.Io.Writer,
