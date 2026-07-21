# Use NVIDIA CUDA base image for GPU support
FROM nvidia/cuda:12.1.0-cudnn8-runtime-ubuntu22.04

# Prevent interactive prompts
ENV DEBIAN_FRONTEND=noninteractive

# Install Python and dependencies.
# NOTE: The nvidia/cuda base image registers the CUDA apt repo
# (developer.download.nvidia.com). That repo periodically returns a transient
# "Mirror sync in progress?" hash mismatch during `apt-get update` and is NOT
# needed here (torch bundles its own CUDA via the nvidia-* wheels). We make
# `apt-get update` tolerant so a flaky CUDA mirror can't fail the build.
RUN apt-get update -o Acquire::Retries=3 || true && apt-get install -y \
    python3.10 \
    python3-pip \
    python3-dev \
    libgl1 \
    libglib2.0-0 \
    libsm6 \
    libxext6 \
    libxrender1 \
    libgomp1 \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Set Python 3.10 as default
RUN update-alternatives --install /usr/bin/python python /usr/bin/python3.10 1
RUN update-alternatives --install /usr/bin/pip pip /usr/bin/pip3 1

# Set working directory
WORKDIR /app

# Copy requirements and the pre-downloaded CUDA wheels (offline install source)
COPY requirements.txt .
COPY nvidia_wheels/ ./nvidia_wheels/

# Install PyTorch + CUDA libraries FULLY OFFLINE from the LOCAL wheels.
# All of torch's dependencies are now staged in nvidia_wheels/ (the big CUDA libs
# were downloaded via browser, plus nvidia-curand-cu12 + triton fetched from PyPI,
# plus the small pure-Python deps filelock/typing-extensions/networkx/jinja2/
# fsspec/sympy). --no-index => pip touches NO network, so the build cannot stall
# on download.pytorch.org or PyPI inside the container. torch==2.5.1+cu121 and the
# pinned nvidia-*==12.1.x / triton==3.1.0 wheels are all present locally.
RUN PIP_TIMEOUT=600 PIP_RETRIES=10 pip install --no-cache-dir --no-index --find-links=./nvidia_wheels \
    torch==2.5.1+cu121 torchvision==0.20.1+cu121 torchaudio==2.5.1+cu121 \
    "nvidia-cublas-cu12==12.1.3.1" "nvidia-cudnn-cu12==9.1.0.70" \
    "nvidia-cufft-cu12==11.0.2.54" "nvidia-curand-cu12==10.3.2.106" \
    "nvidia-cusolver-cu12==11.4.5.107" "nvidia-cusparse-cu12==12.1.0.106" \
    "nvidia-nccl-cu12==2.21.5" "nvidia-cuda-cupti-cu12==12.1.105" \
    "nvidia-cuda-nvrtc-cu12==12.1.105" "nvidia-cuda-runtime-cu12==12.1.105" \
    "nvidia-nvjitlink-cu12==12.1.105" "nvidia-nvtx-cu12==12.1.105"

# Install the remaining Python deps (ultralytics etc.) from PyPI. torch/torchvision are
# already present (cu121, from local wheels) so they are NOT re-downloaded.
RUN PIP_TIMEOUT=600 PIP_RETRIES=10 pip install --no-cache-dir -r requirements.txt

# Copy application files
COPY . .

# Create necessary directories
RUN mkdir -p /app/uploads /app/output /app/models

# Expose port
EXPOSE 8000

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
    CMD curl -f http://localhost:8000/health || exit 1

# Run the application
CMD ["python", "analysis_api.py"]
