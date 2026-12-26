FROM python:3.13-slim

ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1 \
    DATA_DIR=/app/instance MALLOC_ARENA_MAX=2 TRUST_PROXY=true SESSION_COOKIE_SECURE=true

RUN useradd --create-home --uid 1000 appuser
WORKDIR /app
COPY requirements.txt .
RUN pip install -r requirements.txt
COPY --chown=appuser:appuser . .
RUN mkdir -p instance && chown appuser:appuser instance
# Fails the build early if a model is missing or corrupt.
RUN python scripts/download_models.py
USER appuser
EXPOSE 7860
CMD ["gunicorn", "app:app"]
