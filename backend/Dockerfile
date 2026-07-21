FROM node:20-alpine

# Install curl for healthcheck, python3 for bcrypt, and ffmpeg for thumbnail generation
RUN apk add --no-cache curl python3 make g++ ffmpeg

WORKDIR /app

# Copy package files
COPY backend/package*.json ./
COPY backend/tsconfig.json ./

# Install ALL dependencies (need devDependencies for build)
RUN npm ci

# Copy source code
COPY backend/src ./src

# Build the application
RUN npm run build

# Remove dev dependencies after build
RUN npm prune --production

# Create uploads directory
RUN mkdir -p /app/uploads/videos /app/uploads/analyzed

# Expose port
EXPOSE 3000

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
    CMD curl -f http://localhost:3000/health || exit 1

# Start the app
CMD ["npm", "run", "start:prod"]