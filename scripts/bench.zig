const std = @import("std");
const Io = std.Io;
const float = std.math.float;
const linux = std.os.linux;
const PERF = linux.PERF;

const BigFloat = @import("BFP").BigFloat;

// Note: The instruction counts for extremely lightweight benchmarks are inflated
// from having to load the data. (E.g., f64 addition is only 1 instruction, but was recorded as 3)
//
// Zig: 0.18.0-dev.1813+f034c7617
// CPU: Intel(R) Core(TM) i7-8700 CPU @ 4.60GHz

// ==========
//  Addition
// ==========
// f32                   1.752GFLOP/s |  1.000x
// f64                   1.105GFLOP/s |  1.585x
// f128                 77.093MFLOP/s | 22.729x
// BigFloat(f32, i32)  109.594MFLOP/s | 15.989x
// BigFloat(f32, i96)   90.755MFLOP/s | 19.308x
// BigFloat(f64, i64)  126.229MFLOP/s | 13.882x
// BigFloat(f64, i128)  95.911MFLOP/s | 18.270x

// f64
//   Thread time:  0.92ns
//   Cycles:       4.2   | 0.90ns
//   Instructions: 3.0
//   Branches:     0.01  | 0.00% miss
// BigFloat(f64, i64)
//   Thread time:  8.23ns
//   Cycles:       36.4  | 7.92ns
//   Instructions: 50.1
//   Branches:     11.40 | 4.88% miss

// ================
//  Multiplication
// ================
// f32                   0.428GFLOP/s |  1.882x
// f64                   0.805GFLOP/s |  1.000x
// f128                 56.470MFLOP/s | 14.255x
// BigFloat(f32, i32)    0.319GFLOP/s |  2.522x
// BigFloat(f32, i96)    0.264GFLOP/s |  3.044x
// BigFloat(f64, i64)    0.271GFLOP/s |  2.968x
// BigFloat(f64, i128)   0.174GFLOP/s |  4.637x

// f64
//   Thread time:  1.27ns
//   Cycles:       5.7   | 1.24ns
//   Instructions: 3.0
//   Branches:     0.01  | 0.00% miss
// BigFloat(f64, i64)
//   Thread time:  3.73ns
//   Cycles:       17.0  | 3.69ns
//   Instructions: 41.0
//   Branches:     5.01  | 0.00% miss

// ==========
//  Division
// ==========
// f32                   0.353GFLOP/s |  1.780x
// f64                   0.629GFLOP/s |  1.000x
// f128                 23.421MFLOP/s | 26.845x
// BigFloat(f32, i32)    0.343GFLOP/s |  1.834x
// BigFloat(f32, i96)    0.229GFLOP/s |  2.750x
// BigFloat(f64, i64)    0.260GFLOP/s |  2.420x
// BigFloat(f64, i128)   0.149GFLOP/s |  4.217x

// f64
//   Thread time:  1.61ns
//   Cycles:       7.3   | 1.59ns
//   Instructions: 3.0
//   Branches:     0.01  | 0.00% miss
// BigFloat(f64, i64)
//   Thread time:  3.89ns
//   Cycles:       17.7  | 3.85ns
//   Instructions: 41.0
//   Branches:     5.01  | 0.00% miss

// =========
//  Inverse
// =========
// f32                   0.898GFLOP/s |  1.100x
// f64                   0.988GFLOP/s |  1.000x
// f128                 27.409MFLOP/s | 36.045x
// BigFloat(f32, i32)    0.612GFLOP/s |  1.615x
// BigFloat(f32, i96)    0.405GFLOP/s |  2.438x
// BigFloat(f64, i64)    0.515GFLOP/s |  1.919x
// BigFloat(f64, i128)   0.443GFLOP/s |  2.230x

