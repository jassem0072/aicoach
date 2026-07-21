# AiCoach — Complete Project Inventory

Generated: 2026-07-21
Stack: NestJS backend + Flutter Web frontend + Python analysis microservice

---

## 1. Project Structure

```
C:\Users\USER\AiCoach\
├── backend/                    # NestJS API server
│   ├── src/
│   │   ├── auth/               # JWT authentication
│   │   ├── coach/              # AI coaching, tactics board, training schedule
│   │   ├── favorites/          # User favorite teams
│   │   ├── football/           # Football API proxy (api-sports.io)
│   │   ├── matches/            # Live/upcoming/last match endpoints
│   │   ├── news/               # Football news via RSS
│   │   ├── stats/              # Player stats
│   │   ├── users/              # User profiles
│   │   └── videos/             # Video upload, streaming, analysis orchestration
│   ├── Dockerfile
│   └── package.json
├── flutter_front/              # Flutter Web app
│   ├── lib/
│   │   ├── config/             # Colors, theme
│   │   ├── models/             # Data models
│   │   ├── screens/            # UI screens
│   │   ├── services/           # API clients, auth
│   │   └── widgets/            # Reusable UI components
│   └── build/web/              # Compiled web output (served by backend)
├── football_analysis-main/     # Python YOLOv8 analysis microservice
│   ├── analysis_api.py
│   ├── requirements.txt
│   └── input_videos/
├── docker-compose.yml          # Orchestrates backend + postgres + analysis-api
├── test-e2e.ps1                # End-to-end PowerShell test script
├── test_backend.js             # Backend endpoint tests
├── test-matches.ps1            # Match endpoint test script
└── start-all.bat               # Windows startup script
```

---

## 2. Backend — Controllers & API Endpoints

### 2.1 AuthController (`backend/src/auth/auth.controller.ts`)
Prefix: `auth`

| Method | Path | Auth | Description |
|--------|------|------|-------------|
| POST | `/auth/register` | None | Register new user (email, password, firstName, lastName) |
| POST | `/auth/login` | Local guard | Login with email/password, returns JWT |

### 2.2 UsersController (`backend/src/users/users.controller.ts`)
Prefix: `users`

| Method | Path | Auth | Description |
|--------|------|------|-------------|
| GET | `/users/profile` | JWT | Get current user profile (excludes password) |
| PUT | `/users/profile` | JWT | Update user profile |

### 2.3 FavoritesController (`backend/src/favorites/favorites.controller.ts`)
Prefix: `favorites`
Global guard: `@UseGuards(JwtAuthGuard)`

| Method | Path | Auth | Description |
|--------|------|------|-------------|
| GET | `/favorites` | JWT | Get all favorite teams for user |
| POST | `/favorites/teams` | JWT | Add favorite team (body: teamId, teamName, teamCrest) |
| DELETE | `/favorites/teams/:teamId` | JWT | Remove favorite team |

### 2.4 MatchesController (`backend/src/matches/matches.controller.ts`)
Prefix: `matches`

| Method | Path | Auth | Description |
|--------|------|------|-------------|
| GET | `/matches/live` | JWT | Get live match for user's favorite teams |
| GET | `/matches/upcoming` | None | Get upcoming matches (next 7 days) |
| GET | `/matches/next-favorite` | JWT | Get next upcoming match for user's favorites |
| GET | `/matches/last-results` | JWT | Get last match result for each favorite team |
| GET | `/matches/last-results/:teamId` | None | Get last match result for a specific team |

### 2.5 MatchController (`backend/src/football/match.controller.ts`)
Prefix: `matches/detail` (separate from MatchesController to avoid route collision)

| Method | Path | Auth | Description |
|--------|------|------|-------------|
| GET | `/matches/detail/:id` | None | Get match details by external ID (with mock data for 1, 2, 3) |

### 2.6 FootballController (`backend/src/football/football.controller.ts`)
Prefix: `teams`

| Method | Path | Auth | Description |
|--------|------|------|-------------|
| GET | `/teams/search?q=` | None | Search teams by name |
| GET | `/teams/:id` | None | Get team details |
| GET | `/teams/:id/squad` | None | Get team squad |
| GET | `/teams/:id/fixtures` | None | Get team fixtures (last/next params) |

### 2.7 NewsController (`backend/src/news/news.controller.ts`)
Prefix: `news`

