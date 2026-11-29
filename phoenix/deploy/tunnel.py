"""Creates or updates the Cloudflare tunnel for chess-v2.gertjvr.com. Safe to rerun.

    python3 -I phoenix/deploy/tunnel.py <file holding a Cloudflare API token> phoenix/deploy/.env

The token needs Account > Cloudflare Tunnel > Edit, Account > Account Settings > Read and
Zone > DNS > Edit for gertjvr.com. The tunnel token lands in the gitignored .env for apply.sh.
"""

import json, sys, urllib.request, urllib.error

token = open(sys.argv[1]).read().strip()
env_file = sys.argv[2]
HOST = "chess-v2.gertjvr.com"
ZONE = "gertjvr.com"
NAME = "chess-phoenix"
SERVICE = "http://chess-phoenix.chess-phoenix.svc.cluster.local:4000"


def api(method, path, body=None):
    req = urllib.request.Request(
        "https://api.cloudflare.com/client/v4" + path,
        method=method,
        data=json.dumps(body).encode() if body is not None else None,
        headers={"Authorization": "Bearer " + token, "Content-Type": "application/json"},
    )
    try:
        with urllib.request.urlopen(req) as r:
            return json.load(r)["result"]
    except urllib.error.HTTPError as e:
        errors = json.load(e).get("errors")
        sys.exit(f"{method} {path.split('?')[0]} failed {e.code}: {errors}")


accounts = api("GET", "/accounts")
assert len(accounts) == 1, f"expected one account, got {[a['name'] for a in accounts]}"
account = accounts[0]["id"]
print("token:", api("GET", f"/accounts/{account}/tokens/verify")["status"])
zone = api("GET", f"/zones?name={ZONE}")[0]["id"]
print("account and zone found")

existing = api("GET", f"/accounts/{account}/cfd_tunnel?name={NAME}&is_deleted=false")
if existing:
    tunnel = existing[0]["id"]
    print("tunnel exists", tunnel)
else:
    tunnel = api("POST", f"/accounts/{account}/cfd_tunnel", {"name": NAME, "config_src": "cloudflare"})["id"]
    print("tunnel created", tunnel)

api("PUT", f"/accounts/{account}/cfd_tunnel/{tunnel}/configurations",
    {"config": {"ingress": [{"hostname": HOST, "service": SERVICE}, {"service": "http_status:404"}]}})
print("ingress set", HOST, "->", SERVICE)

target = f"{tunnel}.cfargotunnel.com"
records = api("GET", f"/zones/{zone}/dns_records?name={HOST}")
record = {"type": "CNAME", "name": HOST, "content": target, "proxied": True, "comment": "chess Phoenix app via cloudflared on ideafix k3s"}
if records and not records[0]["content"].endswith(".cfargotunnel.com"):
    sys.exit(f"{HOST} already points at {records[0]['type']} {records[0]['content']}; not overwriting")
if records:
    api("PUT", f"/zones/{zone}/dns_records/{records[0]['id']}", record)
    print("dns updated", records[0]["type"], "->", target)
else:
    api("POST", f"/zones/{zone}/dns_records", record)
    print("dns created CNAME ->", target)

tunnel_token = api("GET", f"/accounts/{account}/cfd_tunnel/{tunnel}/token")
lines = [l for l in (open(env_file).read().splitlines() if __import__("os").path.exists(env_file) else []) if not l.startswith("TUNNEL_TOKEN=")]
with open(env_file, "w") as f:
    f.write("\n".join(lines + [f"TUNNEL_TOKEN={tunnel_token}"]) + "\n")
__import__("os").chmod(env_file, 0o600)
print("tunnel token written to", env_file)
