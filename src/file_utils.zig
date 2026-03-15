const std = @import("std");

pub const FileJob = struct {
    source_name: []const u8,
    dest_folder: []const u8,
};

pub fn getExtension(filename: []const u8) ?[]const u8 {
    if (std.mem.lastIndexOfScalar(u8, filename, '.')) |dot_pos| {
        const ext = filename[dot_pos + 1 ..];
        if (ext.len > 0) {
            return ext;
        }
    }
    return null;
}

pub fn ensureDirExists(dir: *std.fs.Dir, path: []const u8) !void {
    dir.makeDir(path) catch |err| {
        if (err != error.PathAlreadyExists) return err;
    };
}

pub fn fileExists(dir: *const std.fs.Dir, path: []const u8) bool {
    dir.access(path, .{}) catch return false;
    return true;
}

pub fn findUniqueName(allocator: std.mem.Allocator, dest_dir: *const std.fs.Dir, base_name: []const u8) ![]u8 {
    if (!fileExists(dest_dir, base_name)) {
        return try allocator.dupe(u8, base_name);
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
            return new_name;
        }
        allocator.free(new_name);
    }
}

pub fn moveFile(allocator: std.mem.Allocator, dir: *std.fs.Dir, filename: []const u8, dest_folder: []const u8) !void {
    try ensureDirExists(dir, dest_folder);

    var dest_dir = try dir.openDir(dest_folder, .{});
    defer dest_dir.close();

    const unique_name = try findUniqueName(allocator, &dest_dir, filename);

    var final_dest_buf = try allocator.alloc(u8, dest_folder.len + 1 + unique_name.len);
    defer allocator.free(final_dest_buf);
    std.mem.copyForwards(u8, final_dest_buf[0..dest_folder.len], dest_folder);
    final_dest_buf[dest_folder.len] = '/';
    std.mem.copyForwards(u8, final_dest_buf[dest_folder.len + 1 ..], unique_name);

    if (unique_name.len != filename.len) {
        allocator.free(unique_name);
    }

    try dir.rename(filename, final_dest_buf);
}
