# GPU Quick Start for RTX 4060

## TL;DR - What You Need

Your RTX 4060 can make analysis **10-20x faster**!

**Current:** 15min video = 1.5-2 hours ⏰
**With GPU:** 15min video = 5-10 minutes ⚡

## Check Current Status

```powershell
.\check-gpu.bat
```

This will tell you what's missing.

## What to Install (in order)

### 1. NVIDIA Driver ✅ (You probably have this)
**Check:** Run `nvidia-smi`

If it works, you're good. If not:
- Download: https://www.nvidia.com/Download/index.aspx
- Select: RTX 4060
- Install & restart

### 2. CUDA Toolkit (Required for GPU)
**Size:** 3GB download, 6GB installed
**Time:** 15 minutes

**Download:** https://developer.nvidia.com/cuda-downloads

Choose:
- Windows → x86_64 → 11 → exe (local)
- Click through installer (default options)
- Restart computer

**Verify:**
```powershell
nvcc --version
```

### 3. PyTorch with CUDA (Required for YOLO)
**Size:** 2.5GB
**Time:** 10 minutes

```powershell
cd C:\Users\USER\AiCoach\football_analysis-main

# Remove CPU version
pip uninstall torch torchvision torchaudio -y

# Install GPU version
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121
```

**Verify:**
```powershell
python -c "import torch; print(torch.cuda.is_available())"
```

Should print: `True`

## After Installation

### Restart Python Service
```powershell
# Kill Python (Ctrl+C in terminal)
cd C:\Users\USER\AiCoach\football_analysis-main
python analysis_api.py
```

Look for:
```
Loaded YOLO model on GPU
Device: cuda:0
```

### Monitor GPU During Analysis
```powershell
# In another terminal:
nvidia-smi -l 1
```

You'll see GPU usage at 80-95% during analysis.

## Quick Test

### Before GPU Setup:
```powershell
# Extract 30-second clip
extract-clips.bat yourvideo.mp4 30
```

Upload and analyze this clip first (will take 3-5 minutes on CPU)

### After GPU Setup:
Same 30-second clip will take 30-60 seconds!

## Installation Steps (Detailed)

### Step 1: Check GPU
```powershell
nvidia-smi
```

Should show: `NVIDIA GeForce RTX 4060`

### Step 2: Install CUDA
1. Download from: https://developer.nvidia.com/cuda-downloads
2. Run installer
3. Restart computer
4. Test: `nvcc --version`

### Step 3: Install PyTorch CUDA
```powershell
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121
```

### Step 4: Verify
```powershell
python -c "import torch; print('CUDA:', torch.cuda.is_available()); print('GPU:', torch.cuda.get_device_name(0) if torch.cuda.is_available() else 'None')"
```

Expected:
```
CUDA: True
GPU: NVIDIA GeForce RTX 4060
```

### Step 5: Restart Services
```powershell
.\restart-backend.bat
```

Then restart Python service.

## Speed Comparison

| Video Length | CPU Time | GPU Time (RTX 4060) | Speedup |
|--------------|----------|---------------------|---------|
| 30 seconds   | 3-5 min  | 30-60 sec          | 5x      |
| 1 minute     | 10-15 min| 1-2 min            | 8x      |
| 5 minutes    | 30-45 min| 3-5 min            | 10x     |
| 15 minutes   | 1.5-2 hr | 5-10 min           | 12-15x  |

## Don't Want to Install Now?

### Alternative 1: Extract Clips
```powershell
# Get interesting moments only
extract-clips.bat yourvideo.mp4 120
```

Analyze 2-minute clips instead of full 15 minutes.

### Alternative 2: Lower Resolution
```powershell
ffmpeg -i input.mp4 -vf scale=1280:720 output_720p.mp4
```

Makes CPU processing 2-3x faster.

### Alternative 3: Process Every 2nd Frame
The analysis will automatically skip frames on slow CPU (edit analysis_api.py)

## Recommended Approach

1. **Right now:** Test with 30-second clip
   ```powershell
   extract-clips.bat yourvideo.mp4 30
   ```

2. **Tonight:** Install CUDA + PyTorch while you sleep
   - CUDA: 15 min
   - PyTorch: 10 min
   - Total: ~30 min hands-on time

3. **Tomorrow:** Analyze full 15-minute video in 5-10 minutes!

## Downloads

**Required:**
1. CUDA 12.3: https://developer.nvidia.com/cuda-downloads (~3GB)
2. PyTorch CUDA: 
   ```powershell
   pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121
   ```
   (~2.5GB)

**Optional (but helpful):**
3. cuDNN: https://developer.nvidia.com/cudnn (requires free account)

## Troubleshooting

### "CUDA not available"
- Install CUDA Toolkit
- Restart computer
- Reinstall PyTorch with `--index-url https://download.pytorch.org/whl/cu121`

### "CUDA out of memory"
- Lower video resolution: `ffmpeg -i input.mp4 -vf scale=1280:720 output.mp4`
- Or close other GPU applications

### "nvidia-smi not found"
- Install NVIDIA drivers first
- Restart computer

## Questions?

- Read: `ENABLE_GPU.md` (detailed guide)
- Run: `.\check-gpu.bat` (diagnostic)
- Test: `extract-clips.bat yourvideo.mp4 30` (quick test)

## Summary

**What you have:** RTX 4060 (excellent for AI!)
**What you need:** CUDA Toolkit + PyTorch CUDA
**Time to setup:** ~30 minutes hands-on
**Result:** 15-minute video analyzed in 5-10 minutes instead of 2 hours

**Worth it?** Absolutely! You'll save hours on every video.

## Quick Commands

```powershell
# Check current status
.\check-gpu.bat

# Install PyTorch CUDA
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121

# Extract test clip
extract-clips.bat yourvideo.mp4 30

# Monitor GPU
nvidia-smi -l 1

# Verify CUDA
python -c "import torch; print(torch.cuda.is_available())"
```

Start with `.\check-gpu.bat` to see what you need!
