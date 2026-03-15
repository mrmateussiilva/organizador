const std = @import("std");

pub const Config = struct {
    categories: std.StringHashMap([]const u8),

    pub fn load(allocator: std.mem.Allocator, path: []const u8) !Config {
        const content = try std.fs.cwd().readFileAlloc(allocator, path, 1024 * 1024);
        defer allocator.free(content);
        return parse(allocator, content);
    }

    pub fn parse(allocator: std.mem.Allocator, content: []const u8) !Config {
        var categories = std.StringHashMap([]const u8).init(allocator);
        var current_category: []const u8 = "";

        var lines = std.mem.splitScalar(u8, content, '\n');
        while (lines.next()) |line| {
            const trimmed = trim(line);
            if (trimmed.len == 0 or trimmed[0] == '#') continue;

            if (trimmed[0] == '[' and trimmed[trimmed.len - 1] == ']') {
                current_category = trimmed[1 .. trimmed.len - 1];
                continue;
            }

            if (current_category.len > 0) {
                if (std.mem.startsWith(u8, trimmed, "extensions")) {
                    if (std.mem.indexOfScalar(u8, trimmed, '=')) |pos| {
                        const ext_str = trim(trimmed[pos + 1 ..]);

                        var i: usize = 0;
                        while (i < ext_str.len) {
                            while (i < ext_str.len and (ext_str[i] == ' ' or ext_str[i] == '\t' or ext_str[i] == ',' or ext_str[i] == '"' or ext_str[i] == '[' or ext_str[i] == ']')) i += 1;
                            if (i >= ext_str.len) break;
                            var j = i;
                            while (j < ext_str.len and ext_str[j] != ',' and ext_str[j] != '"' and ext_str[j] != '[' and ext_str[j] != ']') j += 1;
                            if (j > i) {
                                const ext = trim(ext_str[i..j]);
                                if (ext.len > 0) {
                                    const ext_dup = try allocator.dupe(u8, ext);
                                    const cat_dup = try allocator.dupe(u8, current_category);
                                    try categories.put(ext_dup, cat_dup);
                                }
                            }
                            i = j + 1;
                        }
                    }
                }
            }
        }

        return Config{ .categories = categories };
    }

    pub fn getCategory(self: *const Config, ext: []const u8) ?[]const u8 {
        return self.categories.get(ext);
    }

    pub fn destroy(self: *Config) void {
        var it = self.categories.keyIterator();
        while (it.next()) |key| {
            self.categories.allocator.free(key.*);
        }
        it = self.categories.valueIterator();
        while (it.next()) |val| {
            self.categories.allocator.free(val.*);
        }
        self.categories.deinit();
    }
};

fn trim(s: []const u8) []const u8 {
    var start: usize = 0;
    while (start < s.len and (s[start] == ' ' or s[start] == '\t')) start += 1;
    var end = s.len;
    while (end > start and (s[end - 1] == ' ' or s[end - 1] == '\t' or s[end - 1] == '\r')) end -= 1;
    return s[start..end];
}
