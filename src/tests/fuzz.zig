const std = @import("std");
const math = std.math;
const float = math.float;
const testing = std.testing;

const BigFloat = @import("../root.zig").BigFloat;
const utils = @import("utils.zig");

fn getNonsubnormal(comptime F: type, smith: *testing.Smith) F {
    const Repr = float.Repr(F).Normalized;
    const E = @Int(.unsigned, float.exponentBits(F));
    return (Repr{
        .fraction = smith.value(Repr.Fraction),
        .exponent = smith.valueRangeAtMost(E, 1, std.math.maxInt(E)),
    }).reconstruct(smith.value(float.Sign));
}

// TODO: run fuzz tests in CI
const TestOp = enum {
    // Unary
    inv,
    exp2,
    log2,

    // Binary
    add,
    sub,
    mul,
    div,
    pow,
};

fn FuzzContext(BF: type, comptime op: TestOp) type {
    const F = @FieldType(BF, "significand");
    const arg_count = switch (op) {
        .inv, .exp2, .log2 => 1,
        .add, .sub, .mul, .div, .pow => 2,
    };

    return struct {
        fn isEquivalent(a: F, b: F) bool {
            if (float.isNan(a)) {
                return float.isNan(b);
            } else {
                return a == b;
            }
        }

        fn isApproxEquivalent(a: F, b: F) bool {
            if (float.isNan(a)) {
                return float.isNan(b);
            } else {
                switch (op) {
                    // Our pow isn't very accurate :(
                    .pow => return math.approxEqRel(F, a, b, switch (F) {
                        f16, f32 => 9e-2,
                        f64 => 1e-10,
                        f80 => 1e-15,
                        f128 => 1e-26,
                        else => unreachable,
                    }),
                    else => {},
                }
                return math.approxEqRel(F, a, b, switch (F) {
                    f16 => 1e-3,
                    f32 => 1e-6,
                    f64 => 1e-11,
                    f80 => 1e-16,
                    f128 => 1e-27,
                    else => unreachable,
                });
            }
        }

        fn expect(args: [arg_count]F, expected: F, actual: BF) !void {
            const actual_f = actual.toFloat(F);
            const check = switch (op) {
                .inv, .add, .sub, .mul, .div => isEquivalent,
                .exp2, .log2, .pow => isApproxEquivalent,
            };
            if (check(expected, actual_f)) return;

            std.debug.print("BigFloat type: {}\nexpected {t}(", .{
                @TypeOf(actual),
                op,
            });
            std.debug.print("{e}", .{args[0]});
            for (args[1..]) |arg| {
                std.debug.print(", {e}", .{arg});
            }
            std.debug.print(") = {e}, found {e}\n", .{
                expected,
                actual_f,
            });
            return error.UnexpectedTestResult;
        }

        fn applyF(args: [arg_count]F) F {
            return switch (op) {
                .inv => 1.0 / args[0],
                .exp2 => @import("../exp2.zig").exp2(args[0], true),
                .log2 => @import("../log2.zig").log2(args[0]),
                .add => args[0] + args[1],
                .sub => args[0] - args[1],
                .mul => args[0] * args[1],
                .div => args[0] / args[1],
                .pow => math.pow(F, args[0], args[1]),
            };
        }

        fn applyBF(args: [arg_count]BF) BF {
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

        fn testOne(_: @This(), s: *testing.Smith) !void {
            var fs: [arg_count]F = undefined;
            for (&fs) |*f| {
                f.* = getNonsubnormal(F, s);
            }
            const expected = applyF(fs);
            if (float.isFinite(expected) and !float.isNormal(expected)) return;

            var bfs: [arg_count]BF = undefined;
            for (0..arg_count) |i| {
                bfs[i] = BF.initExact(fs[i]).?;
            }
            const actual = applyBF(bfs);
            try expect(fs, expected, actual);
        }
    };
}

const fuzz_types = [_]type{
    utils.EmulatedFloat(f16),
    utils.EmulatedFloat(f32),
    utils.EmulatedFloat(f64),
    utils.EmulatedFloat(f128),
    BigFloat(f64, i64),
};

test "fuzz inv" {
    inline for (fuzz_types) |BF| {
        const Ctx = FuzzContext(BF, .inv);
        try testing.fuzz(Ctx{}, Ctx.testOne, .{});
    }
}

test "fuzz add" {
    inline for (fuzz_types) |BF| {
        const Ctx = FuzzContext(BF, .add);
        try testing.fuzz(Ctx{}, Ctx.testOne, .{});
    }
}

test "fuzz sub" {
    inline for (fuzz_types) |BF| {
        const Ctx = FuzzContext(BF, .sub);
        try testing.fuzz(Ctx{}, Ctx.testOne, .{});
    }
}

test "fuzz mul" {
    inline for (fuzz_types) |BF| {
        const Ctx = FuzzContext(BF, .mul);
        try testing.fuzz(Ctx{}, Ctx.testOne, .{});
    }
}

test "fuzz div" {
    inline for (fuzz_types) |BF| {
        const Ctx = FuzzContext(BF, .div);
        try testing.fuzz(Ctx{}, Ctx.testOne, .{});
    }
}

test "fuzz exp2" {
    inline for (fuzz_types) |BF| {
        const Ctx = FuzzContext(BF, .exp2);
        try testing.fuzz(Ctx{}, Ctx.testOne, .{});
    }
}

test "fuzz log2" {
    inline for (fuzz_types) |BF| {
        const Ctx = FuzzContext(BF, .log2);
        try testing.fuzz(Ctx{}, Ctx.testOne, .{});
    }
}

test "fuzz pow" {
    inline for (.{
        // TODO: add f128 when it has an implementation of pow
        utils.EmulatedFloat(f32),
        utils.EmulatedFloat(f64),
        BigFloat(f64, i64),
    }) |BF| {
        const Ctx = FuzzContext(BF, .pow);
        try testing.fuzz(Ctx{}, Ctx.testOne, .{});
    }
}

fn DecimalFuzzContext(BF: type) type {
    return struct {
        fn isApproxEquivalent(a: BF, b: BF) bool {
            if (a.isNan()) {
                return b.isNan();
            }
            return BF.approxEqRel(a, b, switch (@FieldType(BF, "significand")) {
                f16 => 1e-3,
                f32 => 1e-6,
                f64 => 1e-15,
                f80 => 1e-18,
                f128 => 1e-33,
                else => unreachable,
            });
        }

        fn testOneFormat(_: @This(), s: *testing.Smith) !void {
            const expected = s.value(BF).canonical();
            var buf: [256]u8 = undefined;
            var w: std.Io.Writer = .fixed(&buf);
            try w.print("{e}", .{expected});
            const actual: BF = try .parse(w.buffered());

            errdefer std.debug.print("BigFloat type: {}\nexpected {e}, found {e}\n", .{
                @TypeOf(actual),
                expected,
                actual,
            });
            // Our parser and formatter are not exact, so parsing roundtrips with a small error
            if (isApproxEquivalent(expected, actual)) return;
            return error.UnexpectedTestResult;
        }

        fn testOneParse(_: @This(), s: *testing.Smith) !void {
            const expected = getNonsubnormal(@FieldType(BF, "significand"), s);
            var buf: [256]u8 = undefined;
            var w: std.Io.Writer = .fixed(&buf);
            try w.print("{e}", .{expected});
            const actual: BF = try .parse(w.buffered());

            errdefer std.debug.print("BigFloat type: {}\nexpected {e}, found {e}\n", .{
                @TypeOf(actual),
                expected,
                actual,
            });
            // Our parser and formatter are not exact, so parsing roundtrips with a small error
            if (isApproxEquivalent(BF.initExact(expected).?, actual)) return;
            return error.UnexpectedTestResult;
        }
    };
}

test "fuzz format" {
    inline for (&.{ f32, f64, f80, f128 }) |s| {
        inline for (&.{ i23, i128 }) |e| {
            const BF = BigFloat(s, e);
            const Ctx = DecimalFuzzContext(BF);
            try testing.fuzz(Ctx{}, Ctx.testOneFormat, .{});
        }
    }
}

test "fuzz parse" {
    inline for (.{
        utils.EmulatedFloat(f16),
        utils.EmulatedFloat(f32),
        utils.EmulatedFloat(f64),
        utils.EmulatedFloat(f128),
        BigFloat(f64, i64),
    }) |BF| {
        const Ctx = DecimalFuzzContext(BF);
        try testing.fuzz(Ctx{}, Ctx.testOneParse, .{});
    }
}

const fuzz_assert_types = [_]type{
    BigFloat(f16, i4),
    BigFloat(f16, i16),
    BigFloat(f32, i32),
    BigFloat(f32, i96),
    BigFloat(f64, i64),
    BigFloat(f80, i176),
    BigFloat(f128, i128),
};

fn testOneConversion(_: void, s: *testing.Smith) !void {
    inline for (fuzz_assert_types) |BF| {
        _ = BF.init(s.value(u128));
        _ = BF.init(s.value(f80));
        _ = BF.init(s.value(f128));
        _ = BF.initExact(s.value(u128));
        _ = BF.initExact(s.value(f80));
        _ = BF.initExact(s.value(f128));

        const bf = s.value(BF).canonical();
        _ = bf.toFloat(f16);
        _ = bf.toFloat(f32);
        _ = bf.toFloat(f64);
        _ = bf.toFloat(f80);
        _ = bf.toFloat(f128);
    }
}
test "fuzz asserts conversion" {
    try testing.fuzz({}, testOneConversion, .{});
}

fn testOneParse(_: void, s: *testing.Smith) !void {
    inline for (fuzz_assert_types) |BF| {
        var buf: [1024 * 1024]u8 = undefined;
        _ = BF.parse(buf[0..s.slice(&buf)]) catch {};
    }
}
test "fuzz asserts parse" {
    try testing.fuzz({}, testOneParse, .{});
}

fn testOneFormat(_: void, s: *testing.Smith) !void {
    inline for (fuzz_assert_types) |BF| {
        var discarding: std.Io.Writer.Discarding = .init(&.{});
        const bf = s.value(BF).canonical();

        _ = try bf.format(&discarding.writer);
        discarding.count = 0;
        _ = try bf.formatNumber(&discarding.writer, std.fmt.Number{
            .alignment = s.value(std.fmt.Alignment),
            .case = s.value(std.fmt.Case),
            .fill = s.value(u8),
            .mode = ([_]std.fmt.Number.Mode{ .binary, .hex, .octal, .scientific })[s.index(4)],
            .precision = if (s.value(bool)) null else s.value(u24),
            .width = if (s.value(bool)) null else s.value(u24),
        });
    }
}
test "fuzz asserts format" {
    try testing.fuzz({}, testOneFormat, .{});
}

fn testOneCanonical(_: void, s: *testing.Smith) !void {
    inline for (fuzz_assert_types) |BF| {
        const bf = s.value(BF);

        _ = bf.isCanonical();
    }
}
test "fuzz asserts canonical" {
    try testing.fuzz({}, testOneCanonical, .{});
}

fn testOneCompare(_: void, s: *testing.Smith) !void {
    inline for (fuzz_assert_types) |BF| {
        const lhs = s.value(BF).canonical();
        const rhs = s.value(BF).canonical();

        _ = lhs.eql(rhs);
        _ = lhs.approxEqRel(rhs, 0.01);
        _ = lhs.approxEqRel(rhs, 100);
        _ = lhs.gt(rhs);
        _ = lhs.gte(rhs);
        _ = lhs.lt(rhs);
        _ = lhs.lte(rhs);
        _ = lhs.max(rhs);
        _ = lhs.min(rhs);
    }
}
test "fuzz asserts compare" {
    try testing.fuzz({}, testOneCompare, .{});
}

fn testOneBasicMath(_: void, s: *testing.Smith) !void {
    inline for (fuzz_assert_types) |BF| {
        const lhs = s.value(BF).canonical();
        const rhs = s.value(BF).canonical();

        _ = lhs.inv();
        _ = lhs.add(rhs);
        _ = lhs.sub(rhs);
        _ = lhs.mul(rhs);
        _ = lhs.div(rhs);
    }
}
test "fuzz asserts basic math" {
    try testing.fuzz({}, testOneBasicMath, .{});
}

fn testOneAssertsExponential(_: void, s: *testing.Smith) !void {
    inline for (fuzz_assert_types) |BF| {
        const lhs = s.value(BF).canonical();
        const rhs = s.value(BF).canonical();

        _ = lhs.pow(rhs);
        _ = lhs.powi(s.value(@FieldType(BF, "exponent")));
        _ = lhs.exp2();
        switch (@import("builtin").cpu.arch) {
            .x86, .x86_64 => {},
            // TODO
            // Compile error caused by https://github.com/ziglang/zig/issues/18820
            else => return error.SkipZigTest,
        }
        _ = lhs.log2();
    }
}
test "fuzz asserts exponential" {
    try testing.fuzz({}, testOneAssertsExponential, .{});
}
