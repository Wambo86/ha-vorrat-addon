#!/bin/bash

# TEST-STAND: eigener Datenordner – die echte App unter /share/vorratsverwaltung bleibt unberührt.
export DB_PATH="/share/vorratsverwaltung-test/vorrat.db"
export VORRAT_KEINE_SENSOREN=1   # sensor.vorrat_* gehören der echten App
mkdir -p /share/vorratsverwaltung-test

# Beim allerersten Start einmal die echten Daten kopieren (konsistente SQLite-Kopie, auch wenn die
# echte App gerade läuft) – danach wird nie wieder kopiert.
if [ ! -f "$DB_PATH" ] && [ -f /share/vorratsverwaltung/vorrat.db ]; then
    echo "Test-Stand: kopiere einmalig die Daten der echten App ..."
    python3 -c "import sqlite3; q=sqlite3.connect('file:/share/vorratsverwaltung/vorrat.db?mode=ro', uri=True); z=sqlite3.connect('$DB_PATH'); q.backup(z); z.close(); q.close()"
    if [ -d /share/vorratsverwaltung/bilder ]; then
        cp -a /share/vorratsverwaltung/bilder /share/vorratsverwaltung-test/
    fi
fi

# Bei JEDEM Start: Kalender und Benachrichtigung der Test-Kopie austragen – sonst würde die Test-App in
# denselben HA-Kalender schreiben wie die echte App (und deren Zwei-Wege-Abgleich Mahlzeiten löschen
# lassen) oder dieselben Push-Nachrichten schicken.
python3 -c "
import sqlite3
c = sqlite3.connect('$DB_PATH')
try:
    c.execute(\"UPDATE einstellungen SET kalender_entity='', timer_notify=''\"); c.commit()
except Exception as e:
    print('Test-Stand: Einstellungen nicht bereinigt:', e)
c.close()
"

echo "Starte Vorratsverwaltung..."
exec python3 /app/app.py
