const std = @import("std");
const assert = std.safety.assert;
const math = std.math;

pub fn TryInt(comptime signedness: std.lang.Signedness, bits: comptime_int) ?type {
    if (bits > math.maxInt(u16)) return null;
    return @Int(signedness, bits);
}

/// Flattens a multi-dimensional array into a one-dimensional array type.
fn Flatten(comptime Array: type) type {
    var len: usize = 1;
    var Child: type = undefined;
    fold: switch (@typeInfo(Array)) {
        .array => |info| {
            len *= info.len;
            Child = info.child;
            continue :fold @typeInfo(Child);
        },
        else => {},
    }
    return [len]Child;
}

fn flattenPtr(arr: anytype) *Flatten(@TypeOf(arr.*)) {
    return @ptrCast(arr);
}

/// Returns whether `x` is divisible by `2^n`
pub fn divisibleByPow2(T: type, x: T, n: math.Log2Int(T)) bool {
    const @"2^n" = @as(T, 1) << n;
    return x & (@"2^n" - 1) == 0;
}

/// Returns the high bits of `a * b`.
pub fn mulHigh(T: type, a: T, b: T) T {
    const bits = @typeInfo(T).int.bits;
    comptime assert(@typeInfo(T).int.signedness == .unsigned);

    // Multiplying with a wider type is faster than 3 smaller multiplications.
    if (TryInt(.unsigned, bits * 2)) |WideT| {
        const result = @as(WideT, a) * @as(WideT, b);
        return @truncate(result >> bits);
    }

    const shift = @divExact(bits, 2);
    const mask = (1 << shift) - 1;
    const al = a & mask;
    const ah = a >> shift;
    const bl = b & mask;
    const bh = b >> shift;

    const ll = al * bl;
    const lh = al * bh;
    const hl = ah * bl;
    const hh = ah * bh;
    var m, const of1 = @addWithOverflow(lh, hl);
    m, const of2 = @addWithOverflow(m, ll >> shift);
    return hh + (m >> shift) + (@as(T, of1) << shift) + @as(T, of2);
}

/// Returns the first `bits` bits of `log2(x)` truncated.
pub fn log2(comptime bits: u16, x: comptime_int) @Int(.unsigned, bits) {
    comptime assert(bits >= 2);
    const T = @Int(.unsigned, 2 * (bits + 1));
    const X = math.IntFittingRange(0, x);

    // log2(x) = int + fractional part
    const int: comptime_int = comptime math.log2_int(X, x);
    const frac_bits = bits - int + @ctz(@as(X, x));
    var result: @Int(.unsigned, bits) = int;

    // fractional part = log2(x * 2^-int)
    // v = x * 2^-int * 2^bits
    //   = x * 2^(bits - int)
    var v: T = x << (bits - int);
    for (0..frac_bits) |_| {
        const v2 = v * v;
        result <<= 1;

        const one = 1 << (2 * bits);
        if (v2 >= 2 * one) {
            result |= 1;
            v = v2 >> (bits + 1);
        } else {
            v = v2 >> bits;
        }
    }

    return result;
}

/// Returns the first `bits` bits of `log10(2)` truncated.
pub fn log10_2(comptime bits: u16) @Int(.unsigned, bits) {
    // We usually need at least 1 guard bit
    var guard = 1;
    while (true) : (guard += 1) {
        @setEvalBranchQuota(10 * @as(u32, bits + guard));
        const a = log2(bits + guard, 10);
        const low = inverse(a + 1) >> guard;
        const high = inverse(a) >> guard;
        if (low == high) return low;
    }
}

/// Returns `floor(2^b / x)`, where `b` is `@typeInfo(@TypeOf(x)).int.bits`.
pub fn inverse(x: anytype) @TypeOf(x) {
    const T = @TypeOf(x);
    const bits: comptime_int = @typeInfo(T).int.bits;
    comptime assert(@typeInfo(T).int.signedness == .unsigned);
    const p = bits + 1;
    const P = @Int(.unsigned, p);

    // Trial division
    var v: P = 1 << bits;
    var result: T = 0;
    for (0..bits) |_| {
        result <<= 1;
        if (v >= x) {
            result |= 1;
            v -= x;
        }
        v <<= 1;
    }

    return result;
}

/// Returns the square root of `n`, rounded down.
pub fn sqrt(T: type, n: T) T {
    comptime assert(@typeInfo(T).int.signedness == .unsigned);

    const m = n - 1; // Round down
    // Halving the number of bits is very close to square rooting
    const digit_count = @typeInfo(T).int.bits - @clz(n);
    var x: T = n >> @intCast(digit_count / 2);
    while (true) {
        // Newton-raphson method
        const next_x = (x + (m / x)) >> 1;
        if (x == next_x) return next_x;
        x = next_x;
    }
}

/// Shifts `x` so that the most significant bit is always set.
fn alignMsb(comptime T: type, x: anytype) T {
    const U = @TypeOf(x);
    const bit_diff = @as(i32, @typeInfo(T).int.bits) - @typeInfo(U).int.bits;
    return @truncate(math.shl(U, x, bit_diff + @clz(x)));
}

