# Deploying Rupee

Rupee runs on one small machine (2 CPUs, 4 GB or more) on your tailnet
(design §3.1, option A). Members reach the whole app over Tailscale. The
internet reaches only Plaid's webhook, through Tailscale Funnel.

```text
tailnet ── tailscale serve  :443  ─┐
                                   ├─ Caddy 127.0.0.1:8080  the whole app ──┐
internet ─ tailscale funnel :8443 ─┘   Caddy 127.0.0.1:8081  RUPEE_PUBLIC_PATHS, else 404
                                                                            │
                         web, worker ── Postgres (Unix socket only), Redis ─┘
                         backup ─────── restic → bucket or disk
```

Tailscale terminates TLS on the machine itself, so traffic is encrypted until
it reaches the loopback interface. Rails keeps `force_ssl` and `assume_ssl` on.

## Where to run it

The stack is the same everywhere. Only the machine and the backup target
change.

| Where                                              | Cost a month             | Good for                                         |
| -------------------------------------------------- | ------------------------ | ------------------------------------------------ |
| [A computer at home](home/README.md)               | $0 (a few $ of power a year) | Your own household. The simplest free option  |
| [Oracle Cloud Always Free](oracle/README.md)       | $0                       | No computer at home to leave on                  |
| [AWS](aws/README.md)                               | About $34                | Managed encrypted volumes, KMS and S3            |

