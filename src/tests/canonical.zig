const std = @import("std");
const math = std.math;
const testing = std.testing;

const BigFloat = @import("../root.zig").BigFloat;
const utils = @import("utils.zig");

test "canonical" {
    inline for (utils.bigFloatTypes(&.{ f32, f64, f80, f128 }, &.{ i8, i16, i19, i32 })) |F| {
        const S = @FieldType(F, "significand");
        const E = @FieldType(F, "exponent");

        try testing.expectEqual(F{
            .significand = 1,
            .exponent = 1,
        }, F.canonical(.{ .significand = 2, .exponent = 0 }));
        try testing.expectEqual(F{
            .significand = -123.0 / 64.0,
            .exponent = 6,
        }, F.canonical(.{ .significand = -123, .exponent = 0 }));
        try testing.expectEqual(F{
            .significand = 0.0043 * 256.0,
            .exponent = -8,
        }, F.canonical(.{ .significand = 0.0043, .exponent = 0 }));
        try testing.expectEqual(F{
            .significand = 0,
            .exponent = 0,
        }, F.canonical(.{ .significand = 0, .exponent = 0 }));
        try testing.expectEqual(F.init(1.545), F.init(1.545).canonical());

        @setEvalBranchQuota(10_000);
        try testing.expectEqual(
            if (comptime utils.fitsInt(E, math.floatExponentMin(S)))
                F{
                    .significand = 1,
                    .exponent = math.floatExponentMin(S),
                }
            else
                F.init(0),
            F.canonical(.{ .significand = math.floatMin(S), .exponent = 0 }),
        );
        try testing.expectEqual(
            if (comptime utils.fitsInt(E, math.floatExponentMin(S) - math.floatFractionalBits(S)))
                F{
                    .significand = 1,
                    .exponent = math.floatExponentMin(S) - math.floatFractionalBits(S),
                }
            else
                F.init(0),
            F.canonical(.{ .significand = math.floatTrueMin(S), .exponent = 0 }),
        );

        try utils.expectBitwiseEqual(F{
            .significand = 0,
            .exponent = 0,
        }, F.canonical(.{ .significand = 0, .exponent = 0 }));
        try utils.expectBitwiseEqual(F{
            .significand = -0.0,
            .exponent = 0,
        }, F.canonical(.{ .significand = -0.0, .exponent = 0 }));
        try testing.expectEqual(F{
            .significand = math.inf(S),
            .exponent = 0,
        }, F.canonical(.{ .significand = math.inf(S), .exponent = 0 }));
        try testing.expect(math.isNan(
            F.canonical(.{ .significand = math.nan(S), .exponent = 0 }).significand,
        ));
    }

    const BF80 = BigFloat(f80, i16);
    try testing.expectEqual(BF80{
        .significand = 0,
        .exponent = 0,
    }, BF80.canonical(.{
        .significand = @bitCast(@as(u80, 0x3fff0000000000000000)),
        .exponent = math.maxInt(i16),
    }));
    try testing.expectEqual(BF80{
        .significand = 0,
        .exponent = 0,
    }, BF80.canonical(.{
        .significand = @bitCast(@as(u80, 0xbfff0000000000000000)),
        .exponent = math.minInt(i16),
    }));
}

// Failed cases from fuzzer
test "canonical fuzz" {
    const BF = BigFloat(f80, i23);
    try testing.expectEqual(BF{
        .significand = -1.37979654136095563287,
        .exponent = 1253368,
    }, BF.canonical(.{
        .significand = @bitCast(@as(u80, 0x8000b09d2c4e23bd57ae)),
        .exponent = 1269750,
    }));

    const BF2 = BigFloat(f80, i176);
    try testing.expectEqual(BF2{
        .significand = -1.34710843466020568568,
        .exponent = -11168966945217306683726103662702307991860518962147738,
    }, BF2.canonical(.{
        .significand = @bitCast(@as(u80, 0xbaa25637064bc20169f0)),
        .exponent = -11168966945217306683726103662702307991860518962146364,
    }));

    try testing.expectEqual(0, BF2.canonical(.{
        .significand = @bitCast(@as(u80, 0xffff4ca5919c2e9bd61f)),
        .exponent = 23624336785988531412309921581614817264832442709418457,
    }).exponent);
}