// f64
//   Thread time:  1.03ns
//   Cycles:       4.7   | 1.01ns
//   Instructions: 2.0
//   Branches:     0.00  | 0.00% miss
// BigFloat(f64, i64)
//   Thread time:  1.99ns
//   Cycles:       8.9   | 1.94ns
//   Instructions: 19.0
//   Branches:     3.00  | 0.00% miss

// =======
//  Power
// =======
// f32                  39.080MFLOP/s |  1.130x
// f64                  44.163MFLOP/s |  1.000x
// f128                 48.646MFLOP/s |  0.908x
// BigFloat(f32, i32)   25.874MFLOP/s |  1.707x
// BigFloat(f32, i96)   23.026MFLOP/s |  1.918x
// BigFloat(f64, i64)   25.609MFLOP/s |  1.724x
// BigFloat(f64, i128)  23.604MFLOP/s |  1.871x

// f64
//   Thread time:  23.4ns
//   Cycles:       104.2 | 22.6ns
//   Instructions: 140.0
//   Branches:     27.04 | 4.49% miss
// BigFloat(f64, i64)
//   Thread time:  39.7ns
//   Cycles:       179.6 | 39.0ns
//   Instructions: 225.9
//   Branches:     33.31 | 4.21% miss

// ===============
//  Integer Power
// ===============
// f32                  23.139MFLOP/s |  1.000x
// f64                  23.041MFLOP/s |  1.004x
// f128                 48.534MFLOP/s |  0.477x
// BigFloat(f32, i32)   14.388MFLOP/s |  1.608x
// BigFloat(f32, i96)   13.119MFLOP/s |  1.764x
// BigFloat(f64, i64)   14.463MFLOP/s |  1.600x
// BigFloat(f64, i128)  12.942MFLOP/s |  1.788x

// f64
//   Thread time:  43.9ns
//   Cycles:       199.6 | 43.4ns
//   Instructions: 220.9
//   Branches:     47.18 | 11.66% miss
// BigFloat(f64, i64)
//   Thread time:  70.3ns
//   Cycles:       318.0 | 69.1ns
//   Instructions: 540.2
//   Branches:     93.41 | 1.58% miss

// ======
//  Exp2
// ======
// f32                 119.621MFLOP/s |  1.077x
// f64                 128.780MFLOP/s |  1.000x
// f128                 49.308MFLOP/s |  2.612x
// BigFloat(f32, i32)   81.116MFLOP/s |  1.588x
// BigFloat(f32, i96)   67.406MFLOP/s |  1.911x
// BigFloat(f64, i64)   81.385MFLOP/s |  1.582x
// BigFloat(f64, i128)  71.449MFLOP/s |  1.802x

// f64
//   Thread time:  7.89ns
//   Cycles:       35.7  | 7.77ns
//   Instructions: 23.4
//   Branches:     6.21  | 13.05% miss
// BigFloat(f64, i64)
//   Thread time:  12.5ns
//   Cycles:       56.5  | 12.3ns
//   Instructions: 61.0
//   Branches:     13.89 | 8.07% miss

// ======
//  Log2
// ======
// f32                   0.165GFLOP/s |  1.000x
// f64                   0.138GFLOP/s |  1.196x
// f128                  4.730MFLOP/s | 34.948x
// BigFloat(f32, i32)   73.630MFLOP/s |  2.245x
// BigFloat(f32, i96)   59.062MFLOP/s |  2.799x
// BigFloat(f64, i64)   80.503MFLOP/s |  2.053x
// BigFloat(f64, i128)  63.114MFLOP/s |  2.619x

// f64
//   Thread time:  7.33ns
//   Cycles:       33.3  | 7.24ns
//   Instructions: 45.5
//   Branches:     5.00  | 10.00% miss
// BigFloat(f64, i64)
//   Thread time:  13.3ns
//   Cycles:       57.1  | 12.4ns
//   Instructions: 89.5
//   Branches:     13.50 | 3.70% miss

