@echo off
docker exec -i aicoach-postgres psql -U postgres -d pitch_sense -c "UPDATE videos SET analysisStatus = 'completed' WHERE id = 5;"
