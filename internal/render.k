namespace render;
import std;
import .tree;
// Grammar modes 0 dollar, 1 Jinja, 2 Liquid, 3 Handlebars.
struct Op { kind: i64, at: i64, text: const u8[:] = "", name: const u8[:] = "", filter: const u8[:] = "", negative: bool = false, alt: i64 = -1, end: i64 = -1 }
struct Frame { op: i64, id: i64, index: i64, stop: i64 }
fn message(rc: i64) -> const u8[:] { if rc == 0 { return "ok"; } if rc == 1 { return "syntax error"; } if rc == 2 { return "nesting limit"; } if rc == 3 { return "invalid JSON context"; } if rc == 4 { return "unknown variable"; } if rc == 5 { return "expected list"; } if rc == 6 { return "output limit"; } if rc == 7 { return "step limit"; } return "invalid options"; }
fn field(key: const u8[:]) -> bool {
    if key.len == 0 { return false; }
    for c in key { if !ascii::is_digit(c) && !(c >= 65 && c <= 90) && !(c >= 97 && c <= 122) && c != 95 && c != 45 && c != 64 && c < 128 { return false; } }
    return true;
}
fn path(key: const u8[:]) -> bool {
    if key.len == 0 || key[0] == 46 || key[key.len - 1] == 46 { return false; }
    for name in split(key, 46) { if !field(name) { return false; } } return true;
}
fn filter_ok(mode: i64, f: const u8[:]) -> bool {
    if f == "escape" { return true; }
    if mode == 2 { return f == "upcase" || f == "downcase" || f == "size" || f == "strip"; }
    return f == "upper" || f == "lower" || f == "length" || f == "trim" || (mode == 1 && f == "e");
}
fn compile(src: const u8[:], mode: i64, depth: i64, ops: Op[>..]&, offset: i64&) -> i64 {
    var opens: i64[>..] = []; var p = 0; var mark = 0;
    while p < src.len {
        let dollar = mode == 0 && src[p] == 36;
        let brace = mode != 0 && src[p] == 123;
        if p + 1 == src.len || (!dollar && !brace) { p += 1; continue; }
        let second = src[p + 1];
        if (dollar && second != 36 && second != 123) || (brace && second != 123 && (mode == 3 || (second != 37 && second != 35))) { p += 1; continue; }
        let start = p; offset = start; if mark < p { ops.push(Op { kind: 0, at: mark, text: src[mark..p], .. }); }
        if dollar && second == 36 { ops.push(Op { kind: 0, at: p, text: "$", .. }); p += 2; mark = p; continue; }
        let close = if dollar { "}" } else if second == 37 { "%}" } else if second == 35 { "#}" } else { "}}" };
        p += 2; let span = find(src[p..], close); if span < 0 { return 1; }
        let tag = trim(src[p..p + span]); p += span + close.len; mark = p;
        if tag.len == 0 { return 1; } if second == 35 || (mode == 3 && tag[0] == 33) { continue; }
        let control = second == 37 || ((mode == 0 || mode == 3) && (tag[0] == 35 || tag[0] == 47 || tag == "else"));
        if control {
            if tag == "else" {
                if opens.len == 0 { return 1; } let i = opens[opens.len - 1]; if ops[i].alt >= 0 { return 1; }
                ops[i].alt = ops.len; ops.push(Op { kind: 4, at: start, end: i, .. }); continue;
            }
            if starts_with(tag, "end") || tag[0] == 47 {
                if opens.len == 0 { return 1; } let i = opens[opens.len - 1]; let looped = ops[i].kind == 2;
                let want = if mode == 0 || mode == 3 { if looped { "/each" } else if ops[i].negative { "/unless" } else { "/if" } } else if looped { "endfor" } else if mode == 2 && ops[i].negative { "endunless" } else { "endif" };
                if tag != want { return 1; } opens.pop(); ops[i].end = ops.len; ops.push(Op { kind: 5, at: start, end: i, .. }); continue;
            }
            if opens.len >= depth { return 2; }
            let cmd, args, ok = split_once(tag, " "); if !ok { return 1; } let arg = trim(args);
            if cmd == "for" && (mode == 1 || mode == 2) {
                let lhs, rhs, found = split_once(arg, " in "); if !found || !field(trim(lhs)) || !path(trim(rhs)) { return 1; }
                opens.push(ops.len); ops.push(Op { kind: 2, at: start, text: trim(rhs), name: trim(lhs), .. });
            } else if cmd == "#each" && (mode == 0 || mode == 3) {
                if !path(arg) { return 1; } opens.push(ops.len); ops.push(Op { kind: 2, at: start, text: arg, name: "this", .. });
            } else {
                let hash = mode == 0 || mode == 3;
                if hash && cmd != "#if" && cmd != "#unless" { return 1; }
                if !hash && cmd != "if" && !(mode == 2 && cmd == "unless") { return 1; }
                let neg = mode == 1 && starts_with(arg, "not "); let key = if neg { trim(arg[4..]) } else { arg };
                if !path(key) { return 1; } opens.push(ops.len); ops.push(Op { kind: 3, at: start, text: key, negative: neg || cmd == "unless" || cmd == "#unless", .. });
            }
        } else {
            let key, rest, has = split_once(tag, if mode == 3 { " " } else { "|" });
            let name = if mode == 3 && has { trim(rest) } else { trim(key) };
            let filter = if !has { "" } else if mode == 3 { key } else { trim(rest) };
            if !path(name) || (has && !filter_ok(mode, filter)) { return 1; }
            ops.push(Op { kind: 1, at: start, text: name, filter: filter, .. });
        }
    }
    if opens.len > 0 { offset = ops[opens[opens.len - 1]].at; return 1; }
    if mark < src.len { ops.push(Op { kind: 0, at: mark, text: src[mark..], .. }); } return 0;
}
fn lookup(nodes: const tree::Node[:], keys: const u8[:], ops: const Op[:], stack: const Frame[:], key: const u8[:], mode: i64) -> i64 {
    let head, rest, has = split_once(key, "."); var i = stack.len; var id = 0; var bound = false;
    while i > 0 {
        i -= 1; let frame = stack[i]; if frame.id < 0 || ops[frame.op].kind != 2 { continue; }
        if ops[frame.op].name == head { id = frame.id; bound = true; break; }
        if mode == 3 { id = frame.id; break; }
    }
    if !bound { id = tree::find(nodes, keys, id, nodes[id].next, head); }
    if id >= 0 && has { for part in split(rest, 46) { id = tree::find(nodes, keys, id, nodes[id].next, part); if id < 0 { break; } } }
    return id;
}
inline fn append(out: u8[>..]&, s: const u8[:], orig_len: i64, limit: i64) -> bool { if s.len > limit - (out.len - orig_len) { return false; } out.append(s); return true; }
inline fn emit(out: u8[>..]&, s: const u8[:], f: const u8[:], escape: bool, mode: i64, orig_len: i64, limit: i64) -> bool {
    let value = if f == "trim" || f == "strip" { trim(s) } else { s };
    let do_esc = escape || f == "escape" || f == "e";
    let do_up = f == "upper" || f == "upcase";
    let do_lo = f == "lower" || f == "downcase";
    if !do_esc && !do_up && !do_lo { return append(out, value, orig_len, limit); }
    for byte in value {
        var c = byte; if do_up && c >= 97 && c <= 122 { c -= 32; }
        if do_lo && c >= 65 && c <= 90 { c += 32; }
        if do_esc {
            let rep = if c == 38 { "&amp;" } else if c == 60 { "&lt;" } else if c == 62 { "&gt;" } else if c == 34 { if mode == 1 { "&#34;" } else { "&quot;" } } else if c == 39 { if mode == 3 { "&#x27;" } else { "&#39;" } } else if mode == 3 && c == 96 { "&#x60;" } else if mode == 3 && c == 61 { "&#x3D;" } else { "" };
            if rep.len > 0 { if !append(out, rep, orig_len, limit) { return false; } continue; }
        }
        if out.len - orig_len >= limit { return false; } out.push(c);
    }
    return true;
}
fn truth(data: const u8[:], n: tree::Node, mode: i64) -> bool {
    if n.kind == 110 || n.kind == 102 { return false; } if mode == 2 { return true; }
    if n.kind == 34 { return n.stop - n.start > 2; } if n.kind == 91 || n.kind == 123 { return n.next > 0 && n.stop - n.start > 2 && trim(data[n.start + 1..n.stop - 1]).len > 0; }
    if n.kind == 45 || ascii::is_digit(n.kind) { for c in data[n.start..n.stop] { if c == 69 || c == 101 { break; } if c >= 49 && c <= 57 { return true; } } return false; }
    return true;
}
fn render(src: const u8[:], data: const u8[:], mode: i64, escape: bool, depth: i64, limit: i64, steps: i64, out: u8[>..]&, offset: i64&) -> i64 {
    offset = 0; if depth < 0 || depth > 128 || limit < 0 || steps < 0 || mode < 0 || mode > 3 { return 8; }
    var ops:   Op[>..]         = []; let rc = compile(src, mode, depth, ops, offset); if rc != 0 { return rc; }
    var nodes: tree::Node[>..] = []; var keys = str(""); var error = str("");
    if tree::parse(data, 128, nodes, keys, error, offset) != 0 || nodes[0].kind != 123 { return 3; }
    let orig_len = out.len;
    var stack: Frame[>..] = []; var scratch = str(""); var pc = 0; var left = steps;
    while pc < ops.len {
        let op = ops[pc]; offset = op.at; if left == 0 { out.resize(orig_len); return 7; } left -= 1; pc += 1;
        if op.kind == 0 { if !append(out, op.text, orig_len, limit) { out.resize(orig_len); return 6; } continue; }
        if op.kind == 4 || op.kind == 5 {
            let k = stack.len - 1; let frame = stack[k]; let open = ops[frame.op];
            if open.kind == 2 && frame.id >= 0 && nodes[frame.id].next < frame.stop {
                stack[k].id = nodes[frame.id].next; stack[k].index += 1; pc = frame.op + 1;
            } else { stack.pop(); pc = open.end + 1; }
            continue;
        }
        if op.kind == 1 && ((mode == 1 && (op.text == "loop.index" || op.text == "loop.index0")) || (mode == 2 && (op.text == "forloop.index" || op.text == "forloop.index0")) || ((mode == 3 || mode == 0) && op.text == "@index")) {
            var j = stack.len; var value = -1; while j > 0 { j -= 1; if stack[j].id >= 0 && ops[stack[j].op].kind == 2 { value = stack[j].index; break; } }
            if value < 0 { out.resize(orig_len); return 4; } if ends_with(op.text, ".index") { value += 1; }
            scratch.clear(); format(scratch, value); if !append(out, scratch, orig_len, limit) { out.resize(orig_len); return 6; } continue;
        }
        let id = lookup(nodes, keys, ops, stack, op.text, mode);
        if id < 0 && mode < 2 { out.resize(orig_len); return 4; }
        if op.kind == 1 {
            if id < 0 { continue; } let n = nodes[id]; scratch.clear();
            if n.kind == 34 { var p = n.start; if tree::string_token(data, p, scratch) != 0 { out.resize(orig_len); return 3; } }
            else if n.kind != 110 { scratch.append(data[n.start..n.stop]); }
            if op.filter == "length" || op.filter == "size" {
                var size = 0;
                if n.kind == 91 || n.kind == 123 { var j = id + 1; while j < n.next { size += 1; j = nodes[j].next; } }
                else { for byte in scratch { if (byte & 192) != 128 { size += 1; } } }
                scratch.clear(); format(scratch, size);
            }
            if !emit(out, scratch, op.filter, escape, mode, orig_len, limit) { out.resize(orig_len); return 6; }
        } else {
            var frame = Frame { op: pc - 1, id: -1, index: 0, stop: 0 }; var take = false;
            if op.kind == 2 {
                if id >= 0 && nodes[id].kind != 110 {
                    if nodes[id].kind != 91 { out.resize(orig_len); return 5; } frame.stop = nodes[id].next;
                    if id + 1 < frame.stop { frame.id = id + 1; take = true; }
                }
            } else { take = (id >= 0 && truth(data, nodes[id], mode)) != op.negative; }
            if !take { if op.alt < 0 { pc = op.end + 1; continue; } pc = op.alt + 1; }
            stack.push(frame);
        }
    }
    offset = src.len; return 0;
}
