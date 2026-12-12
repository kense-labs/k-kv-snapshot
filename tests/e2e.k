import std;
import kv_snapshot from "..";
import os;
fn fixture() -> u8[>..] {
    let path = str("kv-", random_seed()); var log = str(""); var ops = str("");
    assert(snapshot_log::add_op(ops, "ns/b", "old", false) == 0);
    assert(snapshot_log::add_op(ops, "ns/a", "", false) == 0);
    assert(snapshot_log::add_op(ops, "ns2/x", "other", false) == 0);
    assert(snapshot_log::commit_file(path, log, 0, 2, ops) == 0);
    let before = str(log); ops.clear();
    assert(snapshot_log::add_op(ops, "ns/b", "new", false) == 0);
    assert(snapshot_log::add_op(ops, "ns/a", "", true) == 0);
    let valid = str(ops); assert(snapshot_log::add_op(ops, "ns/a", "again", false) == 0);
    assert(snapshot_log::commit_file(path, log, 2, 5, ops) == 6 && log[..] == before[..]);
    var disk = str(""); assert(read_file(path, disk) && disk[..] == before[..]);
    assert(snapshot_log::commit_file(path, log, 2, 5, valid) == 0);
    var rows: snapshot_log::Row[>..] = []; assert(snapshot_log::range_at(log, 2, "ns/", "ns0", rows) == 0 && rows.len == 2);
    assert(log[rows[0].key..rows[0].value] == "ns/a" && rows[0].end == rows[0].value && log[rows[1].value..rows[1].end] == "old");
    assert(snapshot_log::range_at(log, 5, "ns/", "ns0", rows) == 0 && rows.len == 1 && log[rows[0].value..rows[0].end] == "new");
    assert(snapshot_log::range_at(log, 5, "z", "", rows) == 0 && rows.len == 0);
    assert(write_file(path, log[..log.len - 1])); disk.clear(); assert(read_file(path, disk) && delete_file(path));
    var state = snapshot_log::Recovery { .. }; assert(snapshot_log::replay(disk, rows, state) == 0 && state.torn && state.latest == 2 && rows.len == 3 && state.valid == before.len);
    assert(snapshot_log::commit_batch(disk, 2, 5, valid) == 4);
    var recovered = str(disk[..state.valid]); assert(snapshot_log::commit_batch(recovered, 2, 5, valid) == 0 && recovered[..] == log[..]); return recovered;
}
fn main() {
    var log = fixture(); var image = str(""); var rows: snapshot_log::Row[>..] = []; var state = kv_snapshot::Snapshot { .. };
    assert(kv_snapshot::snapshot_at(log, 4, image, rows, state) == 0 && state.count == 3 && state.revision == 2 && image.len < log.len);
    let saved = str(image); let path = str("snapshot-", random_seed());
    assert(kv_snapshot::save(path, image) == 0);
    assert(kv_snapshot::snapshot_at(log, 5, image, rows, state) == 0 && state.count == 2 && state.revision == 5);
    log.clear();
    assert(kv_snapshot::restore(path, image, rows, state) == 0 && state.count == 3 && state.revision == 2 && image[..] == saved[..]);
    assert(image[rows[1].value..rows[1].end] == "old");
    var file = str(""); assert(read_file(path, file));
    for cut in file.len {
        assert(write_file(path, file[..cut]) && kv_snapshot::restore(path, image, rows, state) == 9 && image[..] == saved[..] && state.count == 3);
    }
    file[10] ^= 1; assert(write_file(path, file) && kv_snapshot::restore(path, image, rows, state) == 9 && rows.len == 3);
    assert(delete_file(path) && kv_snapshot::snapshot_diagnostic(9) == "snapshot seal mismatch"); print("E2E OK");
}