| Method | Path | Auth | Description |
|--------|------|------|-------------|
| GET | `/news?category=` | None | Get football news (optionally filtered by category: TACTICAL, SCOUTING, TRANSFER, NEWS) |

### 2.8 StatsController (`backend/src/stats/stats.controller.ts`)
Prefix: `stats`
Global guard: `@UseGuards(JwtAuthGuard)`

| Method | Path | Auth | Description |
|--------|------|------|-------------|
| GET | `/stats/latest` | JWT | Get latest stats for user |
| GET | `/stats/all` | JWT | Get all stats for user |
| POST | `/stats` | JWT | Create new stat entry |

### 2.9 CoachController (`backend/src/coach/coach.controller.ts`)
Prefix: `coach`

| Method | Path | Auth | Description |
|--------|------|------|-------------|
| GET | `/coach/insights` | JWT | Get AI coaching insights for user |
| GET | `/coach/tip` | None | Get daily coaching tip (Gemini AI) |

### 2.10 TrainingScheduleController (`backend/src/coach/training-schedule.controller.ts`)
Prefix: `coach/training-schedule`
Global guard: `@UseGuards(JwtAuthGuard)`

| Method | Path | Auth | Description |
|--------|------|------|-------------|
| GET | `/coach/training-schedule` | JWT | Get user's training schedule |
| POST | `/coach/training-schedule` | JWT | Save training schedule |
| POST | `/coach/training-schedule/regenerate` | JWT | Regenerate training schedule |
| POST | `/coach/training-schedule/slot` | JWT | Add training slot |
| PUT | `/coach/training-schedule/:id` | JWT | Update training slot |
| DELETE | `/coach/training-schedule/:id` | JWT | Delete training slot |
| DELETE | `/coach/training-schedule` | JWT | Delete all training slots |

### 2.11 CoachTacticsBoardController (`backend/src/coach/coach-tactics-board.controller.ts`)
Prefix: `coach/tactics-board`
Global guard: `@UseGuards(JwtAuthGuard)`

| Method | Path | Auth | Description |
|--------|------|------|-------------|
| GET | `/coach/tactics-board?team=` | JWT | Get tactics board positions (team 1 or 2) |
| POST | `/coach/tactics-board` | JWT | Save tactics board positions |
| POST | `/coach/tactics-board/reset` | JWT | Reset tactics board to defaults |
| DELETE | `/coach/tactics-board?team=` | JWT | Delete tactics board |

### 2.12 VideosController (`backend/src/videos/videos.controller.ts`)
Prefix: `videos`

| Method | Path | Auth | Description |
|--------|------|------|-------------|
| POST | `/videos/upload` | JWT + multipart | Upload video file (max 500MB) |
| GET | `/videos` | JWT | Get all videos for user |
| GET | `/videos/my-videos` | JWT | Get user's own videos |
| GET | `/videos/:id` | JWT | Get video details |
| GET | `/videos/:id/stream` | Token (header or query) | Stream raw video with Range support |
| GET | `/videos/:id/thumbnail` | None | Get video thumbnail |
| DELETE | `/videos/:id` | JWT | Delete video |
| POST | `/videos/:id/analyze` | JWT | Trigger AI analysis |
| GET | `/videos/:id/analysis-status` | JWT | Get analysis job status |
| GET | `/videos/:id/analysis` | JWT | Get cached analysis results |
| GET | `/videos/:id/analyzed-stream` | Token (header or query) | Stream analyzed video |
| POST | `/videos/:id/reset-analysis` | JWT | Reset stuck analysis status |
| POST | `/videos/backfill-thumbnails` | JWT | Backfill missing thumbnails |
| POST | `/videos/:id/save-analysis` | JWT | Save analysis data manually |

---

## 3. Backend — Database Entities

### 3.1 User (`backend/src/users/user.entity.ts`)
Table: `users`
- id: UUID (PK)
- email: string (unique)
- password: string (bcrypt hashed)
- firstName: string
- lastName: string
- position: string? (player position)
- teamName: string?
- isPremium: boolean (default false)
- createdAt: Date
- updatedAt: Date

### 3.2 FavoriteTeam (`backend/src/favorites/entities/favorite-team.entity.ts`)
Table: `favorite_teams`
- id: number (auto-increment PK)
- userId: string (FK to users)
- teamId: number (external API team ID)
- teamName: string
- teamCrest: string? (logo URL)
- createdAt: Date

