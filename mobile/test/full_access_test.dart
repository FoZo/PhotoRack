import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photorack/api/models.dart';
import 'package:photorack/core/providers.dart';
import 'package:photorack/core/storage.dart';
import 'package:photorack/features/folders/folders_page.dart';
import 'package:photorack/ui/common.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('User parses fullAccess and fullAccessActive', () {
    final plain = User.fromJson({'id': 1, 'username': 'a', 'isAdmin': true, 'totpEnabled': false});
    expect(plain.fullAccess, false);
    expect(plain.fullAccessActive, false);
    expect(plain.fullAccessDormant, false);

    final dormant = User.fromJson({'id': 1, 'username': 'a', 'totpEnabled': false, 'fullAccess': true, 'fullAccessActive': false});
    expect(dormant.fullAccess, true);
    expect(dormant.fullAccessDormant, true);

    final active = User.fromJson({'id': 1, 'username': 'a', 'totpEnabled': true, 'fullAccess': true, 'fullAccessActive': true});
    expect(active.fullAccessActive, true);
    expect(active.fullAccessDormant, false);
  });

  test('FullAccessUser parses /meta/privacy entries', () {
    final u = FullAccessUser.fromJson({'id': 3, 'username': 'root', 'displayName': 'Boss', 'active': true});
    expect(u.shownName, 'Boss');
    expect(u.active, true);
    final v = FullAccessUser.fromJson({'id': 4, 'username': 'x', 'displayName': '', 'active': false});
    expect(v.shownName, 'x');
    expect(v.active, false);
  });

  test('library scope only survives for effective full access', () {
    expect(Scopes.effective('library', fullAccessActive: true), 'library');
    expect(Scopes.effective('library', fullAccessActive: false), 'all');
    expect(Scopes.effective('personal', fullAccessActive: false), 'personal');
    expect(Scopes.effective('shared', fullAccessActive: true), 'shared');
  });

  test('/users paths are protected virtual roots', () {
    for (final p in ['/', '/personal', '/shared', '/users', '/users/maria', '/with-me', '/with-me/3']) {
      expect(isShareRoot(p), true, reason: p);
    }
    for (final p in ['/users/maria/Holiday', '/personal/x', '/shared/Family']) {
      expect(isShareRoot(p), false, reason: p);
    }
  });

  test('other user space detection', () {
    expect(inOtherUsersSpace('/users/maria/Holiday', 'admin'), true);
    expect(inOtherUsersSpace('/users/maria', 'admin'), true);
    expect(inOtherUsersSpace('/users/admin/Trips', 'admin'), false);
    expect(inOtherUsersSpace('/users', 'admin'), false);
    expect(inOtherUsersSpace('/personal/x', 'admin'), false);
  });

  test('Folder and Media accept /users virtual paths', () {
    final f = Folder.fromJson({'path': '/users/maria', 'name': 'Maria', 'itemCount': 0, 'folderCount': 1, 'permission': 'write', 'rights': {'read': true, 'create': true, 'edit': true, 'move': true, 'delete': true, 'share': true}});
    expect(f.path, '/users/maria');
    expect(f.rights.create, true);
    final m = Media.fromJson({'id': 9, 'path': '/users/maria/Holiday/a.jpg', 'name': 'a.jpg', 'type': 'image'});
    expect(m.hasPath, true);
    expect(m.path, '/users/maria/Holiday/a.jpg');
  });

  test('browse scope falls back to all when full access is not effective', () async {
    SharedPreferences.setMockInitialValues({'timeline_scope': 'library'});
    final prefs = LocalPrefs(await SharedPreferences.getInstance());
    ProviderContainer make(bool full) => ProviderContainer(overrides: [
          localPrefsProvider.overrideWithValue(prefs),
          fullAccessActiveProvider.overrideWithValue(full),
        ]);
    final off = make(false);
    addTearDown(off.dispose);
    expect(off.read(browseScopeProvider), 'library');
    expect(off.read(effectiveScopeProvider), 'all');
    final on = make(true);
    addTearDown(on.dispose);
    expect(on.read(effectiveScopeProvider), 'library');
    on.read(browseScopeProvider.notifier).set('personal');
    expect(on.read(effectiveScopeProvider), 'personal');
    expect(prefs.timelineScope, 'personal');
  });
}
