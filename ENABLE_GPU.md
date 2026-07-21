# Enable GPU Acceleration for Fast Analysis

## Your Hardware: NVIDIA RTX 4060 ⚡

With GPU enabled, your 15-minute video will process in **5-10 minutes** instead of 1-2 hours!

## Requirements

### 1. NVIDIA CUDA Toolkit
Download and install CUDA 11.8 or 12.x:
https://developer.nvidia.com/cuda-downloads

**Direct link for Windows:**
https://developer.nvidia.com/cuda-12-3-0-download-archive

Choose:
- Operating System: Windows
- Architecture: x86_64
- Version: 11
- Installer Type: exe (local)

**Size:** ~3GB download, ~6GB installed

### 2. cuDNN (CUDA Deep Neural Network library)
Download cuDNN 8.x for your CUDA version:
https://developer.nvidia.com/cudnn

**Steps:**
1. Create NVIDIA Developer account (free)
2. Download cuDNN for CUDA 11.x or 12.x
3. Extract ZIP to CUDA installation folder
   - Usually: `C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v12.3`

### 3. PyTorch with CUDA Support

**Current installation** (CPU only):
```powershell
pip list | findstr torch
```

**Replace with GPU version:**
```powershell
# Uninstall CPU version
pip uninstall torch torchvision torchaudio

# Install GPU version for CUDA 11.8
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu118

# OR for CUDA 12.1
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121
```

Choose based on your CUDA version.

## Quick Setup (Recommended Order)

### Step 1: Check Current GPU Status

```powershell
# Check if NVIDIA driver is installed
nvidia-smi
```

You should see your RTX 4060 listed. If not, install NVIDIA drivers first:
https://www.nvidia.com/Download/index.aspx

### Step 2: Install CUDA Toolkit

1. Download CUDA 12.3 (or latest stable)
2. Run installer (takes 10-15 minutes)
3. Restart computer
4. Verify installation:

```powershell
nvcc --version
```

Should output: `Cuda compilation tools, release 12.3`

### Step 3: Install cuDNN

1. Download cuDNN ZIP (requires NVIDIA account)
2. Extract to:
   ```
   C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v12.3\
   ```
3. Merge folders (bin, include, lib)

### Step 4: Install PyTorch with CUDA

```powershell
cd C:\Users\USER\AiCoach\football_analysis-main

# Uninstall CPU version
pip uninstall torch torchvision torchaudio -y

# Install GPU version (CUDA 12.1)
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121
```

**Size:** ~2.5GB download

### Step 5: Verify GPU is Available

```powershell
python -c "import torch; print('CUDA available:', torch.cuda.is_available()); print('GPU:', torch.cuda.get_device_name(0) if torch.cuda.is_available() else 'None')"
```

**Expected output:**
```
CUDA available: True
GPU: NVIDIA GeForce RTX 4060
```

### Step 6: Update Analysis API (Optional)

The YOLO model will automatically use GPU if available, but you can force it:

Edit `football_analysis-main/analysis_api.py`:

Find the line:
```python
model = YOLO('models/best.pt')
```

Add after it:
```python
model.to('cuda')  # Force GPU
print(f"Model loaded on: {'cuda' if next(model.parameters()).is_cuda else 'cpu'}")
```

### Step 7: Restart Python Service

```powershell
# In Python terminal, press Ctrl+C
# Then restart:
cd C:\Users\USER\AiCoach\football_analysis-main
python analysis_api.py
```

Look for:
```
Loaded YOLO model on GPU
Device: cuda:0 (NVIDIA GeForce RTX 4060)
```

## Verify GPU is Being Used

### During Analysis:

**Open another terminal:**
```powershell
# Watch GPU usage in real-time
nvidia-smi -l 1
```

You should see:
- **GPU Utilization:** 80-95%
- **Memory Used:** 3-6 GB
- **Process:** python.exe

### Performance Comparison:

| Task | CPU (your 15min video) | GPU (RTX 4060) |
|------|------------------------|----------------|
| YOLO Detection | 60-90 min | 3-5 min |
| Tracking | 10-15 min | 1-2 min |
| Analysis | 5-10 min | 30-60 sec |
| **Total** | **1.5-2 hours** | **5-10 min** |

## Troubleshooting

