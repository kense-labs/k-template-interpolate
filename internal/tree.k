namespace tree;
import std;
import json;
import .text_utf8;
struct Node { start: i64, stop: i64 = 0, next: i64 = 0, key: i64, end_key: i64, parent: i64, kind: u8 }
inline fn message(rc: i64) -> const u8[:] { if rc == 0 { return "ok"; } if rc == 1 { return "malformed JSON"; } if rc == 2 { return "depth limit"; } if rc == 3 { return "duplicate key"; } if rc == 4 { return "invalid UTF-8"; } return "invalid option"; }
inline fn segment(path: u8[>..]&, key: const u8[:]) {
    path.push(47); for c in key { if c == 47 { path.append("~1"); } else if c == 126 { path.append("~0"); } else { path.push(c); } }
}
inline fn skip_ws(s: const u8[:], p_in: i64) -> i64 {
    var i = p_in; let n = s.len;
    while i >= 0 && i < n { let c = s[i]; if c == 32 || c == 10 || c == 13 || c == 9 { i += 1; } else { break; } }
    return i;
}
inline fn string_token(s: const u8[:], p: i64&, buf: u8[>..]&) -> i64 {
    let i = p; let n = s.len;
    if i < 0 || i >= n || s[i] != 34 { return 1; }
    let end, escaped = json::scan_string(s, i + 1); if end < 0 || end > n || i + 1 > end { return 1; }
    if escaped { let text, ok = json::decode_string(s, i + 1, end, buf); if !ok { return 1; } if !text_utf8::valid(text) { return 4; } }
    else { let text = s[i + 1..end]; if !text_utf8::valid(text) { return 4; } buf.append(text); }
    p = end + 1; return 0;
}
inline fn valid_string(s: const u8[:], p: i64&) -> i64 {
    let i = p; let n = s.len;
    if i < 0 || i >= n || s[i] != 34 { return 1; }
    let end, escaped = json::scan_string(s, i + 1); if end < 0 || end > n || i + 1 > end { return 1; }
    if escaped { var scratch: u8[>..] = []; let text, ok = json::decode_string(s, i + 1, end, scratch); if !ok { return 1; } if !text_utf8::valid(text) { return 4; } } else { if !text_utf8::valid(s[i + 1..end]) { return 4; } }
    p = end + 1; return 0;
}
inline fn digits(s: const u8[:], p: i64&) -> bool {
    var i = p; let n = s.len; let first = i;
    while i >= 0 && i < n && s[i] >= 48 && s[i] <= 57 { i += 1; }
    p = i; return i > first;
}
inline fn number(s: const u8[:], p: i64&) -> bool {
    var i = p; let n = s.len;
    if i >= 0 && i < n && s[i] == 45 { i += 1; }
    if i >= 0 && i < n && s[i] == 48 { i += 1; } else { p = i; if !digits(s, p) { return false; } i = p; }
    if i >= 0 && i < n && s[i] == 46 { i += 1; p = i; if !digits(s, p) { return false; } i = p; }
    if i >= 0 && i < n && (s[i] == 69 || s[i] == 101) { i += 1; if i >= 0 && i < n && (s[i] == 43 || s[i] == 45) { i += 1; } p = i; if !digits(s, p) { return false; } i = p; }
    p = i; return true;
}
inline fn find(nodes: const Node[:], keys: const u8[:], parent: i64, stop: i64, name: const u8[:]) -> i64 {
    let nlen = nodes.len; let klen = keys.len; var i = parent + 1;
    while i >= 0 && i < stop && i < nlen { let nd = nodes[i]; if nd.key >= 0 && nd.key <= nd.end_key && nd.end_key <= klen && keys[nd.key..nd.end_key] == name { return i; } i = nd.next; }
    return -1;
}
inline fn index_key(keys: u8[>..]&, index: i64) { format(keys, index); }
recursive fn parse_one(s: const u8[:], p: i64&, budget: i64, parent: i64, key: i64, nodes: Node[>..]&, keys: u8[>..]&, path: u8[>..]&) -> i64 {
    let n = s.len; var i = skip_ws(s, p); p = i;
    if i < 0 || i >= n { return 1; }
    let c = s[i]; let id = nodes.len; nodes.push(Node { start: i, key: key, end_key: keys.len, parent: parent, kind: c, .. });
    if c == 123 || c == 91 {
        if budget == 0 { return 2; } let close: u8 = if c == 123 { 125 } else { 93 };
        i = skip_ws(s, i + 1); p = i; var count = 0;
        if i >= 0 && i < n && s[i] == close { i += 1; p = i; }
        else { loop {
            let k = keys.len; let saved = path.len;
            if c == 123 {
                let rc = string_token(s, p, keys); if rc != 0 { return rc; }
                let ks = keys[k..keys.len];
                segment(path, ks); if find(nodes[..], keys[..], id, nodes.len, ks) >= 0 { return 3; }
                i = skip_ws(s, p); p = i; if i < 0 || i >= n || s[i] != 58 { return 1; } i += 1; p = i;
            } else { index_key(keys, count); segment(path, keys[k..keys.len]); }
            let rc = parse_one(s, p, budget - 1, id, k, nodes, keys, path); if rc != 0 { return rc; }
            i = skip_ws(s, p); p = i; if i < 0 || i >= n || (s[i] != 44 && s[i] != close) { return 1; }
            while path.len > saved { path.pop(); } count += 1;
            if s[i] == close { i += 1; p = i; break; } i = skip_ws(s, i + 1); p = i;
        } }
    } else if c == 34 { let rc = valid_string(s, p); if rc != 0 { return rc; } i = p; }
    else if c == 110 && i + 4 <= n && s[i..i + 4] == "null" { i += 4; p = i; }
    else if c == 116 && i + 4 <= n && s[i..i + 4] == "true" { i += 4; p = i; }
    else if c == 102 && i + 5 <= n && s[i..i + 5] == "false" { i += 5; p = i; }
    else if !number(s, p) { return 1; }
    if id < nodes.len { nodes[id].stop = p; nodes[id].next = nodes.len; }
    return 0;
}
fn parse(s: const u8[:], limit: i64, nodes: Node[>..]&, keys: u8[>..]&, path: u8[>..]&, offset: i64&) -> i64 {
    nodes.clear(); keys.clear(); path.clear(); offset = 0; if limit < 0 || limit > 128 { return 5; }
    let rc = parse_one(s, offset, limit, -1, 0, nodes, keys, path); if rc != 0 { return rc; }
    offset = skip_ws(s, offset); if offset != s.len { return 1; } return 0;
}
