import std;
import kv_snapshot from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() {
    var k = 0;
    for mask in 8 {
        var log = str(""); var ends: i64[4] = [0; 4];
        for i in 3 {
            var ops = str(""); let del = (mask & (1 << i)) != 0;
            assert(snapshot_log::add_op(ops, "b", if del { "" } else { "v" }, del) == 0);
            assert(snapshot_log::add_op(ops, "a", str(i + 1), false) == 0);
            assert(snapshot_log::commit_batch(log, 2 * i, 2 * i + 2, ops) == 0); ends[i + 1] = log.len;
        }
        for t in 9 { for mode in 3 {
            let at = t - 1; var copy = str(log); if mode == 1 { copy.pop(); } if mode == 2 { copy[1] ^= 1; }
            var state = kv_snapshot::Snapshot { 9, 8, 7 }; var image = str("old"); var rows: snapshot_log::Row[>..] = [];
            let rc = kv_snapshot::snapshot_at(copy, at, image, rows, state);
            let code = if at < 0 { 1 } else if mode == 1 { 4 } else if mode == 2 { 2 } else if at > 6 { 8 } else { 0 };
            var post = state.revision == 9 && state.count == 8 && state.bytes == 7 && image[..] == "old" && rows.len == 0;
            if code == 0 {
                let n = at / 2; let count = if n == 0 { 0 } else if (mask & (1 << (n - 1))) == 0 { 2 } else { 1 };
                post = state.revision == 2 * n && state.bytes == ends[n] && image[..] == log[..ends[n]] && rows.len == count && state.count == count;
                if n > 0 { post = post && image[rows[0].key..rows[0].value] == "a" && image[rows[0].value..rows[0].end] == str(n); }
                if count == 2 { post = post && rows[1].revision == 2 * n && image[rows[1].value..rows[1].end] == "v"; }
            }
            law(k, code == 0, rc == 0, rc == code && post); k += 1;
        } }
    }
}