// ==================
//  FormatScientific
// ==================
// f32                  37.547MFLOP/s |  1.000x
// f64                  32.072MFLOP/s |  1.171x
// f128                 10.737MFLOP/s |  3.497x
// BigFloat(f32, i32)    9.748MFLOP/s |  3.852x
// BigFloat(f32, i96)    8.512MFLOP/s |  4.411x
// BigFloat(f64, i64)    2.550MFLOP/s | 14.723x
// BigFloat(f64, i128)   2.402MFLOP/s | 15.630x

// f64
//   Thread time:  32.0ns
//   Cycles:       143.4 | 31.2ns
//   Instructions: 388.1
//   Branches:     34.73 | 3.16% miss
// BigFloat(f64, i64)
//   Thread time:  398ns
//   Cycles:       1803.8 | 392ns
//   Instructions: 4313.9
//   Branches:     172.19 | 2.62% miss

// =================
//  ParseScientific
// =================
// f32                  29.863MFLOP/s |  1.000x
// f64                  26.585MFLOP/s |  1.123x
// f128                 12.425MFLOP/s |  2.404x
// BigFloat(f32, i32)    8.331MFLOP/s |  3.585x
// BigFloat(f32, i96)    8.060MFLOP/s |  3.705x
// BigFloat(f64, i64)    2.283MFLOP/s | 13.082x
// BigFloat(f64, i128)   2.230MFLOP/s | 13.393x

// f64
//   Thread time:  38.1ns
//   Cycles:       173.0 | 37.6ns
//   Instructions: 365.6
//   Branches:     72.36 | 2.89% miss
// BigFloat(f64, i64)
//   Thread time:  443ns
//   Cycles:       2015.1 | 438ns
//   Instructions: 4806.0
//   Branches:     354.75 | 1.69% miss

pub fn main(init: std.process.Init) !void {
    try setCoreAffinity();

    var stdout_writer = Io.File.stdout().writer(init.io, &.{});
    const stdout = &stdout_writer.interface;

    const cpu_info = CpuInfo.init(init.io) catch |err| {
        std.debug.panic("unable to get CPU info: {t}\n", .{err});
    };
    stdout.print("Zig: {s}\n", .{@import("builtin").zig_version_string}) catch {};
    cpu_info.prettyPrint(stdout) catch {};

    bench("Addition", runAdd, 2, init.io, stdout, cpu_info) catch {};
    bench("Multiplication", runMul, 2, init.io, stdout, cpu_info) catch {};
    bench("Division", runDiv, 2, init.io, stdout, cpu_info) catch {};
    bench("Inverse", runInv, 1, init.io, stdout, cpu_info) catch {};
    bench("Power", runPow, 2, init.io, stdout, cpu_info) catch {};
    bench("Integer Power", runPowi, 1, init.io, stdout, cpu_info) catch {};
    bench("Exp2", runExp2, 1, init.io, stdout, cpu_info) catch {};
    bench("Log2", runLog2, 1, init.io, stdout, cpu_info) catch {};
    bench("FormatScientific", runFmt, 1, init.io, stdout, cpu_info) catch {};
    bench("ParseScientific", runParse, 1, init.io, stdout, cpu_info) catch {};
}

fn setCoreAffinity() !void {
    // TODO: which core is a p-core?
    // TODO: isolate other threads from this core
    switch (@import("builtin").os.tag) {
        .linux => {
            const set: @Int(.unsigned, linux.CPU_SETSIZE) = 1; // core 0 only
            try linux.sched_setaffinity(0, @ptrCast(&set));
        },
        else => @compileError("Unsupported OS"),
    }
}

fn AllocFn(T: type) type {
    return fn (type, usize, std.mem.Allocator) []T;
}
fn FreeFn(T: type) type {
    return fn (type, std.mem.Allocator, []T) void;
}
fn RunFn(T: type) type {
    return fn (type, []const T) void;
}

