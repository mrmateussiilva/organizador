const std = @import("std");
const file_utils = @import("file_utils.zig");

pub const Job = struct {
    filename: []const u8,
    dest_folder: []const u8,
    completed: bool,
};

pub const WorkerPool = struct {
    jobs: []Job,
    job_count: usize,
    mutex: std.Thread.Mutex,
    cond: std.Thread.Condition,
    shutdown: bool,
    workers: []std.Thread,
    allocator: std.mem.Allocator,

    pub fn init(allocator: std.mem.Allocator) WorkerPool {
        return WorkerPool{
            .jobs = allocator.alloc(Job, 1024) catch unreachable,
            .job_count = 0,
            .mutex = std.Thread.Mutex{},
            .cond = std.Thread.Condition{},
            .shutdown = false,
            .workers = &.{},
            .allocator = allocator,
        };
    }

    pub fn destroy(self: *WorkerPool) void {
        self.shutdown = true;
        self.cond.broadcast();

        for (self.workers) |worker| {
            worker.join();
        }
        self.allocator.free(self.workers);
        self.allocator.free(self.jobs);
    }

    pub fn start(self: *WorkerPool, dir: *std.fs.Dir, num_workers: usize) !void {
        self.workers = try self.allocator.alloc(std.Thread, num_workers);

        for (self.workers, 0..) |*worker, i| {
            worker.* = try std.Thread.spawn(.{}, runWorker, .{ self, dir, i });
        }
    }

    fn runWorker(self: *WorkerPool, dir: *std.fs.Dir, id: usize) void {
        _ = id;
        while (!self.shutdown) {
            var job_index: ?usize = null;

            self.mutex.lock();
            defer self.mutex.unlock();

            while (self.job_count == 0 and !self.shutdown) {
                self.cond.wait(&self.mutex);
            }

            if (self.shutdown) break;

            for (self.jobs[0..self.job_count], 0..) |*j, idx| {
                if (!j.completed) {
                    j.completed = true;
                    job_index = idx;
                    break;
                }
            }

            if (job_index) |idx| {
                const j = self.jobs[idx];
                file_utils.moveFile(self.allocator, dir, j.filename, j.dest_folder) catch |err| {
                    std.debug.print("[ERROR] Failed to move {s}: {s}\n", .{ j.filename, @errorName(err) });
                };
            }
        }
    }

    pub fn addJob(self: *WorkerPool, filename: []const u8, dest_folder: []const u8) !void {
        self.mutex.lock();
        defer self.mutex.unlock();

        if (self.job_count >= self.jobs.len) {
            self.jobs = self.allocator.realloc(self.jobs, self.jobs.len * 2) catch unreachable;
        }

        self.jobs[self.job_count] = Job{
            .filename = filename,
            .dest_folder = dest_folder,
            .completed = false,
        };
        self.job_count += 1;
        self.cond.signal();
    }

    pub fn waitAndProcess(self: *WorkerPool) void {
        self.mutex.lock();
        defer self.mutex.unlock();

        while (true) {
            var all_done = true;
            for (self.jobs[0..self.job_count]) |j| {
                if (!j.completed) {
                    all_done = false;
                    break;
                }
            }
            if (all_done) break;
            std.Thread.sleep(10 * std.time.ns_per_ms);
        }
    }
};
