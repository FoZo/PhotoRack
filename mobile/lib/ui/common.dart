import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../l10n/app_localizations.dart';
import '../vault/vault_image.dart';

extension LocalizedContext on BuildContext {
  AppLocalizations get l => AppLocalizations.of(this);
  ColorScheme get cs => Theme.of(this).colorScheme;
  TextTheme get tt => Theme.of(this).textTheme;
}

/// Display name of a folder: the virtual `/users` root is localized, everything else
/// keeps the name the server sent.
String localFolderName(BuildContext context, String path, String name) => path == '/users' ? context.l.allUsers : name;

/// True for a path inside another user's personal space (`/users/<name>/...`), where [self] is
/// the signed-in username (their own space is also reachable below `/users`).
bool inOtherUsersSpace(String path, String? self) {
  final m = RegExp(r'^/users/([^/]+)').firstMatch(path);
  return m != null && m.group(1) != self;
}

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  const units = ['KB', 'MB', 'GB', 'TB'];
  var v = bytes / 1024;
  var i = 0;
  while (v >= 1024 && i < units.length - 1) {
    v /= 1024;
    i++;
  }
  return '${v.toStringAsFixed(v >= 100 ? 0 : 1)} ${units[i]}';
}

String formatDuration(int? ms) {
  if (ms == null) return '';
  final s = (ms / 1000).round();
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final sec = s % 60;
  String two(int n) => n.toString().padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(sec)}' : '$m:${two(sec)}';
}

String formatDateTime(BuildContext context, DateTime? d) {
  if (d == null) return '';
  final loc = Localizations.localeOf(context).toString();
  return DateFormat.yMMMd(loc).add_Hm().format(d.toLocal());
}

String formatDate(BuildContext context, DateTime d) =>
    DateFormat.yMMMEd(Localizations.localeOf(context).toString()).format(d.toLocal());

/// A day heading such as "Saturday, 12 April 2025" (capitalized like the month titles).
String formatDay(BuildContext context, DateTime d) {
  final s = DateFormat.yMMMMEEEEd(Localizations.localeOf(context).toString()).format(d.toLocal());
  return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

/// A titled group of media (a heading and its grid).
typedef MediaGroupOf = ({String title, List<Media> items});

/// The media by day, in the order they come (a date order, either direction). Media without a
/// date form a group without a title.
List<MediaGroupOf> dayGroups(List<Media> items, String Function(DateTime day) title) {
  final out = <MediaGroupOf>[];
  String? last;
  for (final m in items) {
    final d = (m.takenAt ?? m.modifiedAt)?.toLocal();
    final key = d == null ? '' : '${d.year}-${d.month}-${d.day}';
    if (out.isEmpty || key != last) out.add((title: d == null ? '' : title(d), items: <Media>[]));
    last = key;
    out.last.items.add(m);
  }
  return out;
}

String formatMonth(BuildContext context, String month) {
  final parts = month.split('-');
  if (parts.length != 2) return month;
  final d = DateTime(int.tryParse(parts[0]) ?? 1970, int.tryParse(parts[1]) ?? 1);
  final s = DateFormat.yMMMM(Localizations.localeOf(context).toString()).format(d);
  return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

/// Localized error text. Server messages are English, so the UI maps the
/// stable error `code` to a translated string and never shows the raw message
/// (except for unknown codes, as a last resort).
String errorText(BuildContext context, Object e) {
  final l = context.l;
  if (e is ApiException) return apiErrorMessage(l, e);
  if (e is FileSystemException) return e.message;
  return l.errGeneric;
}

/// Pure mapping of an [ApiException] to a localized message.
String apiErrorMessage(AppLocalizations l, ApiException e) => errorCodeText(l, e.code, status: e.status, retryAfter: e.retryAfter);

/// Maps an error code (or a stored string) to localized text.
String errorCodeText(AppLocalizations l, String code, {int? status, int? retryAfter}) {
  switch (code) {
    case 'network':
      return l.errNetwork;
    case 'too_many_requests':
      return l.errTooMany(retryAfter ?? 60);
    case 'ip_blocked':
      return l.errIpBlocked;
    case 'ip_not_allowed':
      return l.errIpNotAllowed;
    case 'captcha_required':
      return l.errCaptcha;
    case 'quota_exceeded':
      return l.errQuota;
    case 'forbidden':
      return l.errForbidden;
    case 'not_found':
      return l.errNotFound;
    case 'unsupported_type':
      return l.errUnsupported;
    case 'bad_request':
      return l.errBadRequest;
    case 'unauthorized':
      return l.errUnauthorized;
    case 'mfa_required':
      return l.errMfaRequired;
    case 'mfa_enrollment_required':
      return l.errMfaEnrollment;
    case 'conflict':
      return l.errConflict;
    case 'payload_too_large':
      return l.errTooLarge;
    case 'internal':
      return l.errInternal;
    case 'insufficient_storage':
      return l.errInsufficientStorage;
    case 'vault_corrupt':
      return l.errVaultCorrupt;
    case 'vault_locked':
      return l.errVaultLocked;
    case 'vault_busy':
      return l.errVaultBusy;
    case 'vault_bad_secret':
      return l.errVaultBadSecret;
    case 'use_vault_api':
      return l.errUseVaultApi;
    case 'vault_backup':
      return l.backupVaultBlocked;
  }
  if (status != null) {
    if (status == 423) return l.errVaultLocked;
    if (status == 507) return l.errInsufficientStorage;
    if (status == 401) return l.errUnauthorized;
    if (status == 403) return l.errForbidden;
    if (status == 404) return l.errNotFound;
    if (status >= 500) return l.errInternal;
  }
  // Unknown machine codes are not shown raw; free text comes from local errors.
  return RegExp(r'^[a-z0-9_]+$').hasMatch(code) ? l.errGeneric : code;
}

void showSnack(BuildContext context, String msg, {bool error = false}) {
  final m = ScaffoldMessenger.maybeOf(context);
  if (m == null) return;
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    content: Text(msg),
    behavior: SnackBarBehavior.floating,
    backgroundColor: error ? context.cs.errorContainer : null,
    showCloseIcon: error,
  ));
}

