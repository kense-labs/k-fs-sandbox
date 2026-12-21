import std;
import fs_sandbox from "..";

fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}

fn main() {
    var sb = fs_sandbox::Sandbox { .. };
    let _ = fs_sandbox::make_sandbox("/jail", sb);
    var k: i64 = 0;
    for i in 0..16 {
        var rel: const u8[:] = "a";
        var want = true;
        if i == 0 { rel = "."; }
        else if i == 1 { rel = "a"; }
        else if i == 2 { rel = "a/b"; }
        else if i == 3 { rel = "a/b/.."; }
        else if i == 4 { rel = "a/b/../c"; }
        else if i == 5 { rel = "a/./b//c"; }
        else if i == 6 { rel = "x/y/../../z"; }
        else if i == 7 { rel = "a/.."; }
        else if i == 8 { rel = ".."; want = false; }
        else if i == 9 { rel = "../a"; want = false; }
        else if i == 10 { rel = "a/../.."; want = false; }
        else if i == 11 { rel = "a/b/../../../c"; want = false; }
        else if i == 12 { rel = "/etc"; want = false; }
        else if i == 13 { rel = ""; want = false; }
        else if i == 14 { rel = "a\\b"; want = false; }
        else { rel = "./../secret"; want = false; }

        var out: u8[>..] = [];
        let rc = fs_sandbox::open_beneath(sb, rel, out);
        var ok = true;
        if want {
            if rc != 0 || !starts_with(out[..], "/jail") { ok = false; }
        } else {
            if rc == 0 || out.len != 0 { ok = false; }
        }
        law(k, want, rc == 0, ok);
        k += 1;
    }
    var stripped: u8[>..] = [];
    let rc_s = fs_sandbox::strip_root(sb, "/jail/a/b", stripped);
    let ok_ex = rc_s == 0 && stripped[..] == "a/b" && fs_sandbox::is_within(sb, "/jail/a") && !fs_sandbox::is_within(sb, "/jail2/a") && fs_sandbox::can_open_beneath(sb, "a/b");
    law(k, true, rc_s == 0, ok_ex);
}
