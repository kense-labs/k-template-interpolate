import std;
import template_interpolate from "..";
import template_interpolate.internal.render;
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
    var other = str(""); assert(template_interpolate::substitute(src, context, true, 2, 100, 100, other, p) == 0 && other[..] == out[1..]);
    // Exercise filters, conditionals, JSON numbers/booleans, 2/3/4-byte UTF-8, and all grammar modes.
    let rich_ctx = "{\"ok\":true,\"no\":false,\"num\":-12.34e+2,\"z\":0,\"s\":\"é中😀\",\"arr\":[{\"k\":\"v\"}]}";
    var ro = str(""); var rp = 0;
    assert(template_interpolate::substitute("${#if ok}${s|length}:${arr|length}:${num}:${no}${/if}", rich_ctx, false, 3, 200, 200, ro, rp) == 0 && ro[..] == "3:1:-12.34e+2:false");
    ro.clear();
    assert(render::render("{% for x in arr %}{{ x.k|e }}{% endfor %}", rich_ctx, 1, false, 3, 200, 200, ro, rp) == 0 && ro[..] == "v");
    ro.clear();
    assert(render::render("{% for x in arr %}{{ x.k|upcase }}{% endfor %}{% if z %}Y{% endif %}", rich_ctx, 2, false, 3, 200, 200, ro, rp) == 0 && ro[..] == "VY");
    ro.clear();
    assert(render::render("{{#each arr}}{{ k }}{{/each}}", rich_ctx, 3, false, 3, 200, 200, ro, rp) == 0 && ro[..] == "v");
    var pl = str("");
    assert(template_interpolate::substitute_plain("hi ${s}", rich_ctx, 64, pl) == 0 && pl[..] == "hi é中😀");
    var vo = 0;
    assert(template_interpolate::validate("${#if ok}${s}${/if}", 4, vo) == 0);
    assert(template_interpolate::validate("${#if ok}${/each}", 4, vo) == 1);
    assert(template_interpolate::has_placeholders("a ${b}") && template_interpolate::has_placeholders("a $$") && !template_interpolate::has_placeholders("plain"));
    print("E2E OK");
}
