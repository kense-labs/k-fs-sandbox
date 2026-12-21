namespace fs_sandbox;
import std;
import .internal.fs_sandbox_core;

struct Sandbox {
    root_len: i64     = 0,
    root:     u8[128] = [0; 128],
}

fn sandbox_diagnostic(rc: i64) -> const u8[:] {
    if rc == 0 { return "ok"; }
    if rc == 1 { return "invalid sandbox root or absolute/forbidden path"; }
    return "path escapes sandbox root";
}

fn make_sandbox(root_path: const u8[:], sb: Sandbox&) -> i64 {
    sb = Sandbox { .. };
    if root_path.len == 0 || root_path.len > 128 || root_path[0] != 47 || fs_sandbox_core::has_forbidden_chars(root_path) {
        return 1;
    }
    var n = root_path.len;
    while n > 1 && root_path[n - 1] == 47 { n -= 1; }
    for i in n { sb.root[i] = root_path[i]; }
    sb.root_len = n;
    return 0;
}

fn open_beneath(sb: Sandbox&, rel_path: const u8[:], resolved: u8[>..]&) -> i64 {
    if sb.root_len == 0 || rel_path.len == 0 || rel_path[0] == 47 || fs_sandbox_core::has_forbidden_chars(rel_path) {
        return 1;
    }
    var seg_off: i64[32] = [0; 32];
    var seg_len: i64[32] = [0; 32];
    var depth:   i64     = 0;
    var i:       i64     = 0;
    while i < rel_path.len {
        while i < rel_path.len && rel_path[i] == 47 { i += 1; }
        if i >= rel_path.len { break; }
        let start = i;
        while i < rel_path.len && rel_path[i] != 47 { i += 1; }
        let seg = rel_path[start..i];
        if seg == "." {
            continue;
        } else if seg == ".." {
            if depth == 0 { return 2; }
            depth -= 1;
        } else {
            if depth >= 32 { return 1; }
            seg_off[(depth) & 31] = start;
            seg_len[depth] = seg.len;
            depth += 1;
        }
    }
    resolved.append(fs_sandbox_core::_k_sub(sb.root[..], 0, sb.root_len));
    for d in depth {
        if !(sb.root_len == 1 && sb.root[0] == 47 && d == 0) {
            resolved.push(47);
        }
        resolved.append(fs_sandbox_core::_k_sub(rel_path, seg_off[(d) & 31], seg_off[(d) & 31] + seg_len[(d) & 31]));
    }
    return 0;
}
