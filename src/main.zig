const std = @import("std");
const Io = std.Io;

const IoManager = @import("utils/IoManager.zig");

const cli = @import("cli/entry.zig");

pub fn main(init: std.process.Init) !void {
    const io = init.io;

    var stderr_buffer: [1024]u8 = undefined;
    var stderr_file_writer: Io.File.Writer = .init(.stderr(), io, &stderr_buffer);
    const stderr_writer = &stderr_file_writer.interface;

    var stdout_buffer: [1024]u8 = undefined;
    var stdout_file_writer: Io.File.Writer = .init(.stdout(), io, &stdout_buffer);
    const stdout_writer = &stdout_file_writer.interface;

    const io_manager: IoManager = .{
        .io = init.io,
        .stdout = stdout_writer,
        .stderr = stderr_writer,
    };

    var args = init.minimal.args.iterate();

    const exit_code = try cli.entry(io_manager, &args);
    try stdout_writer.flush();

    std.process.exit(exit_code);
}
