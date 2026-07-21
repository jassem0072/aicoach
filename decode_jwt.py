import base64
import json
import re

payload = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJlbWFpbCI6InRlc3QyQGV4YW1wbGUuY29tIiwic3ViOiJjNDE4ZjY2MS0xMWNmLTRwMzUtODllMC0xNDBkMmJiMTQ3MmIiLCJpYXQiOjE3ODQzNTcwNDYsImV4cCI6MTc4NDk2MTg0Nn0.Dv9loTULrJVzxP_pWXVfoiATjDndU7I6f9chGhgmTDk'
parts = payload.split('.')
# base64url decode
padded = parts[1] + '=='
decoded = base64.urlsafe_b64decode(padded.replace('-', '+').replace('_', '/'))
print(decoded)
print(json.dumps(json.loads(decoded), indent=2))
