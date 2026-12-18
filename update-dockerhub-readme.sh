#!/bin/bash

set -euo pipefail

usage() {
  echo "Usage: DOCKER_USERNAME=... DOCKER_PASSWORD=... $0 <namespace/repo> [DockerHub.md]"
  echo "  Env: DOCKERHUB_API (default https://hub.docker.com), DOCKER_USERNAME, DOCKER_PASSWORD"
}

repo="${1:-}"
readme="${2:-DockerHub.md}"

if [[ -z "$repo" || "$repo" != */* || ! -f "$readme" ]]; then
  usage
  exit 1
fi

export DOCKERHUB_REPO="$repo" DOCKERHUB_README="$readme" DOCKERHUB_API="${DOCKERHUB_API:-https://hub.docker.com}"
export DOCKERHUB_LOGIN_SH="$(dirname "$(realpath "${BASH_SOURCE[0]}")")/login.sh"
python3 - <<'PY'
import base64
import json
import os
import subprocess
import sys
import urllib.error
import urllib.request

def read_creds():
    cfg_dir = os.environ.get("DOCKER_CONFIG", os.path.expanduser("~/.docker"))
    cfg_path = os.path.join(cfg_dir, "config.json")
    try:
        with open(cfg_path, encoding="utf-8") as f:
            cfg = json.load(f)
    except (OSError, json.JSONDecodeError):
        return None, None
    auths = cfg.get("auths", {})
    for key in ("https://index.docker.io/v1/", "index.docker.io", "registry-1.docker.io"):
        auth = (auths.get(key) or {}).get("auth")
        if auth:
            try:
                decoded = base64.b64decode(auth).decode("utf-8")
                return tuple(decoded.split(":", 1))
            except Exception:
                break
    return None, None

def creds():
    u = os.environ.get("DOCKER_USERNAME")
    p = os.environ.get("DOCKER_PASSWORD")
    if u and p:
        return u, p
    u, p = read_creds()
    if u and p:
        return u, p
    # push 后宿主 ~/.docker/config.json 可能被外部改写而丢失 auths，重新执行本地 login.sh
    login_sh = os.environ.get("DOCKERHUB_LOGIN_SH", "")
    if login_sh and os.path.isfile(login_sh) and os.access(login_sh, os.X_OK):
        r = subprocess.run([login_sh], capture_output=True, text=True)
        if r.returncode == 0:
            return read_creds()
        print("login.sh failed: " + r.stderr.strip(), file=sys.stderr)
    return None, None

username, password = creds()
if not username or not password:
    print("Missing DOCKER_USERNAME / DOCKER_PASSWORD (and no docker login config found)", file=sys.stderr)
    sys.exit(1)

api = os.environ["DOCKERHUB_API"].rstrip("/")
repo = os.environ["DOCKERHUB_REPO"]
readme_path = os.environ["DOCKERHUB_README"]

def request(url, payload, token=None, method=None):
    data = json.dumps(payload).encode("utf-8")
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = "Bearer " + token
    req = urllib.request.Request(url, data=data, headers=headers, method=method or "POST")
    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            body = resp.read().decode("utf-8", "replace")
            return resp.status, body
    except urllib.error.HTTPError as e:
        body = e.read().decode("utf-8", "replace")
        print(f"Docker Hub API error {e.code} for {url}: {body}", file=sys.stderr)
        sys.exit(1)

status, body = request(
    f"{api}/v2/users/login",
    {"username": username, "password": password},
)
try:
    token = json.loads(body).get("token")
except json.JSONDecodeError:
    token = None
if not token:
    print("Docker Hub login failed: no token in response", file=sys.stderr)
    sys.exit(1)

with open(readme_path, encoding="utf-8") as f:
    full_description = f.read()

status, body = request(
    f"{api}/v2/repositories/{repo}/",
    {"full_description": full_description},
    token=token,
    method="PATCH",
)
if not 200 <= status < 300:
    print(f"Docker Hub update failed with HTTP {status}: {body}", file=sys.stderr)
    sys.exit(1)
print(f"Updated Docker Hub description for {repo}")
PY
