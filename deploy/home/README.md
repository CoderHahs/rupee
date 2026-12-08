# Rupee on a computer at home ($0 a month)

Run the stack on a spare computer that stays on: a Raspberry Pi 5, a mini PC,
an old laptop or a Mac mini. Members reach it over Tailscale from anywhere,
and only Plaid's webhook is public, through Tailscale Funnel. Nothing is
opened on your router.

| Part           | Free option                                                                     |
| -------------- | ------------------------------------------------------------------------------- |
| Server         | A computer you already own. Electricity is the only cost                         |
| Private access | Tailscale Personal: free, up to 6 users, Serve and Funnel included                |
| Bank sync      | Plaid Trial: 10 bank logins in production, free (see "Plaid on the free plan")    |
| Backups        | A USB disk plus a free off-site bucket (see "Free backups" in [`../README.md`](../README.md#free-backups)) |

## What the computer needs

- A 64-bit OS: Ubuntu Server 24.04, Debian 12 or Raspberry Pi OS (64-bit).
  The image is published for `amd64` and `arm64`.
- 4 GB of RAM at least (8 GB is comfortable) and 20 GB free disk.
- On a Raspberry Pi, boot from an SSD (USB or NVMe), not the SD card.
  Postgres writes constantly and wears SD cards out.
- Sleep and suspend turned off, and "restart after power loss" turned on in
  the BIOS or firmware if it has that setting.

A Mac works too with Docker Desktop and the Tailscale app, but it has to stay
awake, and Linux is simpler to leave running.

## Steps

1. Install Docker and Tailscale:

   ```sh
   curl -fsSL https://get.docker.com | sh
   curl -fsSL https://tailscale.com/install.sh | sh
   sudo usermod -aG docker "$USER"   # then log out and back in
   sudo tailscale up --ssh
   ```

2. In the [Tailscale admin console](https://login.tailscale.com/admin/dns),
   turn on MagicDNS and HTTPS certificates, and allow Funnel for this machine
   in the tailnet policy file. If you skip that, the first
   `tailscale funnel` command prints a link that turns it on.
3. Give the machine a short name, for example `rupee`, in the admin console.
   `APP_DOMAIN` is then `rupee.<your-tailnet>.ts.net`.
4. Get the deploy files: `git clone https://github.com/CoderHahs/rupee && cd rupee/deploy`.
5. Fill in `rupee.env` from `rupee.env.example`, then `chmod 600 rupee.env`:
   - `FORK_PLAID_WEBHOOK_URL=https://<APP_DOMAIN>:8443/webhooks/plaid`
   - A backup repository: see [Free backups](../README.md#free-backups).
6. Continue with "First deploy" in [`../README.md`](../README.md), from step 3.

## Keeping it running

- Every service restarts on its own after a reboot (`restart: unless-stopped`),
  and Tailscale keeps its `serve` and `funnel` settings.
- Updates: set a new `RUPEE_IMAGE` in `rupee.env`, then
  `docker compose --env-file rupee.env pull && docker compose --env-file rupee.env up -d`.
  The web container runs migrations when it starts.
- Turn on Ubuntu's unattended security upgrades:
  `sudo apt install unattended-upgrades`.
- A small UPS is worth it if power cuts are common where you live.

## What it costs

Nothing beyond the computer and its power. A Raspberry Pi 5 or a mini PC draws
roughly 5 to 15 W, a few dollars of electricity a year.
