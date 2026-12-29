import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/backup/background.dart';
import 'package:photorack/backup/backup_engine.dart';
import 'package:photorack/backup/quick_check.dart';
import 'package:photorack/core/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const cfg = BackupConfig(albumIds: ['cam', 'dl']);
  final t = DateTime(2026, 12, 29, 10);
  String? look({int cam = 10, DateTime? changed, BackupConfig c = cfg, String db = 'a.db'}) =>
      QuickCheck.describe(c, db, [(id: 'cam', count: cam, modified: changed ?? t), (id: 'dl', count: 0, modified: null)]);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the look changes with every change a backup cares about', () {
    final same = look();
    expect(look(), same);
    // Neither the order of the albums nor the one of the choice matters.
    expect(QuickCheck.describe(const BackupConfig(albumIds: ['dl', 'cam']), 'a.db', [(id: 'dl', count: 0, modified: null), (id: 'cam', count: 10, modified: t)]), same);
    for (final other in [
      look(cam: 11),
      look(changed: t.add(const Duration(seconds: 1))),
      look(db: 'b.db'),
      look(c: cfg.copyWith(includeVideos: false)),
      look(c: cfg.copyWith(albumIds: ['cam', 'dl', 'x'])),
    ]) {
      expect(other, isNot(same));
    }
    expect(QuickCheck.describe(cfg, 'a.db', [(id: 'cam', count: 3, modified: null)]), isNull);
  });

  test('skips only after a complete backup, for a day, until something changes', () async {
    final q = QuickCheck(await SharedPreferences.getInstance(), 'a.db');
    expect(q.isCurrent(look(), now: t), isFalse);
    await q.done(look(), 10, now: t);
    expect(q.total, 10);
    expect(q.isCurrent(look(), now: t.add(const Duration(hours: 23))), isTrue);
    expect(q.isCurrent(look(), now: t.add(const Duration(hours: 24))), isFalse);
    expect(q.isCurrent(look(), now: t.subtract(const Duration(hours: 1))), isFalse); // the clock was set back
    expect(q.isCurrent(look(cam: 11), now: t), isFalse);
    expect(q.isCurrent(null, now: t), isFalse);
    await q.clear();
    expect(q.isCurrent(look(), now: t), isFalse);
  });

  test('a backup with errors or photos left is not complete', () {
    const p = BackupProgress(phase: BackupPhase.finished, total: 5, backedUp: 5);
    expect(p.complete, isTrue);
    expect(p.copyWith(backedUp: 4).complete, isFalse);
    expect(p.copyWith(errors: const [BackupError('1', 'a', 'x')]).complete, isFalse);
    expect(p.copyWith(phase: BackupPhase.failed).complete, isFalse);
  });

  test('the lock is held between the rare heartbeats', () async {
    final p = await SharedPreferences.getInstance();
    expect(await BackupLock.tryAcquire(p), isTrue);
    await BackupLock.heartbeat(p);
    expect(await BackupLock.tryAcquire(p), isFalse);
    await BackupLock.release(p);
    expect(await BackupLock.tryAcquire(p), isTrue);
  });
}
