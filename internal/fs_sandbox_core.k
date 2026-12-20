namespace fs_sandbox_core;
import std;

fn has_forbidden_chars(s: const u8[:]) -> bool {
    return contains(s, 0) || contains(s, 92);
}
