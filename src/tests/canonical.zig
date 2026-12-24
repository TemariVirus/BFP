const std = @import("std");
const float = std.math.float;
const testing = std.testing;

const BigFloat = @import("../root.zig").BigFloat;
const utils = @import("utils.zig");

test "canonical" {
    inline for (utils.bigFloatTypes(&.{ f32, f64, f128 }, &.{ i8, i16, i19, i32 })) |F| {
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
            if (comptime utils.fitsInt(E, float.exponentMin(S)))
                F{
                    .significand = 1,
                    .exponent = float.exponentMin(S),
                }
            else
                F.init(0),
            F.canonical(.{ .significand = float.min(S), .exponent = 0 }),
        );
        try testing.expectEqual(
            if (comptime utils.fitsInt(E, float.exponentMin(S) - float.fractionalBits(S)))
                F{
                    .significand = 1,
                    .exponent = float.exponentMin(S) - float.fractionalBits(S),
                }
            else
                F.init(0),
            F.canonical(.{ .significand = float.trueMin(S), .exponent = 0 }),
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
            .significand = float.inf(S),
            .exponent = 0,
        }, F.canonical(.{ .significand = float.inf(S), .exponent = 0 }));
        try testing.expect(float.isNan(
            F.canonical(.{ .significand = float.nan(S), .exponent = 0 }).significand,
        ));
    }
}
