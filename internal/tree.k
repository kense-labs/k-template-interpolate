namespace tree;
import std;
import json;
import .text_utf8;
// Nodes in preorder. next points beyond the subtree. Keys use decoded bytes in a shared arena.
struct Node { start: i64, stop: i64 = 0, next: i64 = 0, key: i64, end_key: i64, parent: i64, kind: u8 }
fn message(rc: i64) -> const u8[:] { if rc == 0 { return "ok"; } if rc == 1 { return "malformed JSON"; } if rc == 2 { return "depth limit"; } if rc == 3 { return "duplicate key"; } if rc == 4 { return "invalid UTF-8"; } return "invalid option"; }
fn segment(path: u8[>..]&, key: const u8[:]) {
    path.push(47); for c in key { if c == 47 { path.append("~1"); } else if c == 126 { path.append("~0"); } else { path.push(c); } }
}
fn string_token(s: const u8[:], p: i64&, buf: u8[>..]&) -> i64 {
    if p >= s.len || s[p] != 34 { return 1; }
    let end, escaped = json::scan_string(s, p + 1); if end < 0 { return 1; }
    if escaped { let text, ok = json::decode_string(s, p + 1, end, buf); if !ok { return 1; } if !text_utf8::valid(text) { return 4; } }
    else { let text = s[p + 1..end]; if !text_utf8::valid(text) { return 4; } buf.append(text); }
    p = end + 1; return 0;
}
fn valid_string(s: const u8[:], p: i64&) -> i64 { var scratch = str(""); return string_token(s, p, scratch); }
fn digits(s: const u8[:], p: i64&) -> bool { let first = p; while p < s.len && ascii::is_digit(s[p]) { p += 1; } return p > first; }
fn number(s: const u8[:], p: i64&) -> bool {
    if p < s.len && s[p] == 45 { p += 1; }
    if p < s.len && s[p] == 48 { p += 1; } else if !digits(s, p) { return false; }
    if p < s.len && s[p] == 46 { p += 1; if !digits(s, p) { return false; } }
    if p < s.len && (s[p] == 69 || s[p] == 101) { p += 1; if p < s.len && (s[p] == 43 || s[p] == 45) { p += 1; } if !digits(s, p) { return false; } }
    return true;
}
fn find(nodes: const Node[:], keys: const u8[:], parent: i64, stop: i64, name: const u8[:]) -> i64 {
    var i = parent + 1; while i < stop { let n = nodes[i]; if keys[n.key..n.end_key] == name { return i; } i = n.next; } return -1;
}
fn index_key(keys: u8[>..]&, index: i64) { format(keys, index); }
recursive fn parse_one(s: const u8[:], p: i64&, budget: i64, parent: i64, key: i64, nodes: Node[>..]&, keys: u8[>..]&, path: u8[>..]&) -> i64 {
    p = json::skip_space(s, p); if p >= s.len { return 1; }
    let c = s[p]; let id = nodes.len; nodes.push(Node { start: p, key: key, end_key: keys.len, parent: parent, kind: c, .. });
    if c == 123 || c == 91 {
        if budget == 0 { return 2; } let close = if c == 123 { 125 } else { 93 };
        p = json::skip_space(s, p + 1); var count = 0;
        if p < s.len && s[p] == close { p += 1; }
        else { loop {
            let k = keys.len; let saved = path.len;
            if c == 123 {
                let rc = string_token(s, p, keys); if rc != 0 { return rc; }
                segment(path, keys[k..]); if find(nodes, keys, id, nodes.len, keys[k..]) >= 0 { return 3; }
                p = json::skip_space(s, p); if p >= s.len || s[p] != 58 { return 1; } p += 1;
            } else { index_key(keys, count); segment(path, keys[k..]); }
            let rc = parse_one(s, p, budget - 1, id, k, nodes, keys, path); if rc != 0 { return rc; }
            p = json::skip_space(s, p); if p >= s.len || (s[p] != 44 && s[p] != close) { return 1; }
            while path.len > saved { path.pop(); } count += 1;
            if s[p] == close { p += 1; break; } p = json::skip_space(s, p + 1);
        } }
    } else if c == 34 { let rc = valid_string(s, p); if rc != 0 { return rc; } }
    else if c == 110 && p + 4 <= s.len && s[p..p + 4] == "null" { p += 4; }
    else if c == 116 && p + 4 <= s.len && s[p..p + 4] == "true" { p += 4; }
    else if c == 102 && p + 5 <= s.len && s[p..p + 5] == "false" { p += 5; }
    else if !number(s, p) { return 1; }
    nodes[id].stop = p; nodes[id].next = nodes.len; return 0;
}
fn parse(s: const u8[:], limit: i64, nodes: Node[>..]&, keys: u8[>..]&, path: u8[>..]&, offset: i64&) -> i64 {
    nodes.clear(); keys.clear(); path.clear(); offset = 0; if limit < 0 || limit > 128 { return 5; }
    let rc = parse_one(s, offset, limit, -1, 0, nodes, keys, path); if rc != 0 { return rc; }
    offset = json::skip_space(s, offset); if offset != s.len { return 1; } return 0;
}
