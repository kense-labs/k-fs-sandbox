namespace fs_sandbox;
import std;
import .internal.fs_sandbox_core;

struct Sandbox {
    root_len: i64     = 0,
    root:     u8[128] = [0; 128],
}

inline fn sandbox_diagnostic(rc: i64) -> const u8[:] {
    if rc == 0 { return "ok"; }
    if rc == 1 { return "invalid sandbox root or absolute/forbidden path"; }
    return "path escapes sandbox root";
}

inline fn make_sandbox(root_path: const u8[:], sb: Sandbox&) -> i64 {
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

inline fn can_open_beneath(sb: Sandbox&, rel_path: const u8[:]) -> bool {
    if sb.root_len == 0 || rel_path.len == 0 || rel_path[0] == 47 || fs_sandbox_core::has_forbidden_chars(rel_path) {
        return false;
    }
    var depth: i64 = 0;
    var i:     i64 = 0;
    while i < rel_path.len {
        while i < rel_path.len && rel_path[i] == 47 { i += 1; }
        if i >= rel_path.len { break; }
        let start = i;
        while i < rel_path.len && rel_path[i] != 47 { i += 1; }
        let slen = i - start;
        if slen == 1 && rel_path[start] == 46 {
            continue;
        } else if slen == 2 && rel_path[start] == 46 && rel_path[start + 1] == 46 {
            if depth == 0 { return false; }
            depth -= 1;
        } else {
            if depth >= 32 { return false; }
            depth += 1;
        }
    }
    return true;
}

inline fn is_within(sb: Sandbox&, abs_path: const u8[:]) -> bool {
    if sb.root_len == 0 || abs_path.len < sb.root_len || abs_path[0] != 47 || fs_sandbox_core::has_forbidden_chars(abs_path) {
        return false;
    }
    if sb.root_len == 1 && sb.root[0] == 47 { return true; }
    for i in sb.root_len {
        if abs_path[i] != sb.root[i] { return false; }
    }
    return abs_path.len == sb.root_len || abs_path[sb.root_len] == 47;
}

inline fn strip_root(sb: Sandbox&, abs_path: const u8[:], rel_out: u8[>..]&) -> i64 {
    if !is_within(sb, abs_path) { return 2; }
    if abs_path.len == sb.root_len {
        rel_out.push(46);
        return 0;
    }
    let start = if sb.root_len == 1 && sb.root[0] == 47 { 1 } else { sb.root_len + 1 };
    if start >= abs_path.len {
        rel_out.push(46);
        return 0;
    }
    rel_out.append(abs_path[start..abs_path.len]);
    return 0;
}

inline fn open_beneath(sb: Sandbox&, rel_path: const u8[:], resolved: u8[>..]&) -> i64 {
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
        let slen = i - start;
        if slen == 1 && rel_path[start] == 46 {
            continue;
        } else if slen == 2 && rel_path[start] == 46 && rel_path[start + 1] == 46 {
            if depth == 0 { return 2; }
            depth -= 1;
        } else {
            if depth >= 32 { return 1; }
            seg_off[(depth) & 31] = start;
            seg_len[(depth) & 31] = slen;
            depth += 1;
        }
    }
    resolved.append(sb.root[0..sb.root_len]);
    for d in depth {
        if !(sb.root_len == 1 && sb.root[0] == 47 && d == 0) {
            resolved.push(47);
        }
        let off = seg_off[(d) & 31];
        let len = seg_len[(d) & 31];
        resolved.append(rel_path[off..(off + len)]);
    }
    return 0;
}
