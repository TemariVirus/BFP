// TODO: pin core affinity to a p-core
const std = @import("std");
const Io = std.Io;
const math = std.math;
const linux = std.os.linux;
const PERF = linux.PERF;

const BigFloat = @import("BFP").BigFloat;

// Note: The instruction counts for extremely lightweight benchmarks are inflated
// from having to load the data. (E.g., f64 addition is only 1 instruction, but was recorded as 3)
//
// Zig: 0.17.1
// CPU: Intel(R) Core(TM) i7-8700 CPU @ 4.60GHz

// ==========
//  Addition
// ==========
// f32                   1.598GFLOP/s |  1.000x
// f64                   1.119GFLOP/s |  1.428x
// f128                 72.024MFLOP/s | 22.184x
// BigFloat(f32, i32)  112.927MFLOP/s | 14.148x
// BigFloat(f32, i96)   89.970MFLOP/s | 17.759x
// BigFloat(f64, i64)  125.715MFLOP/s | 12.709x
// BigFloat(f64, i128)  94.643MFLOP/s | 16.882x

// f64
//   Thread time:  0.91ns
//   Cycles:       4.1   | 0.89ns
//   Instructions: 3.0
//   Branches:     0.01  | 0.00% miss
// BigFloat(f64, i64)
//   Thread time:  8.10ns
//   Cycles:       36.6  | 7.95ns
//   Instructions: 50.1
//   Branches:     11.40 | 4.88% miss

// ================
//  Multiplication
// ================
// f32                   0.429GFLOP/s |  1.883x
// f64                   0.807GFLOP/s |  1.000x
// f128                 57.029MFLOP/s | 14.149x
// BigFloat(f32, i32)    0.319GFLOP/s |  2.532x
// BigFloat(f32, i96)    0.264GFLOP/s |  3.051x
// BigFloat(f64, i64)    0.271GFLOP/s |  2.982x
// BigFloat(f64, i128)   0.182GFLOP/s |  4.433x

// f64
//   Thread time:  1.26ns
//   Cycles:       5.7   | 1.24ns
//   Instructions: 3.0
//   Branches:     0.01  | 0.00% miss
// BigFloat(f64, i64)
//   Thread time:  3.77ns
//   Cycles:       17.0  | 3.70ns
//   Instructions: 41.0
//   Branches:     5.01  | 0.00% miss

// ==========
//  Division
// ==========
// f32                   0.354GFLOP/s |  1.778x
// f64                   0.628GFLOP/s |  1.000x
// f128                 23.228MFLOP/s | 27.055x
// BigFloat(f32, i32)    0.342GFLOP/s |  1.837x
// BigFloat(f32, i96)    0.225GFLOP/s |  2.793x
// BigFloat(f64, i64)    0.229GFLOP/s |  2.749x
// BigFloat(f64, i128)   0.154GFLOP/s |  4.069x

// f64
//   Thread time:  1.62ns
//   Cycles:       7.3   | 1.59ns
//   Instructions: 3.0
//   Branches:     0.01  | 0.00% miss
// BigFloat(f64, i64)
//   Thread time:  4.44ns
//   Cycles:       20.1  | 4.37ns
//   Instructions: 41.0
//   Branches:     5.01  | 0.00% miss

// =========
//  Inverse
// =========
// f32                   0.897GFLOP/s |  1.097x
// f64                   0.984GFLOP/s |  1.000x
// f128                 27.378MFLOP/s | 35.946x
// BigFloat(f32, i32)    0.612GFLOP/s |  1.609x
// BigFloat(f32, i96)    0.338GFLOP/s |  2.913x
// BigFloat(f64, i64)    0.513GFLOP/s |  1.917x
// BigFloat(f64, i128)   0.376GFLOP/s |  2.618x