### 3.3 Video (`backend/src/videos/video.entity.ts`)
Table: `videos`
- id: number (auto-increment PK)
- title: string
- description: string?
- filename: string
- filepath: string?
- data: text? (base64 video bytes, select:false)
- thumbnailUrl: string?
- duration: number (seconds)
- metadata: JSON? (size, format, resolution)
- processingStatus: string (pending/processing/completed/failed)
- analysisData: text? (JSON string of AI results)
- analyzedVideoPath: string?
- analyzedVideoFilename: string?
- analysisStatus: string (none/queued/processing/completed/failed)
- analysisJobId: string?
- analysisProgress: number (0-100)
- analysisMessage: string?
- uploadedBy: string (FK to users)
- uploadedAt: Date

### 3.4 PlayerStat (`backend/src/stats/player-stat.entity.ts`)
Table: `player_stats`
- (fields not read in this session, but module exists)

### 3.5 TrainingSchedule (`backend/src/coach/training-schedule.entity.ts`)
- (fields not read in this session, but module exists)

### 3.6 CoachTacticsBoard (`backend/src/coach/coach-tactics-board.entity.ts`)
- (fields not read in this session, but module exists)

### 3.7 Football entities (Team, Player, Fixture)
Table: `teams`, `players`, `fixtures`
- Cached data from api-sports.io

---

## 4. Backend — Services (Business Logic)

### 4.1 AuthService
- register(): Validate DTO, create user with bcrypt password, return JWT
- login(): Validate credentials with local strategy, return JWT
- JWT payload: { sub: userId, email, iat, exp }

### 4.2 MatchesService
External API: `https://v3.football.api-sports.io` (key: `e7568251f6097df607f87d3d76cf1d23`)

| Method | Description |
|--------|-------------|
| `getLiveMatch(userId)` | Fetch all live fixtures, filter to user's favorite teams only |
| `getUpcomingMatches()` | Fetch fixtures for next 7 days, status=NS |
| `getNextFavoriteMatch(userId)` | Fetch next upcoming match for all favorite teams |
| `getLastResultsForTeam(teamId)` | Fetch last completed match for a team |
| `getGlobalRecentResults()` | Fetch last results for popular teams (hardcoded IDs: 541, 33, 39, 157, 48, 529, 61, 1061) |
| `resolveTeamAbbreviations(home, away)` | Generate 3-letter team codes, with collision detection (skips shared words) |

### 4.3 FavoritesService
- getFavorites(userId): List user's favorite teams
- addFavorite(userId, teamId, teamName, teamCrest): Add team to favorites (no duplicates)
- removeFavorite(userId, teamId): Remove team from favorites
- isFavorite(userId, teamId): Check if team is favorited

### 4.4 FootballService
- searchTeams(q): Search teams by name via external API
- getTeam(id): Get team details with caching (5 min)
- getSquad(id): Get team squad with caching (5 min)
- getFixtures(id, last, next): Get team fixtures with caching (5 min)
- getMatch(externalId): Get match details with caching (5 min)

### 4.5 VideosService
- uploadVideo(): Save video file + metadata to DB
- findAll(userId): List user's videos
- findOne(id): Get single video
- triggerAnalysis(): Start async analysis via Python microservice
- getAnalysisStatus(): Poll Python microservice for job status
- getAnalysisResult(): Return cached analysis data
- reconcileAnalysisStatus(): Sync stale analysis states
- watchAnalysisJobs(): Background watcher for completed jobs
- streamFile(): Stream video with HTTP Range support
- resetAnalysis(): Reset stuck analysis status
- backfillMissingThumbnails(): Generate missing thumbnails

### 4.6 NewsService
- getNews(category?): Fetch football news from BBC Sport RSS via rss2json.com
- Categories: TACTICAL, SCOUTING, TRANSFER, NEWS (auto-detected)
- Fallback: 3 hardcoded articles if RSS fetch fails

### 4.7 CoachService
- getCoachingTip(): Get AI tip from Gemini API
- getInsights(userId): Generate coaching insights from analyzed videos
- invalidateCache(userId): Clear cached insights when new video is uploaded

### 4.8 TrainingScheduleService
- findAllByUser(userId): Get user's schedule
- saveSchedule(userId, slots): Save entire schedule
- regenerateSchedule(userId, slots): AI-generate new schedule
- addSlot(userId, slot): Add single training slot
- updateSlot(userId, id, updates): Update slot
- deleteSlot(userId, id): Delete slot
- deleteAllForUser(userId): Clear schedule

