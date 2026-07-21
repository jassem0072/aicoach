#!/usr/bin/env pwsh

Write-Host "================================" -ForegroundColor Cyan
Write-Host "Docker Build Progress Checker" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan
Write-Host ""

# Check if Docker is running
try {
    docker info | Out-Null
    Write-Host "✅ Docker is running" -ForegroundColor Green
} catch {
    Write-Host "❌ Docker is not running!" -ForegroundColor Red
    Write-Host "   Please start Docker Desktop first." -ForegroundColor Yellow
    exit 1
}

Write-Host ""
Write-Host "Current Docker Images:" -ForegroundColor Yellow
docker images | Select-String -Pattern "(REPOSITORY|aicoach|flutter_front|backend|football_analysis)"

Write-Host ""
Write-Host "Current Containers:" -ForegroundColor Yellow
docker ps -a --filter "name=aicoach" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

Write-Host ""
Write-Host "Build Caches:" -ForegroundColor Yellow
docker builder ls

Write-Host ""
Write-Host "Disk Usage:" -ForegroundColor Yellow
docker system df

Write-Host ""
Write-Host "================================" -ForegroundColor Cyan
Write-Host "Live Monitoring Commands:" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan
Write-Host "Watch logs:       docker compose -f docker-compose.cpu.yml logs -f" -ForegroundColor White
Write-Host "Build with logs:  docker compose -f docker-compose.cpu.yml build --progress=plain" -ForegroundColor White
Write-Host "System resources: docker stats" -ForegroundColor White
Write-Host ""
