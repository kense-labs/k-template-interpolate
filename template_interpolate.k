namespace template_interpolate;
import std;
import .internal.render;

inline fn interpolate_diagnostic(rc: i64) -> const u8[:] { return render::message(rc); }

inline fn substitute(src: const u8[:], context: const u8[:], html: bool, depth: i64, limit: i64, steps: i64, out: u8[>..]&, offset: i64&) -> i64 {
    return render::render(src, context, 0, html, depth, limit, steps, out, offset);
}

inline fn substitute_plain(src: const u8[:], context: const u8[:], limit: i64, out: u8[>..]&) -> i64 {
    var off: i64 = 0;
    return render::render(src, context, 0, false, 16, limit, 10000, out, off);
}

inline fn validate(src: const u8[:], depth: i64, offset: i64&) -> i64 {
    if depth < 0 || depth > 128 { offset = 0; return 8; }
    var ops: render::Op[>..] = [];
    offset = 0;
    return render::compile(src, 0, depth, ops, offset);
}

inline fn has_placeholders(src: const u8[:]) -> bool {
    var i: i64 = 0;
    let n = src.len - 1;
    while i < n {
        if src[i] == 36 && (src[i + 1] == 123 || src[i + 1] == 36) { return true; }
        i += 1;
    }
    return false;
}
