@echo off
echo.
echo ========================================
echo   GPU ACCELERATION CHECK
echo ========================================
echo.

echo 1. Checking NVIDIA GPU...
nvidia-smi >nul 2>&1
if %ERRORLEVEL% EQU 0 (
    echo    [OK] NVIDIA GPU detected
    nvidia-smi --query-gpu=name,driver_version,memory.total --format=csv,noheader
) else (
    echo    [ERROR] nvidia-smi not found
    echo    Install NVIDIA drivers from: https://www.nvidia.com/Download/index.aspx
    goto :end
)

echo.
echo 2. Checking CUDA Toolkit...
nvcc --version >nul 2>&1
if %ERRORLEVEL% EQU 0 (
    echo    [OK] CUDA Toolkit installed
    nvcc --version | findstr "release"
) else (
    echo    [MISSING] CUDA Toolkit not found
    echo    Install from: https://developer.nvidia.com/cuda-downloads
)

echo.
echo 3. Checking Python PyTorch CUDA support...
python -c "import torch; print('   [OK] PyTorch CUDA available:', torch.cuda.is_available()); print('   GPU:', torch.cuda.get_device_name(0) if torch.cuda.is_available() else 'None')" 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo    [ERROR] PyTorch not installed or no CUDA support
    echo.
    echo    Install PyTorch with CUDA:
    echo    pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121
)

echo.
echo ========================================
echo   PERFORMANCE ESTIMATE
echo ========================================
echo.
echo Your 15-minute video will take approximately:
echo.

python -c "import torch; print('   CPU only: 1.5-2 hours') if not torch.cuda.is_available() else print('   GPU (RTX 4060): 5-10 minutes ⚡')" 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo    CPU only: 1.5-2 hours
)

echo.
:end
pause
