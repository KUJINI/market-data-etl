FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

# Zależności systemowe (libpq dla PostgreSQL, curl do healthchecka)
RUN apt-get update && apt-get install -y --no-install-recommends \
    libpq5 \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Utworzenie użytkownika bez uprawnień roota
RUN useradd --create-home --shell /bin/bash appuser

WORKDIR /app

# Najpierw same zależności (wykorzystanie cache warstw Dockera)
COPY requirements.txt .
RUN pip install --upgrade pip && pip install -r requirements.txt

# Kopiowanie reszty kodu projektu
COPY --chown=appuser:appuser . .

USER appuser

EXPOSE 8501

# Domyślne polecenie uruchamia Streamlit (nadpisywane dla kontenera crona)
CMD ["streamlit", "run", "streamlit_web.py", "--server.port=8501", "--server.address=0.0.0.0", "--server.headless=true"]
