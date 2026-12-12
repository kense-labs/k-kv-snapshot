namespace kv_snapshot;
import std;
import .internal.snapshot_log;
import os;
import .internal.snapshot_crc;
struct Snapshot { revision: i64 = 0, count: i64 = 0, bytes: i64 = 0 }
fn snapshot_diagnostic(rc: i64) -> const u8[:] {
    if rc == 8 { return "future revision"; } if rc == 9 { return "snapshot seal mismatch"; }
    return snapshot_log::batch_diagnostic(rc);
}
// Materialize an independent, replayable prefix and its sorted live-key index.
// A gap in revisions selects the last committed batch at or before the request.
fn snapshot_at(log: const u8[:], at: i64, image: u8[>..]&, rows: snapshot_log::Row[>..]&, out: Snapshot&) -> i64 {
    if at < 0 { return 1; }
    var state = snapshot_log::Recovery { .. }; var history: snapshot_log::Row[>..] = [];
    let code = snapshot_log::replay(log, history, state); if code != 0 { return code; }
    if state.torn { return 4; } if at > state.latest { return 8; }
    var stop = 0; var revision = 0;
    for row in history { if row.revision > at { break; } stop = row.end + 4; revision = row.revision; }
    var live: snapshot_log::Row[>..] = [];
    let rc = snapshot_log::range_at(log[..stop], revision, "", "", live); if rc != 0 { return rc; }
    image.clear(); image.append(log[..stop]); rows.clear(); for item in live { rows.push(item); }
    out = Snapshot { revision, live.len, stop }; return 0;
}
// Persist a length and checksum alongside the log so truncation on a batch
// boundary cannot silently produce an older snapshot.
fn save(path: const u8[:], image: const u8[:]) -> i64 {
    var recovery = snapshot_log::Recovery { .. }; var history: snapshot_log::Row[>..] = [];
    let rc = snapshot_log::replay(image, history, recovery); if rc != 0 { return rc; } if recovery.torn { return 4; }
    var sealed = str("KS01"); snapshot_log::word(sealed, image.len); sealed.append(image);
    let crc = snapshot_crc::checksum(sealed); snapshot_log::word(sealed, crc);
    if !write_file_atomic(path, sealed) { return 7; } return 0;
}
fn restore(path: const u8[:], image: u8[>..]&, rows: snapshot_log::Row[>..]&, out: Snapshot&) -> i64 {
    let id = os_reader::open(path); if id == 0 { return 7; } defer os_reader::close(id);
    var data = str(""); loop { let n = os_reader::read(id, data, 65536); if n < 0 { return 7; } if n == 0 { break; } if data.len > 16777228 { return 5; } }
    if data.len < 12 || data[..4] != "KS01" || snapshot_crc::read32(data, 4) != data.len - 12 { return 9; }
    if !snapshot_crc::verify(data[..data.len - 4], snapshot_crc::read32(data, data.len - 4)) { return 9; }
    let log = data[8..data.len - 4]; var recovery = snapshot_log::Recovery { .. }; var history: snapshot_log::Row[>..] = [];
    let rc = snapshot_log::replay(log, history, recovery); if rc != 0 { return rc; }
    return snapshot_at(log, recovery.latest, image, rows, out);
}
