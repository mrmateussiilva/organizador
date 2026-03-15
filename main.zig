const std = @import("std");

const ExtensionMap = std.StringHashMap([]const u8);

fn initExtensionMap(allocator: std.mem.Allocator) ExtensionMap {
    var map = ExtensionMap.init(allocator);

    const video_exts = [_][]const u8{ "mp4", "mkv", "avi", "mov", "webm", "flv" };
    const img_exts = [_][]const u8{ "png", "jpg", "jpeg", "gif", "webp", "bmp", "svg" };
    const doc_exts = [_][]const u8{ "pdf", "doc", "docx", "txt", "rtf", "odt", "xls", "xlsx", "ppt", "pptx", "csv" };
    const audio_exts = [_][]const u8{ "mp3", "wav", "flac", "aac", "ogg", "m4a" };
    const archive_exts = [_][]const u8{ "zip", "rar", "7z", "tar", "gz" };

    for (video_exts) |ext| map.put(ext, "video") catch unreachable;
    for (img_exts) |ext| map.put(ext, "imagem") catch unreachable;
    for (doc_exts) |ext| map.put(ext, "documento") catch unreachable;
    for (audio_exts) |ext| map.put(ext, "audio") catch unreachable;
    for (archive_exts) |ext| map.put(ext, "arquivo") catch unreachable;

    return map;
}

fn getTypeFromExt(map: *const ExtensionMap, ext: []const u8) ?[]const u8 {
    return map.get(ext);
}

fn getExtension(filename: []const u8) ?[]const u8 {
    if (std.mem.lastIndexOfScalar(u8, filename, '.')) |dot_pos| {
        const ext = filename[dot_pos + 1 ..];
        if (ext.len > 0) {
            return ext;
        }
    }
    return null;
}

fn ensureDirExists(dir: *std.fs.Dir, path: []const u8) !void {
    dir.makeDir(path) catch |err| {
        if (err != error.PathAlreadyExists) return err;
    };
}

fn fileExists(dir: *const std.fs.Dir, path: []const u8) bool {
    dir.access(path, .{}) catch return false;
    return true;
}

fn findUniqueName(allocator: std.mem.Allocator, dest_dir: *const std.fs.Dir, base_name: []const u8, base_name_owned: *bool) ![]const u8 {
    if (!fileExists(dest_dir, base_name)) {
        base_name_owned.* = false;
        return base_name;
    }

    const dot_pos = std.mem.lastIndexOfScalar(u8, base_name, '.') orelse base_name.len;
    const name = base_name[0..dot_pos];
    const ext = if (dot_pos < base_name.len) base_name[dot_pos..] else "";

    var counter: usize = 1;
    while (true) : (counter += 1) {
        const new_name = if (ext.len > 0)
            try std.fmt.allocPrint(allocator, "{s}_{d}{s}", .{ name, counter, ext })
        else
            try std.fmt.allocPrint(allocator, "{s}_{d}", .{ name, counter });

        if (!fileExists(dest_dir, new_name)) {
            base_name_owned.* = true;
            return new_name;
        }
        allocator.free(new_name);
    }
}

const Args = struct {
    path: []const u8,
    dry_run: bool,
};

fn parseArgs(allocator: std.mem.Allocator) Args {
    const args = std.process.argsAlloc(allocator) catch unreachable;

    var path: []const u8 = "";
    var dry_run = false;

    var i: usize = 1;
    while (i < args.len) : (i += 1) {
        if (std.mem.eql(u8, args[i], "--dry-run")) {
            dry_run = true;
        } else if (i == 1) {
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
    return Args{ .path = path, .dry_run = dry_run };
}

fn organizeDownloads(allocator: std.mem.Allocator, target_path: []const u8, dry_run: bool) !void {
    var map = initExtensionMap(allocator);
    defer map.deinit();

    const cwd = std.fs.cwd();
    var dir = try cwd.openDir(target_path, .{ .iterate = true });
    defer dir.close();

    var iter = dir.iterate();
    while (try iter.next()) |entry| {
        if (entry.kind != .file) continue;

        const filename = entry.name;
        const ext = getExtension(filename) orelse {
            if (!dry_run) {
                try moveFile(allocator, &dir, filename, "outros");
            }
            const action = if (dry_run) "DRY" else "INFO";
            std.debug.print("[{s}] {s} -> outros/\n", .{ action, filename });
            continue;
        };

        const file_type = getTypeFromExt(&map, ext) orelse {
            if (!dry_run) {
                try moveFile(allocator, &dir, filename, "outros");
            }
            const action = if (dry_run) "DRY" else "INFO";
            std.debug.print("[{s}] {s} -> outros/\n", .{ action, filename });
            continue;
        };

        if (!dry_run) {
            try moveFile(allocator, &dir, filename, file_type);
        }
        const action = if (dry_run) "DRY" else "INFO";
        std.debug.print("[{s}] {s} -> {s}/\n", .{ action, filename, file_type });
    }
}

fn moveFile(allocator: std.mem.Allocator, dir: *std.fs.Dir, filename: []const u8, dest_folder: []const u8) !void {
    try ensureDirExists(dir, dest_folder);

    var dest_dir = try dir.openDir(dest_folder, .{});
    defer dest_dir.close();

    var owned: bool = undefined;
    const unique_name = try findUniqueName(allocator, &dest_dir, filename, &owned);

    var final_dest_buf = try allocator.alloc(u8, dest_folder.len + 1 + unique_name.len);
    defer allocator.free(final_dest_buf);
    std.mem.copyForwards(u8, final_dest_buf[0..dest_folder.len], dest_folder);
    final_dest_buf[dest_folder.len] = '/';
    std.mem.copyForwards(u8, final_dest_buf[dest_folder.len + 1 ..], unique_name);

    if (owned) {
        allocator.free(unique_name);
    }

    try dir.rename(filename, final_dest_buf);
}

pub fn main() void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    const args = parseArgs(allocator);
    defer allocator.free(args.path);

    organizeDownloads(allocator, args.path, args.dry_run) catch |err| {
        std.debug.print("Error: {s}\n", .{@errorName(err)});
        std.process.exit(1);
    };
}