Tailscale's free Personal plan (up to 6 users) and Plaid's free Trial plan
(see [below](#plaid-on-the-free-plan)) cover the rest, so the first two
options cost nothing.

## Files

| File                | Purpose                                                                    |
| ------------------- | -------------------------------------------------------------------------- |
| `compose.yml`       | The stack. Nothing binds to a public interface                             |
| `Caddyfile`         | The tailnet listener and the public allowlist                              |
| `rupee.env.example` | Every variable the stack needs. Copy it to `rupee.env` (git-ignored)       |
| `backup.sh`         | restic backups, retention and checks (design §7.4)                         |
| `backup-cron.sh`    | Schedules `backup.sh` inside the `backup` service                          |
| `home/`             | Running on a computer at home                                              |
| `oracle/`           | Running on an Oracle Cloud Always Free VM                                  |
| `aws/`              | CloudFormation for the VM, encrypted volumes, KMS key and backup bucket    |

## First deploy

First prepare the machine with the guide for [home](home/README.md),
[Oracle](oracle/README.md) or [AWS](aws/README.md).

1. Install Docker and Tailscale on the machine, then `sudo tailscale up`.
2. Copy this directory to the machine. Fill in `rupee.env` from
   `rupee.env.example` and `chmod 600 rupee.env`. Put the four keys marked
   `[password manager]` in your password manager too.
3. Initialize the backup repository once:
   `docker compose --env-file rupee.env run --rm --entrypoint sh backup -c "apk add --no-cache restic >/dev/null && sh /opt/rupee/backup.sh init"`
4. Start the stack: `docker compose --env-file rupee.env up -d`.
5. Publish the two listeners:
   - `sudo tailscale serve --bg --https=443 http://127.0.0.1:8080` (tailnet only)
   - `sudo tailscale funnel --bg --https=8443 http://127.0.0.1:8081` (public)
6. Check the allowlist from outside the tailnet (a phone off Wi-Fi works):
   `curl -s -o /dev/null -w "%{http_code}" https://<APP_DOMAIN>:8443/accounts` should print 404.
7. Check that `FORK_PLAID_WEBHOOK_URL` in `rupee.env` is
   `https://<APP_DOMAIN>:8443/webhooks/plaid`. Rupee sends it to Plaid with
   every new link, so Plaid reaches the webhook through Funnel. Without it
   Plaid is given the tailnet address, which it cannot reach.
8. If you are moving an existing database here, run
   `docker compose --env-file rupee.env exec web bin/rails fork:plaid_ledger_backfill`
   once, so every Plaid Item already created counts against the cap.

## Plaid on the free plan

Plaid's [Trial plan](https://support.plaid.com/hc/en-us/articles/39994173227159-What-is-the-Plaid-Trial-plan)
gives real production data for free, with a cap of 10 Items. An Item is one
bank login, so a login that covers a checking account and a card is one Item.

- Set `PLAID_ENV=production` once Plaid has approved production access on the
  Trial plan.
- Removing an Item does not give its slot back, and linking the same login
  twice uses two. Rupee keeps a ledger of every Item created and:
  - shows "N of 10 Plaid Items used" on the Connections page (`/connections`)
    and in the add-account chooser, and warns there when
    two or fewer are left;
  - asks for confirmation before each new link, and lists the banks already
    connected with a **Fix** button that uses update mode, which costs no Item;
  - refuses to finish a link that duplicates a connected login, before the
    token is exchanged, as [Plaid recommends](https://plaid.com/docs/link/duplicate-items/);
  - refuses to open Link at all once the cap is reached.
- If Items were created outside this instance (another app on the same Plaid
  team, or testing before the ledger existed), set
  `PLAID_ITEMS_USED_ELSEWHERE` to that number. The Plaid dashboard shows the
  real count.
- Moving from Trial to a paid plan cannot be undone. When Rupee serves other
  households, raise `PLAID_ITEM_CAP` to the new plan's limit.
- The Trial plan covers US and Canadian banks only. For anything else, import
  CSV or QIF files from the bank under Import.

## Free backups

The `backup` service runs `backup.sh backup` at 03:30 UTC every night,
`check` on Sundays and `check-data` on the first of each month. Each run
logs to `docker compose logs backup`.

- The database is dumped with `pg_dump --format=custom` straight into restic,
  so no unencrypted dump is written to disk, and a failed dump leaves no
  snapshot.
- Active Storage is snapshotted from its volume.
- Retention keeps 7 daily, 4 weekly and 12 monthly snapshots.
- Redis is not backed up. It holds queues and caches only.
- restic encrypts every snapshot with `RESTIC_PASSWORD` before it leaves the
  machine, so the storage provider only sees ciphertext.

One household's snapshots take well under 1 GB for years, so any of these
free targets is enough. Set `RESTIC_REPOSITORY` in `rupee.env` to one of:

| Target                                   | Free allowance        | `RESTIC_REPOSITORY`                                                                         |
| ---------------------------------------- | --------------------- | ------------------------------------------------------------------------------------------- |
| A USB disk or second drive               | Your disk             | `/backups/rupee`, with `RUPEE_BACKUP_DIR` set to the disk's mount point                      |
| [Backblaze B2](https://www.backblaze.com/cloud-storage/pricing) | First 10 GB | `s3:https://s3.<region>.backblazeb2.com/<bucket>/rupee`, with an application key as `AWS_*` |
| [Cloudflare R2](https://developers.cloudflare.com/r2/pricing/)  | 10 GB a month | `s3:https://<account id>.r2.cloudflarestorage.com/<bucket>/rupee`, `AWS_DEFAULT_REGION=auto` |
| [Oracle Object Storage](oracle/README.md#backups-in-oracle-object-storage) | 20 GB | See the Oracle guide                                                                      |

A disk in the same house as the server does not survive a fire or a theft,
so a home server should also back up to one of the buckets. To keep a second
copy, run restic's `copy` command from the first repository to the second
now and then, or switch `RESTIC_REPOSITORY` and initialize a second
repository with the same password.

### Restore

On a scratch host with the same `rupee.env`, and restic installed with the
`RESTIC_*` and `AWS_*` variables from it exported (for a disk repository, use
the disk's path on the host instead of `/backups`):

1. Start only the database: `docker compose --env-file rupee.env up -d db`.
2. Restore it:
   `restic dump latest --tag database /rupee_production.dump | docker compose --env-file rupee.env exec -T db pg_restore --no-owner -U rupee -d rupee_production`
3. Restore Active Storage with `restic restore latest --tag storage --target <dir>`
   and copy `<dir>/storage` into the `app-storage` volume.
4. Start the rest and confirm the drill's three checks (design §7.4): the app
   boots, a Plaid access token decrypts, and account and entry counts match
   the source. Record the date in `FORK.md`.

The same steps move Rupee between hosts, for example from a home server to
Oracle or AWS.
