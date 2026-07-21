import urllib.request
import json

token = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJlbWFpbCI6InRlc3QyQGV4YW1wbGUuY29tIiwic3ViOiJjNDE4ZjY2MS0xMWNmLTRwMzUtODllMC0xNDBkMmJiMTQ3MmIiLCJpYXQiOjE3ODQzNTcwNDYsImV4cCI6MTc4NDk2MTg0Nn0.Dv9loTULrJVzxP_pWXVfoiATjDndU7I6f9chGhgmTDk"
req = urllib.request.Request("http://localhost:3000/videos/my-videos", headers={"Authorization": f"Bearer {token}"})
try:
    resp = urllib.request.urlopen(req)
    print(resp.read().decode())
except urllib.error.HTTPError as e:
    print(e.code, e.read().decode())
