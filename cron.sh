#!/bin/bash

if [ -f "/.dockerenv" ]; then
    PROJECT_DIR="/app"
    PYTHON_BIN="python3"
else
    PROJECT_DIR="/home/kktf/dev/investing/market-data-etl"
    PYTHON_BIN="$PROJECT_DIR/venv/bin/python3"
    export PATH=/usr/bin:/bin:$PATH
fi

LOG_DIR="$PROJECT_DIR/cron_logs"
export PYTHONPATH="$PROJECT_DIR"

mkdir -p "$LOG_DIR"
cd "$PROJECT_DIR" || exit 1

CURRENT_LOG="$LOG_DIR/cron_$(date +%Y-%m-%d_%H-%M-%S).log"

{
    echo "========================================"
    echo "Start automatycznej aktualizacji: $(date)"
    echo "Plik logu: $CURRENT_LOG"
    echo "========================================"

    # 1 i 2. Pobieranie nowych cen
    if [ "$(date +%d)" = "01" ]; then
        echo "-> KROK 1: Pierwszy dzień miesiąca. Aktualizacja słownika Tiingo..."
        "$PYTHON_BIN" data_collection/insertPricesHybrid/updateTiingoDictionary.py 2>&1
        echo "-> KROK 2: Pierwszy dzień miesiąca. Rebuild bazy cen tickerow..."
        "$PYTHON_BIN" data_collection/insertPricesHybrid/engine.py 2 2>&1
    else
        echo "-> KROK 1: Pomijam aktualizację słownika (to nie jest pierwszy dzień miesiąca)."
        echo "-> KROK 2: Aktualizacja cen (System Hybrydowy)..."
        "$PYTHON_BIN" data_collection/insertPricesHybrid/engine.py 1 2>&1
    fi

    # 3. Przeliczanie strategii GEM
    echo "-> KROK 3: Przeliczanie GEM..."
    "$PYTHON_BIN" strategies/GEM/createTableGem.py 2>&1

    # 4. Wysyłka podsumowania e-mail z przekazaniem ścieżki do bieżącego logu
    echo "-> KROK 4: Wysyłka maila podsumowującego..."
    "$PYTHON_BIN" system_and_notification/mails/send_summary_email.py "$CURRENT_LOG" 2>&1

    echo "Koniec aktualizacji: $(date)"
    echo "========================================"
} >> "$CURRENT_LOG" 2>&1

# Retencja: zostaw 30 najnowszych plików, resztę usuń
ls -1t "$LOG_DIR"/cron_*.log 2>/dev/null | tail -n +31 | xargs -r rm -f