const CpuInfo = struct {
    name: []const u8,
    max_hz: u64,

    pub fn init(io: Io) !@This() {
        switch (@import("builtin").os.tag) {
            .linux => {},
            else => @compileError("Unsupported OS"),
        }

        const f = try Io.Dir.openFileAbsolute(io, "/proc/cpuinfo", .{});
        defer f.close(io);
        var line_buf: [4096]u8 = undefined;
        var reader = f.reader(io, &line_buf);

        const full_name = while (try reader.interface.takeDelimiter(':')) |key_full| {
            const key = std.mem.trim(u8, key_full, " \t\n");
            if (' ' != try reader.interface.takeByte()) { // Skip leading space
                return error.InvalidFormat;
            }

            if (std.mem.eql(u8, key, "model name")) {
                const value = try reader.interface.takeDelimiter('\n');
                break value orelse return error.InvalidFormat;
            } else {
                _ = try reader.interface.discardDelimiterInclusive('\n');
            }
        } else return error.InvalidFormat;

        const f2 = try Io.Dir.openFileAbsolute(
            io,
            "/sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_max_freq",
            .{},
        );
        defer f2.close(io);
        var max_khz_buf: [32]u8 = undefined;
        const max_khz_str = max_khz_buf[0..try f2.readPositionalAll(io, &max_khz_buf, 0)];
        const max_khz = std.fmt.parseInt(
            u64,
            std.mem.trimEnd(u8, max_khz_str, "\n"),
            10,
        ) catch return error.InvalidFormat;

        // Get rid of '@ X.XXGHz' suffix from CPU name
        const at_pos = std.mem.lastIndexOfScalar(u8, full_name, '@') orelse full_name.len;
        const name = std.mem.trim(u8, full_name[0..at_pos], " ");
        return CpuInfo{ .name = name, .max_hz = max_khz * 1000 };
    }

    pub fn prettyPrint(self: @This(), w: *Io.Writer) !void {
        var max_hz_buf: [64]u8 = undefined;
        const hz_str = std.fmt.bufPrint(&max_hz_buf, "{B:.2}", .{self.max_hz}) catch unreachable;
        try w.print("CPU: {s} @ {s}Hz\n", .{ self.name, std.mem.trimEnd(u8, hz_str, "B") });
    }
};

