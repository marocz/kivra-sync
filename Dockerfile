FROM python:3.13-slim

WORKDIR /app

# Install dependencies
# homelab: apt-get upgrade pulls Debian security fixes on every rebuild
# (CI rebuilds weekly and fails on fixable HIGH/CRITICAL findings).
RUN apt-get update && \
  apt-get upgrade -y && \
  # homelab: only the native libraries WeasyPrint needs, not Debian's
  # weasyprint package (it drags in old, unused Python packages).
  apt-get install -y --no-install-recommends ca-certificates \
    libpango-1.0-0 libpangoft2-1.0-0 libharfbuzz-subset0 fonts-dejavu-core && \
  apt-get clean && rm -rf /var/lib/apt/lists/*

COPY requirements.txt /app/
RUN pip install --no-cache-dir -r requirements.txt

# Copy the necessary files
COPY kivra_sync.py /app/
COPY __version__.py /app/
COPY VERSION /app/
COPY kivra/ /app/kivra/
COPY storage/ /app/storage/
COPY utils/ /app/utils/
COPY interaction/ /app/interaction/

# Make scripts executable
RUN chmod +x /app/kivra_sync.py

# Create directories. homelab: run as an unprivileged user; weasyprint
# logs to ./weasyprint.log, so that file must be writable too.
RUN useradd --uid 1000 --no-create-home --shell /usr/sbin/nologin kivra && \
  mkdir -p /app/temp /data && touch /app/weasyprint.log && \
  chown kivra:kivra /app/temp /data /app/weasyprint.log
USER kivra

ENV PYTHONUNBUFFERED=1

# Set entrypoint
ENTRYPOINT ["python", "kivra_sync.py"]

# Default command (can be overridden)
CMD ["--help"]
