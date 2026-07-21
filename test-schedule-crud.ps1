# Training Schedule CRUD Test Script
# Tests the new full-control endpoints for gg@gmail.com

$BaseUrl = "http://localhost:3000"
$Token = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJlbWFpbCI6ImdnQGdtYWlsLmNvbSIsInN1YiI6ImI5ZWU3Y2MxLWZiMTUtNGZlZC1iYzRhLTY3NTkyMTQxNjgyYSIsImlhdCI6MTc4NDQ0MjE4NywiZXhwIjoxNzg1MDQ2OTg3fQ.MT2htY6-caW6To4KMtp-qy1TFhw4Vwkve2TeVzxd4DM"
$Headers = @{ Authorization = "Bearer $Token" }

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  Training Schedule CRUD Test" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# Helper function
function Test-Step($name, $script) {
    Write-Host "[TEST] $name" -ForegroundColor Yellow
    try {
        $result = & $script
        Write-Host "  PASS" -ForegroundColor Green
        return $result
    } catch {
        Write-Host "  FAIL: $_" -ForegroundColor Red
        return $null
    }
}

# 1. Get current schedule (should be empty or have existing data)
Write-Host "[1/7] GET current schedule" -ForegroundColor Yellow
$schedule = Invoke-RestMethod -Uri "$BaseUrl/coach/training-schedule" -Method Get -Headers $Headers
Write-Host "  Current schedule items: $($schedule.Count)" -ForegroundColor Gray
$schedule | ConvertTo-Json -Depth 5 | Write-Host

# 2. Add a new slot (POST /coach/training-schedule/slot)
Write-Host ""
Write-Host "[2/7] POST add new slot" -ForegroundColor Yellow
$addBody = @{
    day = "Monday"
    session = "Passing Drills"
    time = "09:00 AM"
} | ConvertTo-Json

$newSlot = Invoke-RestMethod -Uri "$BaseUrl/coach/training-schedule/slot" -Method Post -Headers $Headers -ContentType "application/json" -Body $addBody
Write-Host "  Added slot:" -ForegroundColor Gray
$newSlot | ConvertTo-Json -Depth 5 | Write-Host
$slotId = $newSlot.id
Write-Host "  Slot ID: $slotId" -ForegroundColor Green

# 3. Add another slot
Write-Host ""
Write-Host "[3/7] POST add second slot" -ForegroundColor Yellow
$addBody2 = @{
    day = "Wednesday"
    session = "Fitness Training"
    time = "10:00 AM"
} | ConvertTo-Json

$newSlot2 = Invoke-RestMethod -Uri "$BaseUrl/coach/training-schedule/slot" -Method Post -Headers $Headers -ContentType "application/json" -Body $addBody2
Write-Host "  Added slot:" -ForegroundColor Gray
$newSlot2 | ConvertTo-Json -Depth 5 | Write-Host
$slotId2 = $newSlot2.id
Write-Host "  Slot ID: $slotId2" -ForegroundColor Green

# 4. Update the first slot (PUT /coach/training-schedule/:id)
Write-Host ""
Write-Host "[4/7] PUT update slot $slotId" -ForegroundColor Yellow
$updateBody = @{
    session = "Advanced Passing Drills"
    time = "10:00 AM"
} | ConvertTo-Json

$updatedSlot = Invoke-RestMethod -Uri "$BaseUrl/coach/training-schedule/$slotId" -Method Put -Headers $Headers -ContentType "application/json" -Body $updateBody
Write-Host "  Updated slot:" -ForegroundColor Gray
$updatedSlot | ConvertTo-Json -Depth 5 | Write-Host

if ($updatedSlot.session -eq "Advanced Passing Drills") {
    Write-Host "  PASS: Session updated correctly" -ForegroundColor Green
} else {
    Write-Host "  FAIL: Session not updated (got: $($updatedSlot.session))" -ForegroundColor Red
}

# 5. Get all slots to verify
Write-Host ""
Write-Host "[5/7] GET all slots (verify count)" -ForegroundColor Yellow
$allSlots = Invoke-RestMethod -Uri "$BaseUrl/coach/training-schedule" -Method Get -Headers $Headers
Write-Host "  Total slots: $($allSlots.Count)" -ForegroundColor Gray
$allSlots | ConvertTo-Json -Depth 5 | Write-Host

if ($allSlots.Count -ge 2) {
    Write-Host "  PASS: Slots persisted correctly" -ForegroundColor Green
} else {
    Write-Host "  FAIL: Expected at least 2 slots" -ForegroundColor Red
}

# 6. Delete one slot (DELETE /coach/training-schedule/:id)
Write-Host ""
Write-Host "[6/7] DELETE slot $slotId2" -ForegroundColor Yellow
$deleteResult = Invoke-RestMethod -Uri "$BaseUrl/coach/training-schedule/$slotId2" -Method Delete -Headers $Headers
Write-Host "  Delete result:" -ForegroundColor Gray
$deleteResult | ConvertTo-Json | Write-Host

# Verify deletion
$finalSchedule = Invoke-RestMethod -Uri "$BaseUrl/coach/training-schedule" -Method Get -Headers $Headers
Write-Host "  Slots after deletion: $($finalSchedule.Count)" -ForegroundColor Gray

$slotStillExists = $false
foreach ($slot in $finalSchedule) {
    if ($slot.id -eq $slotId2) {
        $slotStillExists = $true
        break
    }
}

if (-not $slotStillExists) {
    Write-Host "  PASS: Slot deleted successfully" -ForegroundColor Green
} else {
    Write-Host "  FAIL: Slot still exists after deletion" -ForegroundColor Red
}

# 7. Delete all remaining slots (DELETE /coach/training-schedule)
Write-Host ""
Write-Host "[7/7] DELETE all remaining slots" -ForegroundColor Yellow
$deleteAllResult = Invoke-RestMethod -Uri "$BaseUrl/coach/training-schedule" -Method Delete -Headers $Headers
Write-Host "  Delete all result:" -ForegroundColor Gray
$deleteAllResult | ConvertTo-Json | Write-Host

$emptySchedule = Invoke-RestMethod -Uri "$BaseUrl/coach/training-schedule" -Method Get -Headers $Headers
Write-Host "  Slots after delete all: $($emptySchedule.Count)" -ForegroundColor Gray

if ($emptySchedule.Count -eq 0) {
    Write-Host "  PASS: All slots deleted" -ForegroundColor Green
} else {
    Write-Host "  FAIL: Slots still exist" -ForegroundColor Red
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  Test Complete!" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
