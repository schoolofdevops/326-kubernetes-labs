# The web front end. Two stages: the first installs the Python packages,
# the second holds only what the running application needs.
FROM python:3.13-slim AS builder
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir --user -r requirements.txt

FROM python:3.13-slim
# APP_VERSION is shown on the page. FAIL_READY=true builds an image whose
# readiness endpoint always answers 503 (the "v-bad" image of the rollout labs).
ARG APP_VERSION=v1
ARG FAIL_READY=false
ENV APP_VERSION=${APP_VERSION} \
    FAIL_READY=${FAIL_READY} \
    PORT=8080 \
    PATH=/home/appuser/.local/bin:$PATH
RUN useradd -m -u 1000 appuser
WORKDIR /app
COPY --from=builder /root/.local /home/appuser/.local
COPY --chown=appuser:appuser app.py .
COPY --chown=appuser:appuser templates/ templates/
USER appuser
EXPOSE 8080
CMD ["gunicorn", "--bind", "0.0.0.0:8080", "--workers", "2", "--timeout", "60", "app:app"]
