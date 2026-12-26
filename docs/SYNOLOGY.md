# Albums from Synology Photos

Albums in Synology Photos are lists of photos. PhotoRack (from 1.15.0) takes over these lists and makes albums of
them. No photos are copied: they must already be in the PhotoRack library, in the same folders or in others.

## 1. Export on the Synology

Log in over SSH as an administrator (Control Panel > Terminal & SNMP > Enable SSH service) and run this as one line.
It only reads the database. The same command is in PhotoRack under **Albums > Import from Synology**.

```sh
sudo -u postgres psql synofoto -At -c "SELECT json_build_object('album', a.id, 'name', a.name, 'owner', (SELECT to_jsonb(o)->>'name' FROM user_info o WHERE o.id = a.id_user), 'created', a.create_time, 'item', u.id_item, 'major', u.is_major, 'folder', f.name, 'file', u.filename, 'size', u.filesize) FROM normal_album a JOIN many_item_has_many_normal_album m ON m.id_normal_album = a.id JOIN unit u ON u.id_item = m.id_item JOIN folder f ON f.id = u.id_folder ORDER BY a.id, m.sequence, u.id" > /tmp/photorack-albums.txt
```

Check the result:

```sh
wc -l /tmp/photorack-albums.txt     # number of files in all albums, must not be 0
head -2 /tmp/photorack-albums.txt   # two lines that start with {"album" : ...
```

Copy the file to your computer, for example by way of a shared folder:
`cp /tmp/photorack-albums.txt /volume1/homes/<your user>/`.

There is one file for everybody. It holds the names of all albums and photos of all users, so do not publish it, and
delete it from the Synology and from your computer when you are done.

## 2. Import in PhotoRack

1. Log in as the user who should own the albums.
2. Open **Albums > Import from Synology** and choose the file. You see every album, whose it was, how many of its
   photos were found, and examples of those that were not. Nothing has been changed yet.
   The albums are listed by owner. Only your own are ticked: those whose owner has the same name as you, by user name
   or displayed name. If the names differ, tick the box next to the right owner.
3. Tick the albums you want and press **Import**.

Every user does this with their own account and the same file, and picks their own albums. Only photos the user can
open in PhotoRack are found. For an album that several people should see, import it once and then share it.

An administrator can also do it for others (from 1.16.0): choose the user in **Import for**. The photos are then looked
up among those of that user, and the albums belong to that user. This needs active full access: the account has it, and
two-step verification with an authenticator app is on. A passkey or codes by e-mail are not enough.

You can repeat the import. An album of the same name is added to, and nothing is added twice.

## How photos are found

The file name must be the same, and also either the size or the whole folder path. When several files match, the one
in the most similar folder is taken. A photo that was renamed is not found.

## What is not taken over

- Who an album was shared with, its cover and its order.
- Albums by condition may be missing, or have no photos: they can be stored as a rule instead of a list.
- Further files of one photo, such as the JPEG next to a RAW file or the video of a live photo: only the main file
  goes into the album (another one if the main file was not found).

## The file

One line for every file of an album:

```json
{"album" : 5, "name" : "Rome", "owner" : "anna", "created" : 1700000000, "item" : 1, "major" : true, "folder" : "/Trips/Rome", "file" : "IMG_1.jpg", "size" : 4662000}
```

`album` and `name` say which album the line belongs to; `folder`, `file` and `size` which file it is. Lines with the
same `item` are files of one photo, and `major` marks the main one.

The database of Synology Photos is not documented by Synology. If the command reports an error after an update of
Synology Photos, please open an issue with the error text, not with the file.