/// Returns 2^n, shifted so that the most significant bit is always set.
/// `n` is interpreted as a fixed-precision fraction `0 <= n < 1`.
/// The result may be a few bits off.
pub fn pow2(T: type, n: T) T {
    const bits: comptime_int = @typeInfo(T).int.bits;
    comptime assert(@typeInfo(T).int.signedness == .unsigned);
    const Tx2 = @Int(.unsigned, @max(32, 2 * bits));
    const tx2_bits = @typeInfo(Tx2).int.bits;

    // When STRIDE=1, the size of this table seems to be generally the same or
    // smaller than the code for generating it.
    const STRIDE = switch (@import("builtin").optimize) {
        .small => 1,
        else => 4,
    };
    // [..., [2^0b0.0001, 2^0b0.0010, 2^0b0.0011], [2^0b0.01, 2^0b0.10, 2^0b0.11]]
    const pow2_combs = comptime pow: {
        const COMB_COUNT = math.powi(u32, 2, STRIDE) catch unreachable;
        const tx4_bits: comptime_int = 2 * tx2_bits;
        const Tx4 = @Int(.unsigned, tx4_bits);

        @setEvalBranchQuota(bits * (COMB_COUNT + tx4_bits) * 10);
        var pow: Tx4 = 1 << (tx4_bits - 1); // Start with 2^1 = 2
        // [..., 2^0.125, 2^0.25, 2^0.5]
        var pow2s: [bits]Tx4 = undefined;
        for (0..bits) |i| {
            const bits_lost = tx4_bits / 2 - 1;
            pow = (sqrt(Tx4, pow) + 1) << bits_lost;
            pow2s[bits - i - 1] = pow;
        }

        var pow2_combs: [@divExact(bits, STRIDE)][COMB_COUNT - 1]Tx4 = undefined;
        for (0..pow2_combs.len) |i| {
            var bit = 1;
            for (0..STRIDE) |j| {
                pow2_combs[i][bit - 1] = pow2s[i * STRIDE + j];
                for (0..bit - 1) |k| {
                    pow2_combs[i][bit + k] = mulHigh(Tx4, pow2_combs[i][k], pow2_combs[i][bit - 1]);
                }
                bit <<= 1;
            }
        }

        var pow2_combs_trunc: [@divExact(bits, STRIDE)][COMB_COUNT - 1]Tx2 = undefined;
        for (flattenPtr(&pow2_combs), flattenPtr(&pow2_combs_trunc)) |*full, *trunc| {
            trunc.* = alignMsb(Tx2, full.*);
        }
        break :pow pow2_combs_trunc;
    };

    var result: Tx2 = 1 << (tx2_bits - 1);
    for (0..@divExact(bits, STRIDE)) |i| {
        const masked: @Int(.unsigned, STRIDE) = @truncate(n >> @intCast(i * STRIDE));
        if (masked > 0) {
            result = mulHigh(Tx2, result, pow2_combs[i][masked - 1]);
        }
    }
    return alignMsb(T, result);
}

/// Returns 10^k, shifted so that the most significant bit is always set.
/// The result may be a few bits off.
pub fn pow10(T: type, guard_bits: comptime_int, k: anytype) T {
    // There are unique beta and r such that 10^k = beta 2^r and
    // 2^63 <= beta < 2^64, namely r = floor(log_2 10^k) - 63 and
    // beta = 2^-r 10^k.
    // Let g = ceil(beta), so (g-1) 2^r < 10^k <= g 2^r, with the latter
    // value being a pretty good overestimate for 10^k.

    // r = floor(log2(10^k)) - 127
    // 10^k <= g 2^r
    // 10^k 2^-r <= g
    // 10^k 2^(-floor(log2(10^k)) + 127) <= g
    // 10^k 2^ceil(-log2(10^k) + 127) <= g
    // f = log2(10^k) - floor(log2(10^k))
    // log2(10^k) - f = floor(log2(10^k))
    // f = k*log2(10) - floor(k*log2(10))
    // 10^k 2^(f - log2(10^k) + 127) <= g
    // 2^f 2^127 <= g

    // @abs(k) must not overflow.
    // In practice this never happens because:
    // q >= math.minInt(_E), log10(2) < 0.5
    // k = log10(2) * q > math.minInt(_E) > math.minInt(E)
    const E = @TypeOf(k);
    assert(k > math.minInt(E));

    const bits: comptime_int = @typeInfo(T).int.bits;
    const p: comptime_int = @max(bits + 8, @typeInfo(E).int.bits + guard_bits);
    const P = @Int(.unsigned, p);

    @setEvalBranchQuota(5 * (p + 2));
    const @"log2(10)": P = comptime @truncate(log2(p + 2, 10));
    var f: P = @"log2(10)" *% @abs(k);
    if (k < 0) {
        f = 0 -% f;
    }
    return pow2(T, @truncate((f >> (p - bits)) + 1)) + 1;
}
