const std = @import("std");
const organizer = @import("organizer.zig");

const CliArgs = struct {
    path: []const u8,
    config_path: []const u8,
    dry_run: bool,
    watch: bool,
};

fn parseArgs(allocator: std.mem.Allocator) CliArgs {
    const args = std.process.argsAlloc(allocator) catch unreachable;

    var path: []const u8 = "";
    var config_path: []const u8 = "organizer.toml";
    var dry_run = false;
    var watch = false;

    var i: usize = 1;
    while (i < args.len) : (i += 1) {
        if (std.mem.eql(u8, args[i], "--dry-run")) {
            dry_run = true;
        } else if (std.mem.eql(u8, args[i], "--watch")) {
            watch = true;
        } else if (std.mem.eql(u8, args[i], "--config") and i + 1 < args.len) {
            i += 1;
            config_path = args[i];
        } else if (args[i].len > 0 and args[i][0] != '-') {
            path = args[i];
        }
    }

    if (path.len == 0) {
        const home = std.posix.getenv("HOME") orelse ".";
        path = std.fs.path.join(allocator, &[_][]const u8{ home, "Downloads" }) catch unreachable;
    } else {
        path = allocator.dupe(u8, path) catch unreachable;
    }

    std.process.argsFree(allocator, args);
    return CliArgs{ .path = path, .config_path = config_path, .dry_run = dry_run, .watch = watch };
}

pub fn main() void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    const args = parseArgs(allocator);
    defer allocator.free(args.path);

    var opt = organizer.organizerInit(allocator, args.path, args.config_path, args.dry_run, args.watch) catch |err| {
        std.debug.print("Error: {s}\n", .{@errorName(err)});
        std.process.exit(1);
    };
    defer organizer.organizerDestroy(&opt);

    organizer.organizerRun(&opt) catch |err| {
        std.debug.print("Error: {s}\n", .{@errorName(err)});
        std.process.exit(1);
    };
}
