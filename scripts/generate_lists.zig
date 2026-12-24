const std = @import("std");
const float = std.math.float;
const Io = std.Io;
const Allocator = std.mem.Allocator;

const Hasher = std.crypto.hash.Blake3;
const Hash = [Hasher.digest_length]u8;
const BigFloat = @import("BFP").BigFloat;

const TestOp = enum {
    inv,
    exp2,
    log2,
    add,
    sub,
    mul,
    div,
    pow,

    pub fn argCount(op: TestOp) usize {
        return switch (op) {
            .inv, .exp2, .log2 => 1,
            .add, .sub, .mul, .div, .pow => 2,
        };
    }

    pub fn apply(comptime op: TestOp, args: anytype) std.meta.Child(@TypeOf(args)) {
        return switch (op) {
            .inv => args[0].inv(),
            .exp2 => args[0].exp2(),
            .log2 => args[0].log2(),
            .add => args[0].add(args[1]),
            .sub => args[0].sub(args[1]),
            .mul => args[0].mul(args[1]),
            .div => args[0].div(args[1]),
            .pow => args[0].pow(args[1]),
        };
    }
};

// TODO: use fuzzer to generate this?
pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const io = init.io;

    const args = try init.minimal.args.toSlice(arena);
    if (args.len < 3) {
        return error.MissingArgs;
    }
    const expected_hash = args[1];
    const working_path = args[2];

    try Io.Dir.deleteTree(.cwd(), io, working_path);
    const dir = try Io.Dir.createDirPathOpen(.cwd(), io, working_path, .{});
    defer dir.close(io);

    var hashes: [3 * @typeInfo(TestOp).@"enum".field_values.len]Hash = undefined;
    var hashes_idx: usize = 0;
    var wait_grp: Io.Group = .init;
    defer wait_grp.cancel(io);
    inline for (.{
        BigFloat(f32, i32),
        BigFloat(f64, i64),
        BigFloat(f128, i64),
    }) |BF| {
        inline for (@typeInfo(TestOp).@"enum".field_values) |op| {
            wait_grp.async(
                io,
                generateTask(BF, @fromBackingInt(op)),
                .{ io, init.gpa, dir, &hashes[hashes_idx] },
            );
            hashes_idx += 1;
        }
    }
    std.safety.assert(hashes_idx == hashes.len);
    try wait_grp.await(io);

    var hash_bytes: Hash = undefined;
    Hasher.hash(@ptrCast(&hashes), &hash_bytes, .{});
    var hash_buf: [44]u8 = undefined;
    const actual_hash = try std.mem.print(&hash_buf, "{b64}", .{hash_bytes});
    if (!std.mem.eql(u8, expected_hash, actual_hash)) {
        std.debug.panic("expected lists hash {s}, found {s}\n", .{ expected_hash, actual_hash });
    }
}

fn generateTask(comptime BF: type, comptime op: TestOp) fn (Io, Allocator, Io.Dir, *Hash) void {
    return (struct {
        fn closure(io: Io, allocator: Allocator, dir: Io.Dir, hash: *Hash) void {
            generate(BF, op, io, allocator, dir, hash) catch |err| {
                if (err == Io.Cancelable.Canceled) return;

                std.debug.panic("generate() failed with error: {t}\n", .{err});
            };
        }
    }).closure;
}

