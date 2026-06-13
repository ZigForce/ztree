const std = @import("std");

const IoManager = @This();

io: std.Io,

stderr: *std.Io.Writer,
stdout: *std.Io.Writer,
