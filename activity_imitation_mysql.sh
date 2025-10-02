#!/bin/bash

# Configuration
DB_HOST="localhost"
DB_USER="root"
DB_PASS="password"
DB_NAME="mydb"
TABLE_NAME="activity_test_log"
DELAY_SEC=5  # delay between actions (in seconds)

# Create table if not exists
echo "[*] Checking/creating table $TABLE_NAME..."
mysql -h"$DB_HOST" -u"$DB_USER" -p"$DB_PASS" "$DB_NAME" << EOF
CREATE TABLE IF NOT EXISTS $TABLE_NAME (
    id INT AUTO_INCREMENT PRIMARY KEY,
    event_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    user_action VARCHAR(255),
    random_value INT
);
EOF

if [ $? -ne 0 ]; then
    echo "[!] Database connection failed. Please check credentials or database availability."
    exit 1
fi

echo "[+] Table is ready. Starting activity simulation..."
echo "    Press Ctrl+C to stop."

# Main loop
while true; do
    # Generate random data
    ACTION=$(shuf -n1 -e "LOGIN" "LOGOUT" "UPDATE_PROFILE" "VIEW_PAGE" "DOWNLOAD_FILE" "ERROR_404")
    RAND_VAL=$((RANDOM % 1000))

    # Insert record
    mysql -h"$DB_HOST" -u"$DB_USER" -p"$DB_PASS" "$DB_NAME" -e \
        "INSERT INTO $TABLE_NAME (user_action, random_value) VALUES ('$ACTION', $RAND_VAL);"

    if [ $? -eq 0 ]; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] + Inserted: $ACTION ($RAND_VAL)"
    else
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] ! Insert failed"
    fi

    # Read last 3 records (simulate SELECT queries)
    echo "    [Reading] Latest entries:"
    mysql -h"$DB_HOST" -u"$DB_USER" -p"$DB_PASS" "$DB_NAME" -e \
        "SELECT id, event_time, user_action, random_value FROM $TABLE_NAME ORDER BY id DESC LIMIT 3;" 2>/dev/null | while IFS= read -r line; do
        echo "      $line"
    done

    # Delete records older than latest 100 (to prevent unbounded growth)
    mysql -h"$DB_HOST" -u"$DB_USER" -p"$DB_PASS" "$DB_NAME" -e \
        "DELETE FROM $TABLE_NAME WHERE id <= (SELECT MAX(id) - 100 FROM (SELECT MAX(id) as id FROM $TABLE_NAME) AS t);" 2>/dev/null

    # Delay
    sleep $DELAY_SEC
done