### 4.9 CoachTacticsBoardService
- findByUser(userId, team): Get saved tactics board
- savePositions(userId, team, positions, formation): Save board state
- resetToDefaults(userId, team, positions, formation): Reset to default formation
- deleteByUser(userId, team): Delete saved board

---

## 5. Frontend — Screens

### 5.1 LoginScreen (`flutter_front/lib/screens/login_screen.dart`)
- Email/password form with validation
- Navigates to AppShell on success
- Link to SignupScreen

### 5.2 SignupScreen
- Registration form (referenced but not read in this session)

### 5.3 AppShell (`flutter_front/lib/screens/app_shell.dart`)
- Main app container with bottom navigation
- 4 tabs: Hub, Analysis, Match, Coach
- Uses IndexedStack for tab persistence
- Fixed app bar overlay with search and profile icons

### 5.4 DashboardBody (`flutter_front/lib/screens/dashboard_screen.dart`)
Tab: Hub
- AI Insight Card: Daily coaching tip from `/coach/tip`
- Intelligence Feed: Horizontal scrolling news cards from `/news`
- Categories: TACTICAL (primary), SCOUTING (secondary), TRANSFER (tertiary)

### 5.5 AnalysisBody (`flutter_front/lib/screens/analysis_screen.dart`)
Tab: Analysis
- Conditional import: `analysis_screen_mobile.dart` (mobile) or `analysis_screen_web.dart` (web)
- Handles video upload, analysis progress, results display

### 5.6 MatchCenterBody (`flutter_front/lib/screens/match_center_screen.dart`)
Tab: Match
- NEXT MATCH card: Next upcoming match for favorite teams
- LIVE card: Live match for favorite teams (hidden if none)
- LAST MATCHES section: Recent completed matches for favorite teams (with W/L/D badges)
- Each card tap navigates to MatchDetailScreen

### 5.7 CoachBody (`flutter_front/lib/screens/coach_screen.dart`)
Tab: Coach
- Coach Insights: Formation, playing style, ratings (ATTACK/POSSESSION/PRESSING)
- Tactics Board: Interactive draggable player positions, 12 formations supported
- AI Drill Recommendations: Generated from video analysis
- Training Schedule: Weekly schedule with edit/add/regenerate/delete

### 5.8 ProfileScreen (`flutter_front/lib/screens/profile_screen.dart`)
- User profile display and editing (referenced in AppShell)

### 5.9 TeamSearchScreen (`flutter_front/lib/screens/team_search_screen.dart`)
- Search teams by name, add to favorites (referenced in AppShell search icon)

### 5.10 MatchDetailScreen (`flutter_front/lib/screens/match_detail_screen.dart`)
- Full match details: lineups, statistics, events, players
- Navigated to from match cards

---

## 6. Frontend — Services

### 6.1 AuthService (`flutter_front/lib/services/auth_service.dart`)
- Singleton pattern
- Methods: register(), login(), logout(), init()
- Storage: SharedPreferences (token + user data)
- Token retrieval: getToken() for API calls
- Email normalization: trim + lowercase
- Error handling: Corrupt storage cleared on init failure

