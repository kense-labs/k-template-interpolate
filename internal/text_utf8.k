namespace text_utf8;

import std;

struct Decoder { seen: i64 = 0, start: i64 = 0, left: i64 = 0, low: u8 = 128, high: u8 = 191, failed: bool = false }
inline fn offset(d: Decoder&) -> i64 { return if d.failed || d.left > 0 { d.start } else { d.seen }; }
fn feed(d: Decoder&, s: const u8[:]) -> bool {
    if d.failed { return false; }
    var pos: i64 = 0; let n = s.len;
    while d.left == 0 && pos >= 0 && pos + 8 <= n { let b = s[pos..pos + 8]; if ((b[0] | b[1] | b[2] | b[3] | b[4] | b[5] | b[6] | b[7]) & 128) != 0 { break; } pos += 8; d.seen += 8; }
    while pos >= 0 && pos < n {
        let c = s[pos]; pos += 1;
        if d.left == 0 {
            d.start = d.seen;
            if c <= 127 {}
            else if c >= 194 && c <= 223 { d.left = 1; }
            else if c >= 224 && c <= 239 { d.left = 2; if c == 224 { d.low = 160; } if c == 237 { d.high = 159; } }
            else if c >= 240 && c <= 244 { d.left = 3; if c == 240 { d.low = 144; } if c == 244 { d.high = 143; } }
            else { d.failed = true; return false; }
        } else {
            if c < d.low || c > d.high { d.failed = true; return false; }
            d.left -= 1; d.low = 128; d.high = 191;
        }
        d.seen += 1;
    }
    return true;
}
inline fn finish(d: Decoder&) -> bool { if d.left != 0 { d.failed = true; } return !d.failed; }
inline fn valid(s: const u8[:]) -> bool { var d = Decoder { .. }; return feed(d, s) && finish(d); }
