import std;
import fs_sandbox from "..";

fn main() {
    var sb = fs_sandbox::Sandbox { .. };
    assert(fs_sandbox::make_sandbox("/srv/jail/", sb) == 0 && sb.root_len == 9);
    // 01: valid nested relative path with internal .. stays beneath root
    var out: u8[>..] = [];
    assert(fs_sandbox::open_beneath(sb, "a/b/../c/./file.txt", out) == 0);
    assert(out[..] == "/srv/jail/a/c/file.txt");

    // 02: can_open_beneath, is_within, strip_root
    assert(fs_sandbox::can_open_beneath(sb, "a/b/../c") && !fs_sandbox::can_open_beneath(sb, "../etc"));
    assert(fs_sandbox::is_within(sb, "/srv/jail/a/c") && !fs_sandbox::is_within(sb, "/srv/jail2/a"));
    var rel: u8[>..] = [];
    assert(fs_sandbox::strip_root(sb, "/srv/jail/a/c", rel) == 0 && rel[..] == "a/c");
    var rel_root: u8[>..] = [];
    assert(fs_sandbox::strip_root(sb, "/srv/jail", rel_root) == 0 && rel_root[..] == ".");
    assert(fs_sandbox::strip_root(sb, "/etc/passwd", rel_root) == 2);

    // 03: escape attempt and absolute path rejected
    var bad: u8[>..] = [];
    let rc_esc = fs_sandbox::open_beneath(sb, "a/../../etc/passwd", bad);
    assert(rc_esc == 2 && bad.len == 0 && fs_sandbox::sandbox_diagnostic(rc_esc) == "path escapes sandbox root");
    let rc_abs = fs_sandbox::open_beneath(sb, "/etc/passwd", bad);
    assert(rc_abs == 1 && fs_sandbox::sandbox_diagnostic(rc_abs) == "invalid sandbox root or absolute/forbidden path");

    // 04: "." resolves cleanly to sandbox root itself
    var r2: u8[>..] = [];
    assert(fs_sandbox::open_beneath(sb, ".", r2) == 0 && r2[..] == "/srv/jail");

    // 05: relative sandbox root rejected & ok diagnostic
    var bad_sb = fs_sandbox::Sandbox { .. };
    assert(fs_sandbox::make_sandbox("rel/root", bad_sb) == 1);
    assert(fs_sandbox::sandbox_diagnostic(0) == "ok");
    print("E2E OK");
}