const Bench = struct {
    perf_fds: [perf_measurements.len]linux.fd_t,
    start_ts: Io.Timestamp,

    const clock: Io.Clock = .cpu_thread;

    const perf_measurements = [_]PERF.COUNT.HW{
        .CPU_CYCLES,
        .INSTRUCTIONS,
        .BRANCH_INSTRUCTIONS,
        .BRANCH_MISSES,
    };

    pub const Result = struct {
        thread_nanos: u64,
        cycles: usize,
        instructions: usize,
        branches: usize,
        branch_misses: usize,

        fn perOp(total: usize, op_count: u64) f64 {
            return @as(f64, @floatFromInt(total)) / @as(f64, @floatFromInt(op_count));
        }

        pub fn flops(result: Result, op_count: u64, cpu_hz: u64) u64 {
            return op_count * cpu_hz / @as(u64, @intCast(result.cycles));
        }

        pub fn prettyPrint(result: Result, w: *Io.Writer, op_count: u64, cpu_hz: u64) !void {
            try w.print("  Thread time:  {f}\n", .{
                smallDuration(perOp(result.thread_nanos, op_count)),
            });

            const cycles_as_nanos = perOp(result.cycles, op_count) * std.time.ns_per_s / @as(f64, @floatFromInt(cpu_hz));
            try w.print("  Cycles:       {d:<5.1} | {f}\n", .{
                perOp(result.cycles, op_count),
                smallDuration(cycles_as_nanos),
            });

            try w.print("  Instructions: {d:.1}\n", .{perOp(result.instructions, op_count)});

            const branch_miss_rate = if (result.branches == 0)
                0.0
            else
                @as(f64, @floatFromInt(result.branch_misses)) / @as(f64, @floatFromInt(result.branches));
            try w.print("  Branches:     {d:<5.2} | {d:.2}% miss\n", .{
                perOp(result.branches, op_count),
                branch_miss_rate * 100.0,
            });
        }
    };

    pub fn init() @This() {
        var self = Bench{
            .perf_fds = @splat(-1),
            .start_ts = undefined,
        };
        for (perf_measurements, &self.perf_fds) |measurement, *perf_fd| {
            var attr: linux.perf_event_attr = .{
                .type = PERF.TYPE.HARDWARE,
                .config = @backingInt(measurement),
                .flags = .{
                    .disabled = true,
                    .exclude_kernel = true,
                    .exclude_hv = true,
                },
            };
            perf_fd.* = std.posix.perf_event_open(&attr, 0, -1, self.perf_fds[0], PERF.FLAG.FD_CLOEXEC) catch |err| {
                std.debug.panic("unable to open perf event: {t}\n", .{err});
            };
        }
        return self;
    }

    pub fn start(self: *@This(), io: Io) void {
        self.start_ts = .now(io, clock);
        _ = linux.ioctl(self.perf_fds[0], PERF.EVENT_IOC.RESET, PERF.IOC_FLAG_GROUP);
        _ = linux.ioctl(self.perf_fds[0], PERF.EVENT_IOC.ENABLE, PERF.IOC_FLAG_GROUP);
    }

    pub fn stop(self: *@This(), io: Io) Result {
        _ = linux.ioctl(self.perf_fds[0], PERF.EVENT_IOC.DISABLE, PERF.IOC_FLAG_GROUP);
        const res = Result{
            .thread_nanos = @intCast(self.start_ts.untilNow(io, clock).toNanoseconds()),
            .cycles = readPerfFd(self.perf_fds[0]),
            .instructions = readPerfFd(self.perf_fds[1]),
            .branches = readPerfFd(self.perf_fds[2]),
            .branch_misses = readPerfFd(self.perf_fds[3]),
        };

        for (&self.perf_fds) |*perf_fd| {
            // Seems to work lol
            Io.File.close(.{ .handle = perf_fd.*, .flags = .{ .nonblocking = false } }, io);
            perf_fd.* = -1;
        }
        return res;
    }

    fn readPerfFd(fd: linux.fd_t) usize {
        var result: usize = 0;
        const n = std.posix.read(fd, std.mem.asBytes(&result)) catch |err| {
            std.debug.panic("unable to read perf fd: {t}\n", .{err});
        };
        std.safety.assert(n == @sizeOf(usize));
        return result;
    }
};

fn typeName(T: type) []const u8 {
    if (comptime isFloat(T)) {
        return std.fmt.comptimePrint("{}", .{T});
    } else {
        return std.fmt.comptimePrint(
            "BigFloat({}, {})",
            .{ @FieldType(T, "significand"), @FieldType(T, "exponent") },
        );
    }
}

fn getAllocFree(T: type) struct { AllocFn(T), FreeFn(T) } {
    return switch (T) {
        []const u8 => .{ allocStrings, freeStrings },
        else => .{ allocFloats, freeFloats },
    };
}

fn formatSmallDuration(nanos: f64, w: *Io.Writer) !void {
    if (nanos >= 100) {
        try w.print("{f}", .{Io.Duration.fromNanoseconds(@intFromFloat(nanos))});
    } else if (nanos >= 10) {
        try w.print("{d:.1}ns", .{nanos});
    } else {
        try w.print("{d:.2}ns", .{nanos});
    }
}

fn smallDuration(nanos: f64) std.fmt.Alt(f64, formatSmallDuration) {
    return .{ .data = nanos };
}