### 6.2 ApiService (`flutter_front/lib/services/api_service.dart`)
Base URL: `http://localhost:3000` (overridable via `--dart-define=BASE_URL=...`)

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| getLiveMatch() | GET /matches/live | Bearer token | Get live favorite match |
| getCoachingTip() | GET /coach/tip | None | Get AI coaching tip |
| getNews(category) | GET /news?category= | None | Get news articles |
| getUserProfile() | GET /users/profile | Bearer token | Get user profile |
| uploadVideo(...) | POST /videos/upload | Bearer + multipart | Upload video |
| getVideos() | GET /videos | Bearer token | Get all videos |
| getMyVideos() | GET /videos/my-videos | Bearer token | Get user's videos |
| getVideoDetail(id) | GET /videos/:id | Bearer token | Get video details |
| streamVideo(id, token) | GET /videos/:id/stream | Token query | Stream raw video |
| getThumbnail(id) | GET /videos/:id/thumbnail | None | Get thumbnail |
| deleteVideo(id) | DELETE /videos/:id | Bearer token | Delete video |
| analyzeVideo(id) | POST /videos/:id/analyze | Bearer token | Start AI analysis |
| getAnalysisStatus(id) | GET /videos/:id/analysis-status | Bearer token | Poll analysis progress |
| getAnalysisResult(id) | GET /videos/:id/analysis | Bearer token | Get cached results |
| streamAnalyzedVideo(id, token) | GET /videos/:id/analyzed-stream | Token query | Stream analyzed video |
| resetAnalysis(id) | POST /videos/:id/reset-analysis | Bearer token | Reset stuck analysis |
| backfillThumbnails() | POST /videos/backfill-thumbnails | Bearer token | Backfill thumbnails |
| saveAnalysis(id, data) | POST /videos/:id/save-analysis | Bearer token | Save analysis data |
| searchTeams(query) | GET /teams/search?q= | None | Search teams |
| getTeam(id) | GET /teams/:id | None | Get team details |
| getTeamSquad(id) | GET /teams/:id/squad | None | Get team squad |
| getTeamFixtures(id, last, next) | GET /teams/:id/fixtures | None | Get team fixtures |
| getMatchDetail(id) | GET /matches/detail/:id | None | Get match details |
| addFavorite(teamId, name, crest) | POST /favorites/teams | Bearer token | Add favorite team |
| removeFavorite(teamId) | DELETE /favorites/teams/:teamId | Bearer token | Remove favorite team |
| getFavorites() | GET /favorites | Bearer token | Get favorite teams |
| getUpcomingMatches() | GET /matches/upcoming | None | Get upcoming matches |
| getNextFavoriteMatch() | GET /matches/next-favorite | Bearer token | Get next favorite match |
| getLastFavoriteResults() | GET /matches/last-results | Bearer token | Get last results for favorites |
| getCoachInsights() | GET /coach/insights | Bearer token | Get AI insights |
| getTrainingSchedule() | GET /coach/training-schedule | Bearer token | Get training schedule |
| saveTrainingSchedule(slots) | POST /coach/training-schedule | Bearer token | Save schedule |
| regenerateTrainingSchedule(slots) | POST /coach/training-schedule/regenerate | Bearer token | Regenerate schedule |
| getTacticsBoard(team) | GET /coach/tactics-board?team= | Bearer token | Get tactics board |
| saveTacticsBoard(positions, formation, team) | POST /coach/tactics-board | Bearer token | Save tactics board |
| resetTacticsBoard(positions, formation, team) | POST /coach/tactics-board/reset | Bearer token | Reset tactics board |

---

## 7. External Integrations

### 7.1 API Sports Football API
- URL: `https://v3.football.api-sports.io`
- API Key: `e7568251f6097df607f87d3d76cf1d23` (free tier)
- Used for: team search, team details, squads, fixtures, live matches, match details
- Rate limit: Free plan has daily request limits (currently exhausted)

### 7.2 RSS2JSON + BBC Sport RSS
- URL: `https://api.rss2json.com/v1/api.json?rss_url=http://feeds.bbci.co.uk/sport/football/rss.xml`
- Used for: Football news feed
- Fallback: 3 hardcoded news articles

### 7.3 Google Gemini AI
- Used for: Coaching tips (`/coach/tip`) and AI drill recommendations
- Key: Set via `GEMINI_API_KEY` env var

### 7.4 Python Analysis Microservice
- URL: `http://analysis-api:8000` (Docker internal) or `http://localhost:8000`
- Stack: YOLOv8 player tracking + custom analysis pipeline
- Handles: Video upload, frame extraction, player tracking, ball control analysis, output video generation
- Communication: REST API (trigger, poll status, get results)

---

## 8. Data Flow Diagrams

### 8.1 User Registration/Login
1. Flutter: LoginScreen → AuthService.login()
2. Backend: POST /auth/login → LocalAuthGuard → AuthService → JWT
3. Flutter: Store JWT in SharedPreferences → Navigate to AppShell

### 8.2 Match Data Flow
1. Flutter: MatchCenterBody loads → ApiService.getLiveMatch(), getUpcomingMatches(), getNextFavoriteMatch()
2. Backend: MatchesController routes to MatchesService
3. MatchesService: Calls api-sports.io with team filters
4. Backend: Returns formatted match data with abbreviations, scores, logos
5. Flutter: Renders cards (NEXT MATCH, LIVE, LAST MATCHES)

