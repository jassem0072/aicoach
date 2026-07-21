# Fixes Needed for Video Upload and Analysis

## Problems Identified

### Problem 1: Analysis API Connection Failed
- **Error**: `fetch failed` when trying to analyze video
- **Root Cause**: Environment variable `ANALYSIS_API_URL` not being read properly
- **Current**: `http://localhost:8000` (default)
- **Should be**: `http://analysis-api:8000` (Docker container name)

### Problem 2: Video Won't Play After Upload
- **Error**: Video streaming fails
- **Root Cause**: Video path mismatch between upload and streaming
- **Issue**: Backend uses relative path `./uploads/videos/` but Docker container expects `/app/uploads/`

## Solutions

### Fix 1: Add Missing Environment Variable
The docker-compose file needs `ANALYSIS_API_URL` environment variable for the backend service.

**Current docker-compose.cpu.no-frontend.yml:**
```yaml
environment:
  - NODE_ENV=production
  - DATABASE_URL=postgresql://postgres:postgres123@postgres:5432/pitch_sense
  - PYTHON_API_URL=http://analysis-api:8000
  - JWT_SECRET=your-secret-key-change-in-production
  - JWT_EXPIRATION=7d
```

**Should be:**
```yaml
environment:
  - NODE_ENV=production
  - DATABASE_URL=postgresql://postgres:postgres123@postgres:5432/pitch_sense
  - ANALYSIS_API_URL=http://analysis-api:8000
  - JWT_SECRET=your-secret-key-change-in-production
  - JWT_EXPIRATION=7d
```

### Fix 2: Fix Video Upload Path
The backend uploads to `./uploads/videos` but needs absolute path `/app/uploads/videos`

**In videos.controller.ts (line ~32):**
```typescript
// CURRENT
destination: './uploads/videos',

// SHOULD BE
destination: '/app/uploads/videos',
```

### Fix 3: Check if `node-fetch` is installed
Node 20 has built-in `fetch`, but it might not work properly in the Docker container. May need to install `node-fetch` package.

## Quick Fix Commands

1. Update docker-compose file
2. Rebuild backend container
3. Restart services

