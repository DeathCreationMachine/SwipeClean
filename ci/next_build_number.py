#!/usr/bin/env python3
"""Print the next App Store Connect build number for this bundle ID.

Reads ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH, and BUNDLE_ID from the environment.
Never prints secret values. Falls back to 1 if the API cannot be reached.
"""
import json, os, sys, time, urllib.request

bundle_id = os.environ.get("BUNDLE_ID", "com.khalidsaif.swipeclean")
key_id = os.environ.get("ASC_KEY_ID", "")
issuer = os.environ.get("ASC_ISSUER_ID", "")
key_path = os.environ.get("ASC_KEY_PATH", "")

def fallback(reason):
    print(f"next_build_number fallback: {reason}", file=sys.stderr)
    print("1")
    sys.exit(0)

if not (key_id and issuer and key_path and os.path.exists(key_path)):
    fallback("missing ASC credentials")

try:
    import jwt  # PyJWT may be absent on the runner
except Exception:
    fallback("PyJWT unavailable")

with open(key_path, "r", encoding="utf-8") as handle:
    private_key = handle.read()

now = int(time.time())
token = jwt.encode(
    {"iss": issuer, "iat": now, "exp": now + 1100, "aud": "appstoreconnect-v1"},
    private_key,
    algorithm="ES256",
    headers={"kid": key_id},
)

def get(url):
    request = urllib.request.Request(url, headers={"Authorization": f"Bearer {token}"})
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.loads(response.read().decode("utf-8"))

try:
    apps = get(f"https://api.appstoreconnect.apple.com/v1/apps?filter[bundleId]={bundle_id}")
    data = apps.get("data") or []
    if not data:
        fallback("app record not found")
    app_id = data[0]["id"]
    builds = get(
        "https://api.appstoreconnect.apple.com/v1/builds"
        f"?filter[app]={app_id}&sort=-version&limit=1"
    )
    latest = 0
    for item in builds.get("data") or []:
        try:
            latest = max(latest, int(item.get("attributes", {}).get("version") or 0))
        except ValueError:
            pass
    print(str(latest + 1))
except Exception as error:
    fallback(str(error))