### 8.3 Video Analysis Flow
1. Flutter: User uploads video → ApiService.uploadVideo()
2. Backend: VideosController → VideosService → Save to DB + filesystem
3. Flutter: User taps Analyze → ApiService.analyzeVideo()
4. Backend: VideosService.triggerAnalysis() → POST to Python microservice
5. Python: Processes video (YOLOv8 tracking) → Returns job ID
6. Flutter: Polls ApiService.getAnalysisStatus() every 2s
7. Backend: VideosService.getAnalysisStatus() → Checks Python microservice
8. Python: Completes → Stores results in DB
9. Backend: Background watcher detects completion → Persists results
10. Flutter: Shows results (ball control, player stats, output video)

### 8.4 Favorites → Match Scoping
1. Flutter: User searches team → TeamSearchScreen → ApiService.searchTeams()
2. User taps favorite → ApiService.addFavorite()
3. Backend: FavoritesController → FavoritesService → DB
4. MatchCenterBody: Loads favorites via getLastFavoriteResults()
5. Backend: MatchesController → MatchesService → Filters by favorite team IDs
6. Flutter: Renders only matches involving favorited teams

### 8.5 Coaching Insights Flow
1. Flutter: CoachBody → ApiService.getCoachInsights()
2. Backend: CoachController → CoachService → Checks for analyzed videos
3. If analyzed video exists: Returns AI-generated insights (formation, style, ratings, drills)
4. If no video: Returns "no data" message
5. Flutter: Renders insights, tactics board, drill recommendations, training schedule

---

## 9. Authentication & Authorization

- Strategy: JWT (stateless)
- Guard: `JwtAuthGuard` protects routes requiring authentication
- Token storage: Flutter SharedPreferences
- Token format: `Authorization: Bearer <jwt>`
- JWT Secret: Set via `JWT_SECRET` env var (default: `supersecretkey123`)
- Protected routes: All `/users/*`, `/favorites/*`, `/matches/live`, `/matches/next-favorite`, `/matches/last-results`, `/stats/*`, `/coach/insights`, `/coach/training-schedule/*`, `/coach/tactics-board/*`, `/videos/*` (except stream/thumbnail)

---

## 10. Current Issues / Notes

1. **Football API rate limit**: Free tier exhausted. All fixture/live/match endpoints return empty data until limit resets or plan upgraded.
2. **Route collision fixed**: `MatchController` moved to `matches/detail` prefix to avoid collision with `MatchesController`.
3. **Abbreviation collision fixed**: `resolveTeamAbbreviations()` handles teams with identical first 3 letters.
4. **LIVE scoped to favorites**: Only shows matches for user's favorited teams.
5. **Hardcoded fallback removed**: `getFallbackUpcoming()` returns empty array instead of fake MCI/CHE data.
6. **Empty response guards**: Added to `getLiveMatch()` and `getNextFavoriteMatch()` in Flutter to handle empty/malformed JSON.

---

## 11. How to Run

### Backend
```bash
cd C:\Users\USER\AiCoach
docker-compose up -d
```
- Backend: http://localhost:3000
- Postgres: localhost:5432
- Analysis API: http://localhost:8000

### Flutter Web
```bash
cd C:\Users\USER\AiCoach\flutter_front
flutter build web --base-href /flutter_front/
# Serve build/web/ with any static file server, or use the backend's static serving
```

### Test Credentials
- Email: `aa@gmail.com`
- Password: `123456789`

### Test Scripts
- `test-e2e.ps1`: Full end-to-end test (register → login → upload → analyze → poll)
- `test-matches.ps1`: Match endpoint tests with login
- `test_backend.js`: Node.js backend endpoint tests

---

## 12. Technology Stack

| Component | Technology |
|-----------|-----------|
| Backend framework | NestJS (TypeScript) |
| Database | PostgreSQL (production) / SQLite (dev) via TypeORM |
| Auth | JWT + Passport (local + JWT strategies) |
| File upload | Multer (diskStorage) |
| Video streaming | HTTP Range requests |
| AI/ML | YOLOv8 (Python), Google Gemini API |
| Frontend | Flutter Web (Dart) |
| State management | setState (no external state management) |
| HTTP client | Dart `http` package |
| Local storage | SharedPreferences |
| Containerization | Docker + Docker Compose |
| External APIs | api-sports.io (football), rss2json.com (news), Gemini (AI) |
