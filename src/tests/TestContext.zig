const std = @import("std");
const Io = std.Io;
const Args = std.process.Args;
const ArrayList = std.ArrayList;
const Allocator = std.mem.Allocator;
const Permissions = std.Io.File.Permissions;
const TmpDir = std.testing.TmpDir;
const mem = std.mem;

const IoManager = @import("../utils/IoManager.zig");

pub const TestContext = @This();

io: Io,
allocator: Allocator,
tmp: TmpDir,

stdout_buf: [1024]u8 = undefined,
stderr_buf: [1024]u8 = undefined,

args_iter: ?Args.Iterator = null,
path: ?[]u8 = null,

stdout: Io.Writer,
stderr: Io.Writer,
io_manager: IoManager,

/// Initialise the test context with the given I/O namespace, allocator, and
/// temporary directory handle.
///
/// Sets up in-memory `stdout` / `stderr` writers backed by fixed 1 KiB buffers
/// so that test code can inspect captured output via `stdout.buffered()` and
/// `stderr.buffered()` after the code under test runs.
///
/// Also constructs an `IoManager` wiring those writers together so that the
/// production code paths (`entry`, `walk`, …) can be called without touching
/// real standard streams.
///
/// Typical usage:
/// ```
/// var ctx: TestContext = undefined;
/// ctx.init(std.testing.io, std.testing.allocator, std.testing.tmpDir(.{}));
/// defer ctx.deinit();
/// ```
pub fn init(self: *TestContext, io: Io, allocator: Allocator, tmp: TmpDir) void {
    self.io = io;
    self.allocator = allocator;
    self.tmp = tmp;

    self.stdout = .fixed(&self.stdout_buf);
    self.stderr = .fixed(&self.stderr_buf);

    self.io_manager = .{
        .io = self.io,
        .stdout = &self.stdout,
        .stderr = &self.stderr,
    };
}

/// Release all resources owned by the context.
///
/// Cleans up in the following order:
/// 1. Deinitialises the CLI arguments iterator (if one was created via
///    `createArgs` or `createNoFlagArgs`).
/// 2. Frees the allocated path string (if one was created via `createBasicTree`).
/// 3. Removes the temporary directory tree created at init time.
///
/// Call this via `defer` immediately after `init` to guarantee cleanup:
/// ```
/// ctx.init(io, allocator, tmp);
/// defer ctx.deinit();
/// ```
pub fn deinit(self: *TestContext) void {
    if (self.args_iter != null) {
        self.args_iter.?.deinit();
    }

    if (self.path != null) {
        self.allocator.free(self.path.?);
    }

    self.tmp.cleanup();
}

/// Populate the temporary directory with a small, deterministic file tree
/// that is used across most tests.
///
/// The resulting structure is:
/// ```
/// tmp/
/// ├── foo/            (directory)
/// │   ├── bar.txt     (file)
/// │   ├── empty_dir   (directory)
/// ├── baz.txt         (file)
/// └── .hidden_file    (hidden file)
/// ```
///
/// After creating the tree, the real (absolute) path of the temp directory
/// root is resolved and stored in `self.path` so that it can be passed to
/// the code under test.
///
/// Returns an error if any filesystem operation fails.
pub fn createBasicTree(self: *TestContext) !void {
    try self.tmp.dir.createDir(self.io, "foo", .default_dir);
    try self.tmp.dir.createDir(self.io, "foo/empty_dir", .default_file);
    _ = try self.tmp.dir.createFile(self.io, "foo/bar.txt", .{});
    _ = try self.tmp.dir.createFile(self.io, ".hidden_file", .{});
    _ = try self.tmp.dir.createFile(self.io, "baz.txt", .{});

    var buffer: [1024]u8 = undefined;
    const n = try self.tmp.dir.realPathFile(self.io, "./", &buffer);
    self.path = try self.allocator.dupe(u8, buffer[0..n]);
}

/// Create a single directory (`"foo"`) inside the temporary directory with
/// the specified file permissions.
///
/// The `octal` parameter should be a standard Unix permission mode (e.g. `0o755`),
/// which is converted via `Permissions.fromMode`.
///
/// After creating the directory, the real path of the temp root is resolved
/// and stored in `self.path`.
///
/// Use this when tests need to exercise permission-related behaviour (e.g.
/// verifying that `ztree` handles unreadable directories gracefully).
pub fn createDirWithPermission(self: *TestContext, octal: u32) !void {
    try self.tmp.dir.createDir(self.io, "foo", Permissions.fromMode(octal));

    var buffer: [1024]u8 = undefined;
    const n = try self.tmp.dir.realPathFile(self.io, "./", &buffer);
    self.path = try self.allocator.dupe(u8, buffer[0..n]);
}

/// Create a CLI arguments iterator that contains only the program name
/// (`"ztree"`) and no additional flags or positional arguments.
///
/// This simulates invoking the tool with no user-supplied arguments, e.g.
/// running `ztree` alone. The resulting iterator is stored in
/// `self.args_iter` and can be passed to `entry()`.
///
/// If an iterator was previously created it is silently replaced.
pub fn createNoFlagArgs(self: *TestContext) !void {
    const args = std.process.Args{ .vector = &.{"ztree".ptr} };
    self.args_iter = try args.iterateAllocator(self.allocator);
}

/// Create a CLI arguments iterator from an arbitrary list of null-terminated
/// strings.
///
/// The first element should typically be the program name (e.g. `"ztree"`),
/// followed by any flags or positional arguments the test wants to exercise.
///
/// If an iterator was previously created it is deinitialised first.
///
/// Example:
/// ```
/// try ctx.createArgs(&.{ "ztree".ptr, "-a".ptr });
/// ```
pub fn createArgs(self: *TestContext, args_vector: []const [*:0]const u8) !void {
    if (self.args_iter != null) {
        self.args_iter.?.deinit();
    }
    const args = std.process.Args{ .vector = args_vector };
    self.args_iter = try args.iterateAllocator(self.allocator);
}

/// Tokenise the captured `stdout` output into a sorted list of non-empty
/// lines and return it as a newly allocated `ArrayList`.
///
/// The returned `ArrayList` owns its backing heap buffer (allocated via
/// `self.allocator`). The individual string slices inside it point into
/// `self.stdout_buf`, so the list must not outlive the context or be used
/// after stdout is overwritten.
///
/// Callers are responsible for deinitialising the returned list:
/// ```
/// const items = try ctx.tokenizeOutput();
/// defer items.deinit();
/// ```
pub fn tokenizeOutput(self: *TestContext) !ArrayList([]const u8) {
    var list: ArrayList([]const u8) = try .initCapacity(self.allocator, 4);
    var lines = mem.tokenizeAny(u8, self.stdout.buffered(), "\n");
    while (lines.next()) |line| {
        if (line.len > 0) try list.append(self.allocator, line);
    }

    mem.sort([]const u8, list.items, {}, stringLessThan);
    return list;
}

/// Lexicographic string comparator used as the predicate for sorting
/// tokenised output lines in `tokenizeOutput`.
fn stringLessThan(_: void, lhs: []const u8, rhs: []const u8) bool {
    return mem.order(u8, lhs, rhs) == .lt;
}