fn generate(
    comptime BF: type,
    comptime op: TestOp,
    io: Io,
    allocator: Allocator,
    dir: Io.Dir,
    hash: *Hash,
) !void {
    var name_buf: [64]u8 = undefined;
    const name = std.fmt.bufPrint(&name_buf, "{s}-{}.zig", .{ @tagName(op), @FieldType(BF, "significand") }) catch unreachable;
    const file = try dir.createFile(io, name, .{ .truncate = true });
    defer file.close(io);

    const file_buf = try allocator.alloc(u8, 64 * 1024);
    defer allocator.free(file_buf);
    var file_writer = file.writer(io, &.{});
    var hashed_writer = file_writer.interface.hashed(Hasher.init(.{}), file_buf);
    const writer = &hashed_writer.writer;

    var chacha: std.Random.ChaCha = .init("おかころは不滅！😾🐶".*);
    const rng = chacha.random();

    const COUNT = 5000;
    try bigFloatDecl(writer, BF);
    try writer.print(
        \\
        \\pub const values: []const [{d}]BF = blk: {{
        \\    @setEvalBranchQuota({d});
        \\    break :blk &.{{
        \\
    , .{ op.argCount() + 1, 100 * COUNT });
    for (0..COUNT) |_| {
        var args: [op.argCount()]BF = undefined;
        try writer.print("        [_]BF{{ ", .{});
        for (0..op.argCount()) |i| {
            var bf = nextValue(BF, rng);
            switch (op) {
                .exp2 => {
                    // Use smaller values for more variation in result
                    bf.value = @floatCast(rng.floatNorm(f64) * 1024 * 1024);
                },
                .log2 => {
                    bf.value = @abs(bf.value);
                },
                .pow => {
                    // Use smaller values for more variation in result
                    if (i == 0) {
                        bf.value = @floatCast(rng.floatNorm(f64) * 1024);
                        bf.value = @abs(bf.value);
                    } else {
                        bf.value = @floatCast(rng.floatNorm(f64) * 1024);
                    }
                },
                else => {},
            }

            args[i] = .init(bf.value);
            try writer.print("{f}, ", .{bf});
        }
        try printBigFloat(writer, op.apply(args));
        try writer.print(" }},\n", .{});
    }
    try writer.print(
        \\    }};
        \\}};
        \\
    , .{});

    try writer.flush();
    try file_writer.end();
    hashed_writer.hasher.final(hash);
}

fn bigFloatDecl(w: *Io.Writer, comptime BF: type) Io.Writer.Error!void {
    try w.print(
        \\pub const BF = @import("BFP").BigFloat({}, {});
        \\
    , .{ @FieldType(BF, "significand"), @FieldType(BF, "exponent") });
}

/// Each bit pattern (except NaNs and pseudo-infinities) is equally likely.
fn randomFloat(comptime F: type, rng: std.Random) F {
    const C = @Int(.unsigned, @typeInfo(F).float.bits);
    const smallest_inf: C = @bitCast(float.construct(F, float.exponentMax(F) + 1, 0));
    const sign = @intFromBool(rng.boolean());
    const bits = rng.uintAtMost(C, smallest_inf);
    if (bits == smallest_inf) {
        return switch (sign) {
            0 => float.inf(F),
            1 => -float.inf(F),
        };
    }
    return @bitCast((@as(C, sign) << (@typeInfo(F).float.bits - 1)) | bits);
}

fn BigFloatValue(comptime BF: type) type {
    const S = @FieldType(BF, "significand");
    return struct {
        value: S,

        pub fn format(self: @This(), w: *Io.Writer) Io.Writer.Error!void {
            if (float.isPositiveInf(self.value)) {
                try w.print(".init(std.math.inf({}))", .{S});
            } else if (float.isNegativeInf(self.value)) {
                try w.print(".init(-std.math.inf({}))", .{S});
            } else {
                try w.print(".init(@as({}, {x}))", .{ S, self.value });
            }
        }
    };
}

fn nextValue(comptime BF: type, rng: std.Random) BigFloatValue(BF) {
    return .{ .value = randomFloat(@FieldType(BF, "significand"), rng) };
}

fn printBigFloat(w: *Io.Writer, bf: anytype) Io.Writer.Error!void {
    if (bf.isNan()) {
        try w.writeAll(".nan");
    } else if (float.isPositiveInf(bf.significand)) {
        try w.writeAll(".inf");
    } else if (float.isNegativeInf(bf.significand)) {
        try w.writeAll(".inf.neg()");
    } else {
        try w.print("{any}", .{bf});
    }
}