void showError(BuildContext context, Object e) => showSnack(context, errorText(context, e), error: true);

Future<bool> confirm(BuildContext context, String title, {String? body, String? action, bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: body == null ? null : Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.l.cancel)),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: c.cs.error, foregroundColor: c.cs.onError) : null,
          onPressed: () => Navigator.pop(c, true),
          child: Text(action ?? c.l.ok),
        ),
      ],
    ),
  );
  return r ?? false;
}

Future<String?> promptText(BuildContext context, String title,
    {String initial = '', String? hint, String? action, bool obscure = false, TextInputType? keyboard, String? Function(String)? validator}) {
  final ctrl = TextEditingController(text: initial);
  String? err;
  return showDialog<String>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setState) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          obscureText: obscure,
          keyboardType: keyboard,
          decoration: InputDecoration(hintText: hint, errorText: err),
          onSubmitted: (_) {
            final v = ctrl.text.trim();
            final e = validator?.call(v);
            if (e != null) {
              setState(() => err = e);
            } else {
              Navigator.pop(c, v);
            }
          },
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(c.l.cancel)),
          FilledButton(
            onPressed: () {
              final v = ctrl.text.trim();
              final e = validator?.call(v);
              if (e != null) {
                setState(() => err = e);
              } else {
                Navigator.pop(c, v);
              }
            },
            child: Text(action ?? c.l.ok),
          ),
        ],
      ),
    ),
  );
}

/// Validates a new file or folder name per API.md (no '/', no leading '.', <= 255 bytes).
String? validateName(BuildContext context, String v) {
  if (v.isEmpty || v.contains('/') || v.contains('\\') || v.startsWith('.') || v.length > 255) {
    return context.l.errInvalidName;
  }
  return null;
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});
  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator());
}

class EmptyView extends StatelessWidget {
  const EmptyView({super.key, required this.icon, required this.title, this.subtitle, this.action});
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 56, color: context.cs.outline),
            const SizedBox(height: 16),
            Text(title, style: context.tt.titleMedium, textAlign: TextAlign.center),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(subtitle!, style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant), textAlign: TextAlign.center),
            ],
            if (action != null) ...[const SizedBox(height: 20), action!],
          ]),
        ),
      );
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, this.onRetry});
  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => EmptyView(
        icon: Icons.cloud_off_outlined,
        title: errorText(context, error),
        action: onRetry == null ? null : FilledButton.tonalIcon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: Text(context.l.retry)),
      );
}

/// Authenticated thumbnail. The cache key contains the thumbVersion so edited
/// files refresh while untouched ones are never re-downloaded.
class PhotoThumb extends StatelessWidget {
  const PhotoThumb({super.key, required this.api, required this.id, required this.version, this.size = 'sm', this.fit = BoxFit.cover, this.cacheWidth, this.overlay = false})
      : media = null;

