# Pitch Sense Backend API

NestJS backend with JWT authentication for the Pitch Sense football performance tracking app.

## Features

- ✅ User authentication (Register/Login) with JWT
- ✅ Player profile management
- ✅ Performance stats tracking
- ✅ Live match data
- ✅ News feed
- ✅ SQLite database (easy to switch to PostgreSQL)

## Installation

```bash
npm install
```

## Running the app

```bash
# Development mode with hot reload
npm run start:dev

# Production mode
npm run start:prod
```

The API will run on **http://localhost:3000**

## API Endpoints

### Authentication
- `POST /auth/register` - Register new user
- `POST /auth/login` - Login user

### User Profile (Protected)
- `GET /users/profile` - Get current user profile
- `PUT /users/profile` - Update user profile

### Stats (Protected)
- `GET /stats/latest` - Get latest stats
- `GET /stats/all` - Get all stats history
- `POST /stats` - Create new stat entry

### Public Endpoints
- `GET /matches/live` - Get live match data
- `GET /matches/upcoming` - Get upcoming matches
- `GET /news?category=tactical` - Get news (optional category filter)

## Environment Variables

See `.env` file for configuration:
- `PORT` - API port (default: 3000)
- `JWT_SECRET` - Secret key for JWT tokens
- `JWT_EXPIRATION` - Token expiration time

## Database

Using SQLite for development. Database file: `pitch_sense.db`

To switch to PostgreSQL:
1. Install `pg` package
2. Update `app.module.ts` TypeORM config
3. Set connection details in `.env`
