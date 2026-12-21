namespace template_interpolate;
import std;
import .internal.render;
inline fn interpolate_diagnostic(rc: i64) -> const u8[:] { return render::message(rc); }
fn substitute(src: const u8[:], context: const u8[:], html: bool, depth: i64, limit: i64, steps: i64, out: u8[>..]&, offset: i64&) -> i64 {
    return render::render(src, context, 0, html, depth, limit, steps, out, offset);
}
