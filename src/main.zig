const std = @import("std");
const Io = std.Io;

const IoManager = @import("utils/IoManager.zig");
const WalkerError = @import("core/TreeCore.zig").WalkerError;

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

    const allocator = init.gpa;
    var args = init.minimal.args.iterate();

    const exit_code = cli.entry(allocator, io_manager, &args) catch |err| {
        // if the error was not handled by the switch in entry()
        if (err != WalkerError.Handled) {
            stderr_writer.print("ztree: unexpexted error: {s}\n", .{@errorName(err)}) catch {};
        }
        stderr_writer.flush() catch {};
        std.process.exit(1);
    };
    try stdout_writer.flush();

    std.process.exit(exit_code);
}
