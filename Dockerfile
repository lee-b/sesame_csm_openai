# Now for the main application stage
FROM nvidia/cuda:12.4.0-devel-ubuntu22.04 AS build_and_runtime

COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /bin/

ENV UV_LINK_MODE=copy
ENV UV_PYTHON_CACHE_DIR=/root/.cache/uv/python
ENV UV_COMPILE_BYTECODE=1

# Set environment variables
ENV PYTHONFAULTHANDLER=1 \
    PYTHONUNBUFFERED=1 \
    PYTHONHASHSEED=random \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_DEFAULT_TIMEOUT=100 \
    NVIDIA_VISIBLE_DEVICES=all \
    NVIDIA_DRIVER_CAPABILITIES=compute,utility \
    TORCH_CUDA_ARCH_LIST="7.0;7.5;8.0;8.6" \
    TORCH_NVCC_FLAGS="-Xfatbin -compress-all"

# Install system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 \
    python3-pip \
    python3-dev \
    ffmpeg \
    git \
    build-essential \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /app

# Create and set up persistent directories with proper permissions
RUN mkdir -p \
    /app/static \
    /app/models \
    /app/models/csm-1b \
    /app/voice_memories \
    /app/voice_references \
    /app/voice_profiles \
    /app/cloned_voices \
    /app/audio_cache \
    /app/tokenizers \
    /app/logs && \
    chmod -R 777 \
    /app/voice_references \
    /app/voice_profiles \
    /app/voice_memories \
    /app/cloned_voices \
    /app/audio_cache \
    /app/static \
    /app/logs \
    /app/tokenizers \
    /app/models

# Copy static files
COPY ./static /app/static

COPY src README.md pyproject.toml uv.lock .
RUN --mount=type=cache,target=/root/.cache/uv uv build --no-build-isolation-package=flash-attn

RUN --mount=type=cache,target=/root/.cache/uv uv tool install dist/*.whl

# Expose port
EXPOSE 8000

# Command to run the application
CMD ["uv", "tool", "run", "sesame-csm-openai"]