  /// Thumbnail of any media; vault items use the in-memory-only provider.
  PhotoThumb.media({super.key, required this.api, required Media this.media, this.size = 'sm', this.fit = BoxFit.cover, this.cacheWidth, this.overlay = false})
      : id = media.id,
        version = media.thumbVersion;
  final Media? media;
  final ApiClient api;
  final int id;
  final String version;
  final String size;
  final BoxFit fit;
  final int? cacheWidth;

  /// Drawn over another picture: nothing while loading or after an error, so what is under it stays visible.
  final bool overlay;

  @override
  Widget build(BuildContext context) {
    final bg = context.cs.surfaceContainerHighest;
    final vm = media;
    if (vm != null && vm.isVault) return VaultThumb(api: api, url: api.thumbUrlFor(vm, size: size), fit: fit, cacheWidth: cacheWidth);
    return CachedNetworkImage(
      imageUrl: api.thumbUrl(id, version, size: size),
      cacheKey: 'm$id-$version-$size',
      httpHeaders: api.authHeaders,
      fit: fit,
      memCacheWidth: cacheWidth,
      fadeInDuration: const Duration(milliseconds: 120),
      placeholder: (_, _) => overlay ? const SizedBox.shrink() : ColoredBox(color: bg),
      errorWidget: (_, _, _) => overlay ? const SizedBox.shrink() : ColoredBox(color: bg, child: Icon(Icons.broken_image_outlined, color: context.cs.outline)),
    );
  }
}

/// Vault thumbnail: RAM-only image, never cached on disk.
class VaultThumb extends StatelessWidget {
  const VaultThumb({super.key, required this.api, required this.url, this.fit = BoxFit.cover, this.cacheWidth});
  final ApiClient api;
  final String url;
  final BoxFit fit;
  final int? cacheWidth;

  @override
  Widget build(BuildContext context) {
    final bg = context.cs.surfaceContainerHighest;
    ImageProvider p = VaultImage(api, url);
    if (cacheWidth != null) p = ResizeImage(p, width: cacheWidth, policy: ResizeImagePolicy.fit);
    return Image(
      image: p,
      fit: fit,
      gaplessPlayback: true,
      frameBuilder: (c, child, frame, sync) => frame == null ? ColoredBox(color: bg) : child,
      errorBuilder: (_, _, _) => ColoredBox(color: bg, child: Icon(Icons.lock_outline, color: context.cs.outline)),
    );
  }
}