// f64
//   Thread time:  1.04ns
//   Cycles:       4.7   | 1.02ns
//   Instructions: 2.0
//   Branches:     0.00  | 0.01% miss
// BigFloat(f64, i64)
//   Thread time:  1.98ns
//   Cycles:       9.0   | 1.95ns
//   Instructions: 19.0
//   Branches:     3.00  | 0.00% miss

// =======
//  Power
// =======
// f32                  37.886MFLOP/s |  1.159x
// f64                  43.927MFLOP/s |  1.000x
// f128                 49.747MFLOP/s |  0.883x
// BigFloat(f32, i32)   26.091MFLOP/s |  1.684x
// BigFloat(f32, i96)   23.585MFLOP/s |  1.863x
// BigFloat(f64, i64)   26.324MFLOP/s |  1.669x
// BigFloat(f64, i128)  23.206MFLOP/s |  1.893x

// f64
//   Thread time:  23.1ns
//   Cycles:       104.7 | 22.8ns
//   Instructions: 140.0
//   Branches:     27.04 | 4.47% miss
// BigFloat(f64, i64)
//   Thread time:  38.7ns
//   Cycles:       174.7 | 38.0ns
//   Instructions: 205.2
//   Branches:     30.95 | 4.52% miss

// ===============
//  Integer Power
// ===============
// f32                  20.741MFLOP/s |  1.129x
// f64                  23.408MFLOP/s |  1.000x
// f128                 49.541MFLOP/s |  0.473x
// BigFloat(f32, i32)   14.577MFLOP/s |  1.606x
// BigFloat(f32, i96)   13.153MFLOP/s |  1.780x
// BigFloat(f64, i64)   14.787MFLOP/s |  1.583x
// BigFloat(f64, i128)  13.721MFLOP/s |  1.706x

// f64
//   Thread time:  44.0ns
//   Cycles:       196.5 | 42.7ns
//   Instructions: 221.9
//   Branches:     47.18 | 10.84% miss
// BigFloat(f64, i64)
//   Thread time:  68.8ns
//   Cycles:       311.1 | 67.6ns
//   Instructions: 530.8
//   Branches:     91.41 | 0.67% miss

// ======
//  Exp2
// ======
// f32                 121.023MFLOP/s |  1.056x
// f64                 127.851MFLOP/s |  1.000x
// f128                 48.446MFLOP/s |  2.639x
// BigFloat(f32, i32)   81.959MFLOP/s |  1.560x
// BigFloat(f32, i96)   67.515MFLOP/s |  1.894x
// BigFloat(f64, i64)   84.337MFLOP/s |  1.516x
// BigFloat(f64, i128)  69.703MFLOP/s |  1.834x

// f64
//   Thread time:  8.03ns
//   Cycles:       36.0  | 7.82ns
//   Instructions: 23.4
//   Branches:     6.21  | 13.08% miss
// BigFloat(f64, i64)
//   Thread time:  12.2ns
//   Cycles:       54.5  | 11.9ns
//   Instructions: 59.9
//   Branches:     13.59 | 8.49% miss

// ======
//  Log2
// ======
// f32                   0.164GFLOP/s |  1.000x
// f64                   0.138GFLOP/s |  1.190x
// f128                  5.040MFLOP/s | 32.603x
// BigFloat(f32, i32)   76.473MFLOP/s |  2.149x
// BigFloat(f32, i96)   61.060MFLOP/s |  2.691x
// BigFloat(f64, i64)   85.426MFLOP/s |  1.923x
// BigFloat(f64, i128)  59.936MFLOP/s |  2.741x

// f64
//   Thread time:  7.31ns
//   Cycles:       33.3  | 7.24ns
//   Instructions: 45.5
//   Branches:     5.00  | 10.00% miss
// BigFloat(f64, i64)
//   Thread time:  11.8ns
//   Cycles:       53.8  | 11.7ns
//   Instructions: 79.5
//   Branches:     11.51 | 4.38% miss

