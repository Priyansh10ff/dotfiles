# Hoodie mode: VPN route (stub)

Not built yet. The lab's route is either **tor** (default, kill switch) or **direct**.

To add a VPN later: put your own provider's WireGuard config here as `wg0.conf` (it is your
account and your key, so it stays out of git: this folder only holds this note). A future
`mochi-hoodie up vpn` would run a WireGuard sidecar on the internal network the same way the
tor sidecar works, so the lab still has no direct route out.
