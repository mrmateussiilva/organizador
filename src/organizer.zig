const std = @import("std");
const config = @import("config.zig");
const file_utils = @import("file_utils.zig");
const worker_pool = @import("worker_pool.zig");

pub const Organizer = struct {
    allocator: std.mem.Allocator,
    config: config.Config,
    target_path: []const u8,
    dry_run: bool,
    watch_mode: bool,
};

pub fn organizerInit(allocator: std.mem.Allocator, target_path: []const u8, config_path: []const u8, dry_run: bool, watch_mode: bool) !Organizer {
    const cfg = try config.Config.load(allocator, config_path);
    return Organizer{
        .allocator = allocator,
        .config = cfg,
        .target_path = target_path,
        .dry_run = dry_run,
        .watch_mode = watch_mode,
    };
}

pub fn organizerDestroy(self: *Organizer) void {
    self.config.destroy();
}

pub fn organizerRun(self: *Organizer) !void {
    if (self.watch_mode) {
        try organizerWatch(self);
    } else {
        try scanAndOrganize(self);
    }
}

fn scanAndOrganize(self: *Organizer) !void {
    const cwd = std.fs.cwd();
    var dir = try cwd.openDir(self.target_path, .{ .iterate = true });
    defer dir.close();

    const cpu_count = std.Thread.getCpuCount() catch 4;
    const num_workers = cpu_count + 1;
    var pool = worker_pool.WorkerPool.init(self.allocator);
    defer pool.destroy();

    try pool.start(&dir, num_workers);

    var iter = dir.iterate();
    while (try iter.next()) |entry| {
        if (entry.kind != .file) continue;

        const filename = entry.name;
        const ext = file_utils.getExtension(filename);

        const dest_folder = if (ext) |e|
            self.config.getCategory(e) orelse "outros"
        else
            "outros";

        if (self.dry_run) {
            std.debug.print("[DRY] {s} -> {s}/\n", .{ filename, dest_folder });
        } else {
            try pool.addJob(filename, dest_folder);
            std.debug.print("[INFO] {s} -> {s}/\n", .{ filename, dest_folder });
        }
    }

    pool.waitAndProcess();
}

fn organizerWatch(self: *Organizer) !void {
    std.debug.print("[INFO] Watching {s} for changes...\n", .{self.target_path});

    while (true) {
        try scanAndOrganize(self);
        std.Thread.sleep(2 * std.time.ns_per_s);
    }
}
