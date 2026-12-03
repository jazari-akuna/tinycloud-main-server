# Weekly update

Every Sunday at 05:20 Shenzhen time, just after the 05:00 restart window (Saturday 22:20/23:20 in Switzerland, `weekly-update.timer`), `weekly-update.sh`:

1. runs `health.py` (containers, every site in `sso/apps.yml`, sign-in and proxy settings, storage, firewall),
2. backs up the databases, sign-in data and hub data to `/root/container-backups/weekly/<date>` (4 weeks kept),
3. updates every Docker app to its newest image (Authelia only if the new version accepts the current settings),
   Portainer, Nextcloud's apps, and Claude Code,
4. runs `check-and-repair.sh`: `health.py` again, and if something fails:
   - `self_repair.py` tries simple fixes first (start or restart the app, finish a Nextcloud upgrade,
     switch maintenance mode off, reload the proxy, restart failed services), then the checks run again;
   - only if something still fails, Claude (Opus, medium effort, as user sagan) gets `REPAIR.md` and the
     failing checks. It isn't called when it's signed out, when a usage limit is at 90% or more with no paid extra usage
     left (`claude-usage.py`), or when it already failed on exactly the same checks the week before;
     those cases show on the hub as something for you to do.
   Whether Claude is signed in and has usage left is checked at the start of every run and shown on the hub.
5. writes the result to the hub (`/home/sagan/hub/data/maintenance.json`) and the full log to
   `/var/log/weekly-update/<date>/`.

Run it by hand: `sudo systemctl start weekly-update.service`, then `journalctl -u weekly-update -f`.
Checks only: `sudo python3 ops/health.py`.

When an update needs a restart, `reboot-if-required.timer` restarts the server at 05:00 Shenzhen time (22:00 or 23:00 in Switzerland), the hour that suits both. The server's clock stays on UTC.

After every restart, `after-restart.timer` runs `after-restart.sh` ten minutes after boot: the same `check-and-repair.sh` (health check, simple fixes, then Claude only if needed). Its result shows on the hub too (`/home/sagan/hub/data/after-restart.json`).

## Host network tuning (one-off)

`ops/host-network.sh`, run once as root, makes this server send with BBR instead of the Linux
default. It matters when the owner is far away: on a path that loses packets for reasons other
than congestion, the default reads every loss as a full pipe and slows to a crawl. Measured from
China on 2026-12-03, at the same load, 20 MB over SSH took 52 seconds before and 8.8 seconds after.

    sudo bash ops/host-network.sh

It keeps working after a restart (`/etc/sysctl.d/95-network-tuning.conf`). The script says how to undo it.
