# Backups and restore

Admin > Backups makes copies of PhotoRack by itself, keeps several versions and brings any of them back.
It uses [restic](https://restic.net): every version is complete, but only what changed takes up space.

## What is in a backup

| | |
|---|---|
| Database and settings | always: users, albums, favorites, people, shares, and the server key (needed for two-step verification) |
| Photos and videos | if you tick it |
| Vaults | if you tick it; they stay locked and encrypted in the copy, and still need their own password |

Thumbnails and converted videos are left out, the server makes them again.

## Set it up

1. **Where to.** In `.env`, next to `docker-compose.yml` (from 1.13.0 on), then `docker compose up -d`:

   ```sh
   # a folder on the server, best on another disk
   PHOTORACK_BACKUP_HOST_DIR=/mnt/backup/photorack
   # only for another computer or S3: the addresses PhotoRack may connect to
   PHOTORACK_EGRESS_ALLOW=192.168.1.20:22
   # the clock for the schedule
   TZ=Europe/Sofia
   ```

   The folder must be writable for the user PhotoRack runs as (`PHOTORACK_UID`, 1000 by default); a new,
   empty one is prepared automatically.
2. Admin > Backups > **New backup**. Choose the place, what to copy, when, and how many versions to keep.
3. **Copy now**, and look for "Last good copy".

The first copy with photos takes long, the next ones copy only what changed. The card shows the speed and the
time left. When a backup slows other things down, give it a **speed limit** (it applies from the next run on,
and to restoring too).

With **encryption** on, write the password down somewhere outside the server. Without it nobody can open the
backup. A copy on another computer or at a provider should be encrypted; without encryption anyone who can
read it sees the photos and the server key.

When a scheduled backup fails, the administrators get a notification (the bell, and the channels in
Admin > Security).

## Restore

Admin > Backups > **Restore**, choose the version and how:

- **Merge** brings back what is missing: deleted photos, albums, favorites, names of people. Nothing that
  exists now is changed or deleted. Shares and public links come back only if you tick them.
- **Full replace** makes everything as it was on that date. Photos added later go to the trash. The present
  state is saved first as a new version, so you can go back. The server restarts at the end.

Vaults that exist now are never changed by either; deleted ones come back. If a deleted user owned something, a
merge skips it: create the user with the same name first.

## The server is gone

1. Install PhotoRack again with the same `docker-compose.yml` and `.env`, and sign in with the new
   administrator.
   If the photos survived and only the database is lost, the server refuses to start with an empty one: add
   `PHOTORACK_ALLOW_NEW_DB=true` to `.env` for the first start and remove it afterwards.
2. Admin > Backups > New backup, with **the same place** and password. PhotoRack finds the versions there.
   (Signing in to the other computer with a key: a new server has a new key, add it there.)
3. Restore > Full replace. Then sign in with your old user and password.

If you had set `PHOTORACK_SECRET_KEY` in `.env`, put the same value back.

## Without PhotoRack

The copies are ordinary restic repositories. On any computer with restic:

```sh
restic -r /mnt/backup/photorack/photorack snapshots                         # asks for the password
restic -r /mnt/backup/photorack/photorack restore latest --target ./restored
```

Add `--insecure-no-password` when the backup is not encrypted.
