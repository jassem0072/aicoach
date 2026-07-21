# Docker Setup Guide

## Prerequisites

1. **Docker Desktop** - Install from [https://www.docker.com/products/docker-desktop](https://www.docker.com/products/docker-desktop)
2. **Flutter SDK** (for local development) - Install from [https://flutter.dev/docs/get-started/install](https://flutter.dev/docs/get-started/install)

## Quick Start with Docker

### Option 1: Using Docker Compose (Recommended)

```bash
# Build and start the application
docker-compose up --build

# Or use the provided batch script on Windows
docker-build.bat
```

The application will be available at: **http://localhost:8080**

### Option 2: Manual Docker Build

```bash
# Build the Docker image
docker build -t pitch_sense .

# Run the container
docker run -d -p 8080:80 --name pitch_sense_app pitch_sense
```

## Docker Commands

### View logs
```bash
docker-compose logs -f
```

### Stop the application
```bash
docker-compose down
```

### Restart the application
```bash
docker-compose restart
```

### Rebuild after changes
```bash
docker-compose up --build
```

### Remove all containers and images
```bash
docker-compose down --rmi all
```

## Local Development (Without Docker)

### Prerequisites
- Flutter SDK installed and configured
- Chrome browser (for web development)

### Run locally
```bash
# Install dependencies
flutter pub get

# Run in Chrome
flutter run -d chrome

# Or run the build script
build.bat
```

## Architecture

The Docker setup uses a multi-stage build:

1. **Stage 1 (Build)**: Uses official Flutter Docker image to build the web app
2. **Stage 2 (Serve)**: Uses Nginx Alpine to serve the built static files

### File Structure
```
flutter_front/
├── Dockerfile              # Multi-stage Docker build
├── docker-compose.yml      # Docker Compose configuration
├── nginx.conf             # Nginx server configuration
├── .dockerignore          # Files to exclude from Docker build
├── docker-build.bat       # Windows build script
└── build.bat              # Local build script
```

## Configuration

### Port Configuration
Default port is **8080**. To change it, edit `docker-compose.yml`:

```yaml
services:
  flutter_web:
    ports:
      - "YOUR_PORT:80"
```

### Nginx Configuration
Edit `nginx.conf` to customize:
- Cache settings
- Compression
- Security headers

## Production Deployment

### Build for production
```bash
flutter build web --release --web-renderer html
```

### Deploy to cloud platforms

#### Docker Hub
```bash
docker tag pitch_sense your-username/pitch_sense:latest
docker push your-username/pitch_sense:latest
```

#### AWS ECS/Fargate
- Push image to AWS ECR
- Create ECS task definition
- Deploy to Fargate

#### Google Cloud Run
```bash
gcloud run deploy pitch-sense \
  --image gcr.io/your-project/pitch_sense \
  --platform managed \
  --port 80
```

## Troubleshooting

### Issue: Container won't start
```bash
# Check logs
docker-compose logs

# Check if port is already in use
netstat -ano | findstr :8080
```

### Issue: Changes not reflected
```bash
# Rebuild without cache
docker-compose build --no-cache
docker-compose up
```

### Issue: Permission errors (Linux/Mac)
```bash
# Fix permissions
sudo chown -R $USER:$USER .
```

## Performance Optimization

- Enable gzip compression (already configured in nginx.conf)
- Use CDN for static assets
- Implement caching strategies
- Consider using CanvasKit renderer for better performance

## Security

- The app runs on HTTP by default
- For production, use HTTPS with SSL certificates
- Configure CORS in nginx.conf if needed
- Implement rate limiting for API calls

## Monitoring

### View container stats
```bash
docker stats pitch_sense_app
```

### Health check
```bash
curl http://localhost:8080
```

## Support

For issues or questions:
1. Check Flutter documentation: https://flutter.dev/docs
2. Check Docker documentation: https://docs.docker.com
3. Review application logs: `docker-compose logs -f`