### Issue: CUDA not found

**Error:**
```
RuntimeError: CUDA not available
```

**Fix:**
1. Install CUDA Toolkit first
2. Restart computer
3. Reinstall PyTorch with CUDA:
   ```powershell
   pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121 --force-reinstall
   ```

### Issue: Out of memory

**Error:**
```
RuntimeError: CUDA out of memory
```

**Fix - Reduce batch size:**

Edit `football_analysis-main/analysis_api.py`, find:
```python
results = model.predict(frame, ...)
```

Change to:
```python
results = model.predict(frame, imgsz=640, ...)  # Smaller image size
```

Or reduce video resolution:
```powershell
ffmpeg -i input.mp4 -vf scale=1280:720 output_720p.mp4
```

### Issue: Wrong CUDA version

**Error:**
```
The detected CUDA version (12.3) mismatches the version that was used to compile PyTorch (11.8)
```

**Fix:**
```powershell
# Check your CUDA version
nvcc --version

# Install matching PyTorch:
# For CUDA 11.8:
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu118

# For CUDA 12.1:
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121
```

### Issue: GPU not detected by nvidia-smi

**Fix:**
1. Update NVIDIA drivers:
   https://www.nvidia.com/Download/index.aspx
2. Restart computer
3. Try again

## Alternative: Quick Test Without Full Setup

If you don't want to install CUDA now, you can:

### Option 1: Process Every Nth Frame

Edit `analysis_api.py` to skip frames:
```python
# Process every 2nd frame (2x faster)
if frame_count % 2 != 0:
    continue
```

**Result:** 15min video → ~45-60min processing

### Option 2: Lower Resolution

```powershell
ffmpeg -i input.mp4 -vf scale=960:540 smaller.mp4
```

**Result:** 15min video → ~30-45min processing

### Option 3: Extract Key Moments

```powershell
# Extract first 2 minutes (testing)
extract-clips.bat yourvideo.mp4 120

# Extract interesting moments manually:
ffmpeg -i input.mp4 -ss 00:05:00 -t 00:01:00 -c copy minute5.mp4
ffmpeg -i input.mp4 -ss 00:10:00 -t 00:01:00 -c copy minute10.mp4
```

## Recommended Setup for Production

For best performance with your RTX 4060:

1. ✅ Install CUDA 12.3
2. ✅ Install cuDNN 8.9
3. ✅ Install PyTorch with CUDA support
4. ✅ Use 1080p video (no need to downscale)
5. ✅ Enable GPU monitoring (`nvidia-smi -l 1`)

**Expected speeds with GPU:**
- 5-second clip: 5-10 seconds
- 30-second clip: 30-60 seconds
- 1-minute clip: 1-2 minutes
- 15-minute clip: **5-10 minutes** ⚡

## Download Links Summary

1. **NVIDIA Driver:** https://www.nvidia.com/Download/index.aspx
2. **CUDA Toolkit:** https://developer.nvidia.com/cuda-downloads
3. **cuDNN:** https://developer.nvidia.com/cudnn (requires account)
4. **PyTorch CUDA:** 
   ```powershell
   pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121
   ```

## Installation Time

- NVIDIA Driver: ~5 minutes
- CUDA Toolkit: ~15 minutes
- cuDNN: ~5 minutes (manual copy)
- PyTorch CUDA: ~10 minutes (download + install)
- **Total: ~40-60 minutes**

## Worth It?

**CPU:** 15min video = 1.5-2 hours processing
**GPU:** 15min video = 5-10 minutes processing

**ROI:** If you'll analyze more than 2-3 videos, GPU setup is worth it!

## Quick Commands Reference

```powershell
# Check GPU
nvidia-smi

# Check CUDA
nvcc --version

# Check PyTorch CUDA
python -c "import torch; print(torch.cuda.is_available())"

# Monitor GPU during analysis
nvidia-smi -l 1

# Install PyTorch CUDA 12.1
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121

# Extract test clip
extract-clips.bat yourvideo.mp4 30
```

## Next Steps

1. **Quick test now:** Extract 30-second clip and test analysis
2. **Setup GPU later:** Install CUDA while you sleep, test tomorrow
3. **Or both:** Test with clip now, then setup GPU for full video

Let me know which option you prefer!
