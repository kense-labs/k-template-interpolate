import std;
import template_interpolate from "..";
fn main() {
    let src = "$$ ${#each rows}[${@index}:${#each this}${this}${else}empty${/each}]${/each}";
    let context = "{\"rows\":[[\"<\\\"&\",null],[],[\"${secret}\"]]}";
    var out = str("!"); var p = 0;
    assert(template_interpolate::substitute(src, context, true, 2, 100, 100, out, p) == 0 && out[..] == "!$ [0:&lt;&quot;&amp;][1:empty][2:${secret}]");
    let size = out.len;
    assert(template_interpolate::interpolate_diagnostic(template_interpolate::substitute(src, context, true, 1, 100, 100, out, p)) == "nesting limit");
    assert(template_interpolate::substitute("z${missing}", context, true, 2, 100, 100, out, p) == 4 && p == 1);
    assert(template_interpolate::substitute("${#if rows}x${/each}", context, true, 2, 100, 100, out, p) == 1);
    assert(template_interpolate::substitute(src, context, true, 2, 100, 2, out, p) == 7 && out.len == size);
    var other = str(""); assert(template_interpolate::substitute(src, context, true, 2, 100, 100, other, p) == 0 && other[..] == out[1..]); print("E2E OK");
}
