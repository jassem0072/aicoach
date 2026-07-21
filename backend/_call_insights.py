import json, time, hmac, hashlib, base64, requests

def b64(b):
    return base64.urlsafe_b64encode(b).rstrip(b"=")

def make_jwt(sub, secret):
    header = b64(json.dumps({"alg": "HS256", "typ": "JWT"}).encode())
    payload = b64(json.dumps({"sub": sub, "email": "x@x.com", "iat": int(time.time()), "exp": int(time.time())+3600}).encode())
    sig = hmac.new(secret.encode(), header + b"." + payload, hashlib.sha256).digest()
    return (header + b"." + payload + b"." + b64(sig)).decode()

SECRET = "your-super-secret-jwt-key-change-in-production"
BASE = "http://localhost:3000"
for UID in ["4ab02614-c562-443d-a341-a9d74b15e55e", "1807d42f-bee5-4c1f-94e0-eb6a275124dd"]:
    token = make_jwt(UID, SECRET)
    H = {"Authorization": f"Bearer {token}"}
    print(f"\n===== USER {UID} =====")
    r = requests.get(BASE + "/coach/insights", headers=H, timeout=90)
    print("insights status", r.status_code)
    if r.status_code == 200:
        d = r.json()
        print("  hasData:", d.get("hasData"), "| drills:", len(d.get("drillRecommendations") or []), "| roleEx:", len(d.get("roleExercises") or []))
        print("  tacticalSummary:", json.dumps(d.get("tacticalSummary")))
        if d.get("drillRecommendations"):
            print("  first drill:", json.dumps(d["drillRecommendations"][0])[:200])
    else:
        print("  body:", r.text[:200])
