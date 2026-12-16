# Sync edit triggers

## What is here

`generate_sync_edit_triggers.sql` is a helper query. It is **not** a migration and Flyway never runs it.
Run against a database, it prints the `DROP TRIGGER` / `CREATE TRIGGER` statements for every table that
a van or camp laptop uploads to the central server.

## Why the triggers exist

A row uploaded from a laptop is marked `Processed = 'P'`. If someone edits that row later, it has to
be uploaded again, which needs `Processed` set back to `'U'`. Most code that edits rows does not do that,
so the edit never reached central.

Each uploaded table therefore has a `BEFORE UPDATE` trigger named `trg_sync_edit_<table>`. It sets
`Processed` to `'U'` when an already uploaded row is changed, unless the change is one of the sync's own
writes (it changes `SyncedDate`, `VanSerialNo`, `CentralID` or `LastDownSyncDate`, or sets `Processed`
itself to another value).

One more write is left alone: the vendor poller records each poll of an open diagnostic order in
`last_polled_at`, every few seconds. An update that changes `last_polled_at` is not an edit
(`dbiemr/V169__Sync_Edit_Trigger_Ignore_Order_Poll.sql`). A job that writes bookkeeping onto uploaded
rows needs the same treatment, or its rows are uploaded again on every sync.

The triggers act only where `db_iemr.t_sync_local_setting` has `van_edit_resync = '1'`. MMU-API sets
that at start-up on a van or camp laptop. On the central server it stays `'0'` and the triggers do nothing.

The `db_identity` triggers read that `db_iemr` table, so the account that runs the `db_identity`
migrations needs `SELECT` on `db_iemr.t_sync_local_setting`. Without it, saves to those tables fail.

The triggers are installed by `dbiemr/V166__Sync_Edit_Resync_Triggers.sql` and
`dbidentity/V44__Sync_Edit_Resync_Triggers.sql`.

## Why a generator is needed

MySQL cannot create a trigger from a prepared statement or inside a stored procedure, so a migration
cannot loop over the tables. Every trigger has to be written out in the migration file. The generator
writes them, so nobody types a hundred near-identical statements by hand.

## When to run it

Whenever a table is added to the upload, that is, a new non-master row in `db_iemr.m_synctabledetail`.
Without its trigger, edits to that table after upload will not reach central.

## How to run it

Use a database that has the full `m_synctabledetail` list and the new table already created (a database
built from the migrations, a camp laptop or the central server). The query only reads.

```
mysql -N -r --init-command="SET @target_schema='db_iemr'"     < docs/sync/generate_sync_edit_triggers.sql
mysql -N -r --init-command="SET @target_schema='db_identity'" < docs/sync/generate_sync_edit_triggers.sql
```

It prints one trigger per table that is in `m_synctabledetail`, is not a master table, and has the
`Processed`, `SyncedDate` and `VanSerialNo` columns. `CentralID`, `LastDownSyncDate` and `last_polled_at`
are compared only on tables that have them.

## What to do with the output

1. Keep only the statements for the new table or tables.
2. Paste them into a **new** migration in the matching folder (`dbiemr` or `dbidentity`). Do not edit a
   migration that has already been merged.
3. If the table is uploaded but the generator does not print it, the table is missing one of the three
   columns above. Add the column to the database you are generating from, run the generator again, and
   put both the `ALTER TABLE` and the trigger in the new migration, the column first.

To see which uploaded tables have no trigger yet, compare the generator's output with:

```
SELECT trigger_schema, trigger_name FROM information_schema.triggers WHERE trigger_name LIKE 'trg_sync_edit_%';
```
