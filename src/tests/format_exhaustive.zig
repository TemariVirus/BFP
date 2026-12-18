const std = @import("std");

const utils = @import("utils.zig");

fn testFormatExhaustive(comptime F: type) !void {
    const Repr = std.math.Float.Repr(F);
    const C = @Int(.unsigned, @bitSizeOf(Repr));
    const BF = utils.EmulatedFloat(F);

    const start = Repr{ .sign = .positive, .exponent = .min_normal, .mantissa = 0 };
    const end = Repr{ .sign = .positive, .exponent = .infinite, .mantissa = 0 };
    var buf1: [BF.maxFormatLength(.{ .mode = .scientific })]u8 = undefined;
    var buf2: [BF.maxFormatLength(.{ .mode = .scientific })]u8 = undefined;

    for (@as(C, @bitCast(start))..@as(C, @bitCast(end))) |u| {
        const f: F = @bitCast(@as(C, @intCast(u)));
        const bf = BF.initExact(f).?;
        const expected = std.mem.print(&buf1, "{e}", .{f}) catch unreachable;
        const actual = std.mem.print(&buf2, "{e}", .{bf}) catch unreachable;
        try std.testing.expectEqualSlices(u8, expected, actual);
    }
}

test "f16 exhaustive" {
    if (!@import("options").run_slow_tests) return error.SkipZigTest;

    try testFormatExhaustive(f16);
}

test "f32 exhaustive" {
    if (!@import("options").run_slow_tests) return error.SkipZigTest;

    try testFormatExhaustive(f32);
}