fn iterCount(
    T: type,
    InputT: type,
    comptime run: RunFn(InputT),
    comptime args_per_run: usize,
    io: Io,
    target_ns: u64,
) u64 {
    var iters: u64 = 1;

    const allocator = std.heap.page_allocator;
    const alloc, const free = getAllocFree(InputT);
    const args = alloc(T, args_per_run, allocator);
    defer free(T, allocator, args);

    // Find rough number of iterations needed to take at least 10ms
    const ns_taken: u64 = while (true) : (iters *= 2) {
        const start: Io.Timestamp = .now(io, .real);
        for (0..iters) |_| {
            run(T, args);
        }
        const time_taken = start.untilNow(io, .real);
        const time_limit = 10 * std.time.ns_per_ms;
        // Prevent overflow
        if (time_taken.toNanoseconds() >= time_limit or iters *% 2 < iters) {
            break @intCast(time_taken.toNanoseconds());
        }
    };

    // Extrapolate to target_ns
    return (iters * target_ns) / ns_taken;
}

fn bench(
    comptime name: []const u8,
    comptime run: anytype,
    comptime args_per_run: usize,
    io: Io,
    w: *Io.Writer,
    cpu_info: CpuInfo,
) !void {
    try w.print(
        \\
        \\{1s}
        \\ {0s}
        \\{1s}
        \\
    , .{ name, @as([name.len + 2]u8, @splat('=')) });

    var debug_allocator: std.heap.DebugAllocator(.{}) = .init;
    defer _ = debug_allocator.deinit();
    const allocator = debug_allocator.allocator();

    const types = [_]type{
        f32,
        f64,
        f128,
        BigFloat(f32, i32),
        BigFloat(f32, i96),
        BigFloat(f64, i64),
        BigFloat(f64, i128),
    };
    var iter_counts: [types.len]u64 = undefined;
    var results: [types.len]Bench.Result = undefined;

    const InputSlice = @typeInfo(@TypeOf(run)).@"fn".param_types[1];
    inline for (types, 0..) |T, i| {
        const InputT = if (InputSlice) |IS| @typeInfo(IS).pointer.child else T;
        const alloc, const free = getAllocFree(InputT);

        iter_counts[i] = iterCount(T, InputT, run, args_per_run, io, 100 * std.time.ns_per_ms);
        const data = alloc(T, iter_counts[i] * args_per_run, allocator);
        defer free(T, allocator, data);
        var b: Bench = .init();

        run(T, data); // Warmup
        b.start(io);
        run(T, data); // Actual run
        results[i] = b.stop(io);
    }

    const base_flops = @max(
        results[0].flops(iter_counts[0], cpu_info.max_hz),
        results[1].flops(iter_counts[1], cpu_info.max_hz),
    );
    inline for (types, 0..) |T, i| {
        const flops = results[i].flops(iter_counts[i], cpu_info.max_hz);
        var flops_buf: [9]u8 = undefined;
        const flops_str = std.fmt.bufPrint(&flops_buf, "{B:.3}", .{flops}) catch unreachable;

        try w.print("{s:<19} {s:>8}FLOP/s | {d:>6.3}x\n", .{
            typeName(T),
            flops_str[0 .. flops_str.len - 1],
            @as(f64, @floatFromInt(base_flops)) / @as(f64, @floatFromInt(flops)),
        });
    }

    try w.print("\n{s}\n", .{typeName(types[1])});
    try results[1].prettyPrint(w, iter_counts[1], cpu_info.max_hz);
    try w.print("{s}\n", .{typeName(types[5])});
    try results[5].prettyPrint(w, iter_counts[5], cpu_info.max_hz);
}

fn isFloat(T: type) bool {
    return @typeInfo(T) == .float;
}

/// Returns a random float evenly distributed in the range [1, 2) or (-2, -1].
fn randomSignificand(T: type, rng: std.Random) T {
    const C = @Int(.unsigned, @typeInfo(T).float.bits);

    // Mantissa
    var repr: C = rng.int(@Int(.unsigned, float.mantissaBits(T)));
    // Explicit bit is always 1
    if (float.mantissaBits(T) != float.fractionalBits(T)) {
        repr |= @as(C, 1) << float.fractionalBits(T);
    }
    // Exponent is always 0
    repr |= float.exponentMax(T) << float.mantissaBits(T);
    // Sign
    repr |= @as(C, rng.int(u1)) << (@typeInfo(T).float.bits - 1);

    return @bitCast(repr);
}