// ==================
//  FormatScientific
// ==================
// f32                  21.483MFLOP/s |  1.000x
// f64                  18.892MFLOP/s |  1.137x
// f128                  1.757MFLOP/s | 12.225x
// BigFloat(f32, i32)    3.746MFLOP/s |  5.735x
// BigFloat(f32, i96)    3.972MFLOP/s |  5.409x
// BigFloat(f64, i64)    0.717MFLOP/s | 29.971x
// BigFloat(f64, i128)   0.742MFLOP/s | 28.954x

// f64
//   Thread time:  53.8ns
//   Cycles:       243.5 | 52.9ns
//   Instructions: 614.1
//   Branches:     67.97 | 3.23% miss
// BigFloat(f64, i64)
//   Thread time:  1.41us
//   Cycles:       6417.5 | 1.395us
//   Instructions: 13324.8
//   Branches:     430.67 | 14.62% miss

// =================
//  ParseScientific
// =================
// f32                  29.941MFLOP/s |  1.000x
// f64                  27.278MFLOP/s |  1.098x
// f128                  0.906kFLOP/s | 33047.081x
// BigFloat(f32, i32)    3.909MFLOP/s |  7.659x
// BigFloat(f32, i96)    3.797MFLOP/s |  7.884x
// BigFloat(f64, i64)    0.678MFLOP/s | 44.173x
// BigFloat(f64, i128)   0.667MFLOP/s | 44.905x

// f64
//   Thread time:  37.1ns
//   Cycles:       168.6 | 36.7ns
//   Instructions: 392.8
//   Branches:     61.00 | 3.22% miss
// BigFloat(f64, i64)
//   Thread time:  1.495us
//   Cycles:       6786.5 | 1.475us
//   Instructions: 13876.8
//   Branches:     611.70 | 10.91% miss

pub fn main(init: std.process.Init) !void {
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
        std.debug.assert(n == @sizeOf(usize));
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
        BigFloat(.{ .Significand = f32, .Exponent = i32, .bake_render = true }),
        BigFloat(.{ .Significand = f32, .Exponent = i96, .bake_render = true }),
        BigFloat(.{ .Significand = f64, .Exponent = i64, .bake_render = true }),
        BigFloat(.{ .Significand = f64, .Exponent = i128, .bake_render = true }),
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
    var repr: C = rng.int(@Int(.unsigned, math.floatMantissaBits(T)));
    // Explicit bit is always 1
    if (math.floatMantissaBits(T) != math.floatFractionalBits(T)) {
        repr |= @as(C, 1) << math.floatFractionalBits(T);
    }
    // Exponent is always 0
    repr |= math.floatExponentMax(T) << math.floatMantissaBits(T);
    // Sign
    repr |= @as(C, rng.int(u1)) << (@typeInfo(T).float.bits - 1);

    return @bitCast(repr);
}

fn randomFloat(T: type, rng: std.Random) T {
    if (comptime isFloat(T)) {
        var f: T = undefined;
        while (true) {
            rng.bytes(std.mem.asBytes(&f));
            if (math.isFinite(f)) return f;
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

fn allocStrings(T: type, n: usize, allocator: std.mem.Allocator) [][]const u8 {
    const chars_per_float = @bitSizeOf(T);
    const strings = allocator.alloc([]const u8, n) catch @panic("OOM");
    var buf = std.ArrayList(u8).initCapacity(allocator, n * chars_per_float) catch @panic("OOM");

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
    buf.len = arr.len * @bitSizeOf(T);
    allocator.free(buf);
    allocator.free(arr);
}

inline fn batchRun(
    comptime runOne: anytype,
    comptime args_per_run: usize,
    comptime batch_size: usize,
    data: anytype,
) void {
    comptime std.debug.assert(batch_size % args_per_run == 0);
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
                return math.pow(F, @floatCast(args[0]), @floatCast(args[1]));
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
                return math.pow(F, @floatCast(base), @floatFromInt(power));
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
