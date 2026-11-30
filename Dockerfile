FROM moex-docker-static-hosted-nexus-dev.tech.moex.com/python:3.12.9-bullseye-certs@sha256:dfef2226c245d9a8afbe155b40a36b2e54ac261e55289a9fe0e70c99ea99adbf AS build

ARG QUARANTINE_PYPI_REGISTRY=https://quarantine-dev.tech.moex.com/repository/vibe-pypi-private-group/simple
ARG DEV_PYPI_REGISTRY=https://nexus-dev.tech.moex.com/repository/moex-pypi-static-group/simple
ARG QUARANTINE_USER=
ARG QUARANTINE_PASS=

WORKDIR /build
COPY requirements.txt .
RUN python -m venv /opt/venv \
    && /opt/venv/bin/python -c 'import os, subprocess; from urllib.parse import quote, urlsplit, urlunsplit; index = urlsplit(os.environ["QUARANTINE_PYPI_REGISTRY"]); username = os.environ.get("QUARANTINE_USER", ""); password = os.environ.get("QUARANTINE_PASS", ""); auth = quote(username, safe="") + ":" + quote(password, safe="") + "@" if username and password else ""; environment = dict(os.environ, PIP_CONFIG_FILE="/dev/null", PIP_INDEX_URL=urlunsplit((index.scheme, auth + index.netloc, index.path, index.query, index.fragment)), PIP_EXTRA_INDEX_URL=os.environ["DEV_PYPI_REGISTRY"]); subprocess.run(["/opt/venv/bin/python", "-m", "pip", "install", "--no-input", "--no-cache-dir", "-r", "requirements.txt"], env=environment, check=True)'

FROM moex-docker-static-hosted-nexus-dev.tech.moex.com/python:3.12.9-bullseye-certs@sha256:dfef2226c245d9a8afbe155b40a36b2e54ac261e55289a9fe0e70c99ea99adbf

ENV PATH="/opt/venv/bin:${PATH}" \
    PORT=8000 \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1

WORKDIR /app
COPY --from=build /opt/venv /opt/venv
COPY src/ ./src/

USER 10001:10001
EXPOSE 8000
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s \
    CMD ["python", "-c", "import os, urllib.request; urllib.request.urlopen('http://127.0.0.1:' + os.environ.get('PORT', '8000') + '/health', timeout=3)"]
ENTRYPOINT []
CMD ["sh", "-c", "exec python -m uvicorn src.main:app --host 0.0.0.0 --port \"${PORT:-8000}\""]
