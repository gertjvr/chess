# Deploying the Phoenix app

The Phoenix chess app runs on the ideafix k3s node and is published through a Cloudflare tunnel at `https://chess-v2.gertjvr.com`. The TypeScript app keeps `chess.gertjvr.com` on Cloudflare Workers.

## Shape

- `chess-phoenix` Deployment: one replica with `Recreate`, because LiveView presence lives in one BEAM node and SQLite allows one writer. The database is `/data/chess.db` on the `chess-phoenix-data` PVC (`local-path`). Migrations run when the release boots.
- `cloudflared` Deployment: a remote-managed tunnel. It dials out to Cloudflare, so nothing listens on the host.
- Image: `ghcr.io/gertjvr/chess-phoenix:<git sha>`, built and pushed by `.github/workflows/phoenix.yml` on every push to `main` that touches `phoenix/`.

## One-time setup

1. Run `python3 -I phoenix/deploy/tunnel.py <token file> phoenix/deploy/.env` with a Cloudflare API token that has Account > Cloudflare Tunnel > Edit, Account > Account Settings > Read and Zone > DNS > Edit. It creates the remote-managed tunnel `chess-phoenix`, routes `chess-v2.gertjvr.com` to `http://chess-phoenix.chess-phoenix.svc.cluster.local:4000`, adds the proxied CNAME, and writes `TUNNEL_TOKEN` to `.env`. Rerunning updates the same tunnel and record.
2. Give the cluster the secrets, either way:
   - Infisical: at `/chess-phoenix`, store `SECRET_KEY_BASE` (from `mix phx.gen.secret`) and `TUNNEL_TOKEN`. Put the machine identity in `phoenix/deploy/.env` as `INFISICAL_CLIENT_ID`, `INFISICAL_CLIENT_SECRET` and `INFISICAL_PROJECT_SLUG`.
   - Or directly: put `TUNNEL_TOKEN=...` in `phoenix/deploy/.env`. `apply.sh` generates `SECRET_KEY_BASE` once and keeps it on later runs.
3. After the first image push, make the GHCR package `chess-phoenix` public under the package settings, so k3s can pull it without a pull secret.

`.env` is gitignored. Never commit the token.

## Deploy

On ideafix:

```sh
IMAGE_TAG=<git sha on main> ./phoenix/deploy/apply.sh
```

From a laptop with SSH to ideafix:

```sh
KUBECTL="ssh ideafix kubectl --kubeconfig .kube/config" IMAGE_TAG=<sha> ./phoenix/deploy/apply.sh
```

## Verify

```sh
ssh ideafix kubectl --kubeconfig .kube/config -n chess-phoenix get pods
curl -sI https://chess-v2.gertjvr.com | head -1
corepack pnpm exec tsx .claude/skills/verify-chess/scripts/drive.ts all https://chess-v2.gertjvr.com
```

The last command plays real games, so run it only when you want test games on the live site.
