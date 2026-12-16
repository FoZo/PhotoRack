import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/api_client.dart';
import '../../backup/backup_controller.dart';
import '../../core/providers.dart';
import '../../core/storage.dart';
import '../../ui/common.dart';

/// The servers and accounts kept on this phone: switch, sign in again, add or remove one.
Future<void> showAccountsSheet(BuildContext context, WidgetRef ref) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => const _AccountsSheet(),
    );

class _AccountsSheet extends ConsumerWidget {
  const _AccountsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final auth = ref.watch(authProvider);
    final backupId = ref.watch(backupAccountProvider).value?.id;
    final activeId = auth.account?.id;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: ListView(shrinkWrap: true, children: [
          ListTile(title: Text(l.accountsTitle, style: context.tt.titleLarge)),
          for (final a in auth.accounts)
            ListTile(
              leading: CircleAvatar(child: Text(a.label.characters.first.toUpperCase())),
              title: Text(a.label, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(
                [
                  a.url,
                  if (!a.signedIn) l.accountSignedOut,
                  if (a.id == backupId && a.signedIn) l.accountBackupHere,
                ].join('\n'),
                maxLines: 3,
              ),
              isThreeLine: !a.signedIn || a.id == backupId,
              selected: a.id == activeId,
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                if (a.id == activeId) const Icon(Icons.check),
                PopupMenuButton<String>(
                  tooltip: l.more,
                  onSelected: (v) async {
                    if (v != 'remove') return;
                    final ok = await confirm(context, l.accountRemove, body: l.accountRemoveConfirm(a.label, a.url), action: l.accountRemove, danger: true);
                    if (!ok) return;
                    await ref.read(authProvider.notifier).removeAccount(a.id);
                    ref.invalidate(backupAccountProvider);
                  },
                  itemBuilder: (_) => [PopupMenuItem(value: 'remove', child: Text(l.accountRemove))],
                ),
              ]),
              onTap: () async {
                Navigator.pop(context);
                if (!a.signedIn) {
                  context.push(Uri(path: '/add-account', queryParameters: {'url': a.url}).toString());
                } else if (a.id != activeId) {
                  await ref.read(authProvider.notifier).switchTo(a.id);
                }
              },
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.add),
            title: Text(l.accountAdd),
            onTap: () {
              Navigator.pop(context);
              context.push('/add-account');
            },
          ),
        ]),
      ),
    );
  }
}

/// Moves the active account to a new address of its server (see AuthController.changeAddress).
Future<void> showChangeAddressDialog(BuildContext context, WidgetRef ref) async {
  final l = context.l;
  final auth = ref.read(authProvider);
  final url = await promptText(
    context,
    l.changeAddress,
    initial: auth.serverUrl ?? '',
    hint: 'https://photos.example.com',
    action: l.continueLabel,
    keyboard: TextInputType.url,
    validator: (v) {
      final u = ApiClient.normalizeServerUrl(v);
      return u.isEmpty || Uri.tryParse(u)?.host.isEmpty != false ? l.errInvalidUrl : null;
    },
  );
  if (url == null || !context.mounted) return;
  if (ApiClient.normalizeServerUrl(url) == ApiClient.normalizeServerUrl(auth.serverUrl ?? '')) return;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final r = await ref.read(authProvider.notifier).changeAddress(url);
  final text = switch (r) {
    AddressChange.changed => l.addressChanged,
    AddressChange.unreachable => l.addressUnreachable,
    AddressChange.otherServer => l.addressOtherServer,
    AddressChange.cannotVerify => l.addressCannotVerify,
    AddressChange.signedOut => l.addressCannotVerify,
  };
  if (r == AddressChange.changed) {
    messenger?.showSnackBar(SnackBar(content: Text(text), behavior: SnackBarBehavior.floating));
    return;
  }
  if (!context.mounted) return;
  final signIn = r == AddressChange.otherServer || r == AddressChange.cannotVerify;
  final go = await confirm(context, l.changeAddress, body: text, action: signIn ? l.accountSignInThere : null);
  if (go && signIn && context.mounted) {
    context.push(Uri(path: '/add-account', queryParameters: {'url': ApiClient.normalizeServerUrl(url)}).toString());
  }
}

/// Lets the user pick which signed-in account receives the phone backup.
Future<void> pickBackupAccount(BuildContext context, WidgetRef ref) async {
  final l = context.l;
  final accounts = ref.read(authProvider).accounts.where((a) => a.signedIn).toList();
  final current = ref.read(backupAccountProvider).value?.id;
  final picked = await showDialog<Account>(
    context: context,
    builder: (c) => SimpleDialog(
      title: Text(l.backupServerPick),
      children: [
        for (final a in accounts)
          ListTile(
            leading: Icon(a.id == current ? Icons.radio_button_checked : Icons.radio_button_unchecked),
            title: Text(a.label),
            subtitle: Text(a.url),
            onTap: () => Navigator.pop(c, a),
          ),
      ],
    ),
  );
  if (picked == null || picked.id == current) return;
  await ref.read(secureStoreProvider).setBackupAccount(picked.id);
  ref.invalidate(backupAccountProvider);
  await ref.read(backupControllerProvider.notifier).refreshCounts();
}
