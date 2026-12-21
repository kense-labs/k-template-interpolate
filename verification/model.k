import std;
import template_interpolate from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() {
    var k = 0;
    for n in 5 { for escaped in [true, false] { for depth in 3 { for budget in [0, 2, 8, 16, 32] {
        var ctx = str("{\"list\":["); var want = str("!");
        for i in n { if i > 0 { ctx.push(44); } ctx.append("[\"<\"]"); want.append(if escaped { "&lt;" } else { "<" }); }
        ctx.append("]}"); if n == 0 { want.append("no"); }
        let src = "${#each list}${#each this}${this}${/each}${else}no${/each}";
        var out = str("!"); var off = 0;
        let rc = template_interpolate::substitute(src, ctx, escaped, depth, budget, 100, out, off);
        let valid = depth >= 2 && budget >= want.len - 1;
        let ok = if valid { out[..] == want[..] && off == src.len } else { out.len == 1 && rc == (if depth < 2 { 2 } else { 6 }) };
        law(k, valid, rc == 0, ok); k += 1;
    } } } }
    var pl = str("");
    let prc = template_interpolate::substitute_plain("hi ${a}", "{\"a\":\"ok\"}", 32, pl);
    var vo = 0;
    let vrc = template_interpolate::validate("${#if a}${a}${/if}", 4, vo);
    law(k, true, prc == 0 && vrc == 0, pl[..] == "hi ok" && template_interpolate::has_placeholders("${a}") && !template_interpolate::has_placeholders("x"));
}