fn randomFloat(T: type, rng: std.Random) T {
    if (comptime isFloat(T)) {
        var f: T = undefined;
        while (true) {
            rng.bytes(std.mem.asBytes(&f));
            if (float.isFinite(f)) return f;
        }
    } else {
        return .init(randomFloat(@FieldType(T, "significand"), rng));
    }
}

fn allocFloats(T: type, n: usize, allocator: std.mem.Allocator) []T {
    const floats = allocator.alloc(T, n) catch @panic("OOM");
    var rng: std.Random.Xoshiro256 = .init(123456789_850_907);
    for (floats) |*f| {
        f.* = randomFloat(T, rng.random());
    }
    return floats;
}

fn formatLength(comptime T: type) usize {
    return switch (@typeInfo(T)) {
        .float => std.fmt.float.bufferSize(.scientific, T),
        // Assumes a BigFloat type
        .@"struct" => T.maxFormatLength(.{ .mode = .scientific }),
        else => @compileError("Unsupported type"),
    };
}

fn allocStrings(T: type, n: usize, allocator: std.mem.Allocator) [][]const u8 {
    const strings = allocator.alloc([]const u8, n) catch @panic("OOM");
    var buf = std.ArrayList(u8).initCapacity(allocator, n * formatLength(T)) catch @panic("OOM");

    var rng: std.Random.Xoshiro256 = .init(123456789_850_907);
    for (strings) |*s| {
        const f = randomFloat(T, rng.random());

        const start = buf.unusedCapacitySlice().ptr;
        buf.print(allocator, "{e}", .{f}) catch @panic("failed to print float");
        const len = buf.unusedCapacitySlice().ptr - start;
        s.* = start[0..len];
    }

    return strings;
}

fn freeFloats(T: type, allocator: std.mem.Allocator, arr: []T) void {
    allocator.free(arr);
}

fn freeStrings(T: type, allocator: std.mem.Allocator, arr: [][]const u8) void {
    var buf = arr[0];
    buf.len = arr.len * formatLength(T);
    allocator.free(buf);
    allocator.free(arr);
}

inline fn batchRun(
    comptime runOne: anytype,
    comptime args_per_run: usize,
    comptime batch_size: usize,
    data: anytype,
) void {
    comptime std.safety.assert(batch_size % args_per_run == 0);
    var args = data;

    while (args.len >= batch_size) {
        inline for (0..batch_size / args_per_run) |i| {
            const f = runOne(args[i * args_per_run ..][0..args_per_run]);
            std.mem.doNotOptimizeAway(f);
        }
        args = args[batch_size..];
    }

    // Remainder
    for (0..args.len / args_per_run) |i| {
        const f = runOne(args[i * args_per_run ..][0..args_per_run]);
        std.mem.doNotOptimizeAway(f);
    }
}

fn runAdd(T: type, data: []const T) void {
    const runOne = (struct {
        inline fn runOne(args: *const [2]T) T {
            return if (comptime isFloat(T))
                args[0] + args[1]
            else
                args[0].add(args[1]);
        }
    }).runOne;
    batchRun(runOne, 2, 256, data);
}

fn runMul(T: type, data: []const T) void {
    const runOne = (struct {
        inline fn runOne(args: *const [2]T) T {
            return if (comptime isFloat(T))
                args[0] * args[1]
            else
                args[0].mul(args[1]);
        }
    }).runOne;
    batchRun(runOne, 2, 256, data);
}

fn runDiv(T: type, data: []const T) void {
    const runOne = (struct {
        inline fn runOne(args: *const [2]T) T {
            return if (comptime isFloat(T))
                args[0] / args[1]
            else
                args[0].div(args[1]);
        }
    }).runOne;
    batchRun(runOne, 2, 256, data);
}