/// Square grid cell for a media item.
class MediaTile extends StatelessWidget {
  const MediaTile({
    super.key,
    required this.api,
    required this.media,
    required this.onTap,
    this.onLongPress,
    this.selected = false,
    this.selecting = false,
    this.cacheWidth = 300,
  });
  final ApiClient api;
  final Media media;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool selected;
  final bool selecting;
  final int cacheWidth;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Semantics(
      label: media.name,
      button: true,
      selected: selected,
      child: KeyboardActivatable(
        onActivate: onTap,
        onLongPress: onLongPress,
        child: RepaintBoundary(
          child: Stack(fit: StackFit.expand, children: [
            AnimatedPadding(
              duration: const Duration(milliseconds: 120),
              padding: EdgeInsets.all(selected ? 8 : 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(selected ? 8 : 0),
                child: PhotoThumb.media(api: api, media: media, cacheWidth: cacheWidth),
              ),
            ),
            if (media.isVideo)
              Positioned(
                right: 4,
                bottom: 4,
                child: _Badge(children: [
                  const Icon(Icons.play_arrow_rounded, size: 14, color: Colors.white),
                  if (media.durationMs != null) Text(formatDuration(media.durationMs), style: const TextStyle(color: Colors.white, fontSize: 11)),
                ]),
              ),
            if (media.favorite && !selecting)
              const Positioned(left: 4, top: 4, child: Icon(Icons.favorite, size: 16, color: Colors.white, shadows: [Shadow(blurRadius: 4)])),
            if (selecting)
              Positioned(
                left: 6,
                top: 6,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? cs.primary : Colors.black26,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: selected ? Icon(Icons.check, size: 15, color: cs.onPrimary) : null,
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Tap target that also works with a hardware keyboard / D-pad: it is
/// focusable (arrow keys move focus between siblings through the default
/// directional focus shortcuts), Enter/Space/Select activates, and a ring is
/// drawn while focused.
class KeyboardActivatable extends StatelessWidget {
  const KeyboardActivatable({super.key, required this.onActivate, required this.child, this.onLongPress, this.radius = 0});
  final VoidCallback onActivate;
  final VoidCallback? onLongPress;
  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (has) {
        if (has) Scrollable.ensureVisible(context, alignment: 0.5, duration: const Duration(milliseconds: 120));
      },
      onKeyEvent: (node, e) {
        if (e is KeyDownEvent &&
            (e.logicalKey == LogicalKeyboardKey.enter ||
                e.logicalKey == LogicalKeyboardKey.numpadEnter ||
                e.logicalKey == LogicalKeyboardKey.select ||
                e.logicalKey == LogicalKeyboardKey.space)) {
          onActivate();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Builder(builder: (c) {
        final focused = Focus.of(c).hasFocus;
        return GestureDetector(
          onTap: onActivate,
          onLongPress: onLongPress,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: focused ? Border.all(color: c.cs.primary, width: 3) : null,
            ),
            child: child,
          ),
        );
      }),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(6)),
        child: Row(mainAxisSize: MainAxisSize.min, children: children),
      );
}

/// Selected media and folders across a screen; shared by grids and the selection bar.
class SelectionController extends ChangeNotifier {
  final Map<String, Media> _items = {};
  final Map<String, Folder> _folders = {};
  bool get active => _items.isNotEmpty || _folders.isNotEmpty || _forced;
  bool _forced = false;
  int get count => _items.length + _folders.length;
  List<Media> get items => _items.values.toList();
  List<Folder> get folders => _folders.values.toList();
  bool contains(int id) => _items.containsKey('$id');
  bool has(Media m) => _items.containsKey(m.key);
  bool hasFolder(String path) => _folders.containsKey(path);

  void _after() {
    if (_items.isEmpty && _folders.isEmpty) _forced = false;
    notifyListeners();
  }

  void toggle(Media m) {
    if (_items.remove(m.key) == null) _items[m.key] = m;
    _after();
  }

  void toggleFolder(Folder f) {
    if (_folders.remove(f.path) == null) _folders[f.path] = f;
    _after();
  }

  void addAll(Iterable<Media> ms) {
    for (final m in ms) {
      _items[m.key] = m;
    }
    notifyListeners();
  }

  void clear() {
    _items.clear();
    _folders.clear();
    _forced = false;
    notifyListeners();
  }
}

/// Square-cell grid sliver for plain media lists.
/// A heading and a grid per group; [onOpen] gets the index in all groups together, so the
/// viewer swipes through every group in order.
List<Widget> mediaGroupSlivers(
  BuildContext context, {
  required ApiClient api,
  required List<MediaGroupOf> groups,
  required int columns,
  required double gap,
  required SelectionController selection,
  required void Function(int index) onOpen,
}) {
  final out = <Widget>[];
  var start = 0;
  for (final g in groups) {
    final offset = start;
    out
      ..add(
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
            child: Row(
              children: [
                Expanded(child: Text(g.title, style: Theme.of(context).textTheme.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis)),
                Text('${g.items.length}', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      )
      ..add(MediaSliverGrid(api: api, items: g.items, columns: columns, gap: gap, selection: selection, onOpen: (i) => onOpen(offset + i)));
    start += g.items.length;
  }
  return out;
}

class MediaSliverGrid extends StatelessWidget {
  const MediaSliverGrid({super.key, required this.api, required this.items, required this.columns, required this.selection, required this.onOpen, this.gap = 2});

  /// Gap between cells (smaller in compact layout).
  final double gap;
  final ApiClient api;
  final List<Media> items;
  final int columns;
  final SelectionController selection;
  final void Function(int index) onOpen;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final cw = ((width / columns) * MediaQuery.devicePixelRatioOf(context)).round().clamp(120, 600);
    return ListenableBuilder(
      listenable: selection,
      builder: (context, _) => SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, mainAxisSpacing: gap, crossAxisSpacing: gap),
        delegate: SliverChildBuilderDelegate(
          (context, i) {
            final m = items[i];
            return MediaTile(
              key: ValueKey(m.key),
              api: api,
              media: m,
              cacheWidth: cw,
              selecting: selection.active,
              selected: selection.has(m),
              onTap: () => selection.active ? selection.toggle(m) : onOpen(i),
              onLongPress: () => selection.toggle(m),
            );
          },
          childCount: items.length,
        ),
      ),
    );
  }
}