fn runInv(T: type, data: []const T) void {
    const runOne = (struct {
        inline fn runOne(args: *const [1]T) T {
            return if (comptime isFloat(T))
                1.0 / args[0]
            else
                args[0].inv();
        }
    }).runOne;
    batchRun(runOne, 1, 256, data);
}

fn runPow(T: type, data: []const T) void {
    const runOne = (struct {
        inline fn runOne(args: *const [2]T) T {
            if (comptime isFloat(T)) {
                // TODO: change this out when std.math.pow is implemented for f16/f80/f128
                const F = switch (T) {
                    f16, f32 => f32,
                    f64, f80, f128 => f64,
                    else => unreachable,
                };
                return std.math.pow(F, @floatCast(args[0]), @floatCast(args[1]));
            } else {
                return args[0].pow(args[1]);
            }
        }
    }).runOne;
    batchRun(runOne, 2, 2, data);
}

fn runPowi(T: type, data: []const T) void {
    const powi = (struct {
        inline fn powi(base: T, power: i32) T {
            if (comptime isFloat(T)) {
                // TODO: change this out when std.math.pow is implemented for f16/f80/f128
                const F = switch (T) {
                    f16, f32 => f32,
                    f64, f80, f128 => f64,
                    else => unreachable,
                };
                return std.math.pow(F, @floatCast(base), @floatFromInt(power));
            } else {
                return base.powi(power);
            }
        }
    }).powi;

    const powers = comptime blk: {
        var ps: [256]i32 = undefined;
        @setEvalBranchQuota(100 * ps.len);
        var rng: std.Random.Xoshiro256 = .init(123);
        for (&ps) |*p| {
            const power = rng.random().floatNorm(f64) * 1_000 + 0.5;
            p.* = @intFromFloat(power);
        }
        break :blk ps;
    };

    var args = data;
    while (args.len >= powers.len) {
        inline for (0..powers.len) |i| {
            const f = powi(args[i], powers[i]);
            std.mem.doNotOptimizeAway(f);
        }
        args = args[powers.len..];
    }

    // Remainder
    for (0..args.len) |i| {
        const f = powi(args[i], powers[i]);
        std.mem.doNotOptimizeAway(f);
    }
}

fn runExp2(T: type, data: []const T) void {
    const runOne = (struct {
        inline fn runOne(args: *const [1]T) T {
            return if (comptime isFloat(T))
                @exp2(args[0])
            else
                args[0].exp2();
        }
    }).runOne;
    batchRun(runOne, 1, 256, data);
}

fn runLog2(T: type, data: []const T) void {
    const runOne = (struct {
        inline fn runOne(args: *const [1]T) T {
            return if (comptime isFloat(T))
                @log2(args[0])
            else
                args[0].log2();
        }
    }).runOne;
    batchRun(runOne, 1, 256, data);
}

fn runFmt(T: type, data: []const T) void {
    const runOne = (struct {
        inline fn runOne(args: *const [1]T) u64 {
            var w: Io.Writer.Discarding = .init(&.{});
            w.writer.print("{e}", .{args[0]}) catch unreachable;
            return w.count;
        }
    }).runOne;
    batchRun(runOne, 1, 1, data);
}

fn runParse(T: type, data: []const []const u8) void {
    const runOne = (struct {
        inline fn runOne(args: *const [1][]const u8) T {
            const f = if (comptime isFloat(T))
                std.fmt.parseFloat(T, args[0])
            else
                T.parse(args[0]);
            return f catch {
                // Using the unreachable keyword would tell the compiler that parsing never fails,
                // but we don't want any optimizations based on that assumption.
                @branchHint(.cold);
                @panic("unreachable");
            };
        }
    }).runOne;
    batchRun(runOne, 1, 1, data);
}
