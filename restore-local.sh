#!/bin/bash

# Configuration
CONTAINER_NAME="postgres-dev"
DB_NAME="prod_clone"
DB_USER="postgres"
BACKUP_DIR="/cygdrive/d/Cursor-Workspace/warplay-database/backups"
BACKUP_DIR_WINDOWS="d:/Cursor-Workspace/warplay-database/backups"

# Check if a backup file was provided
if [ -z "$1" ]; then
    echo "Usage: ./restore-local.sh <backup-file.sql.gz>"
    echo ""
    echo "Available backups:"
    ls -lh $BACKUP_DIR/*.sql.gz
    exit 1
fi

BACKUP_FILE="$1"

# Check if container is running
if ! docker ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
    echo "Error: Container '$CONTAINER_NAME' is not running."
    echo "Please start it with Docker Desktop first."
    exit 1
fi

echo "Extracting backup..."
TEMP_SQL="/tmp/warplay_restore_temp.sql"
gunzip -c "$BACKUP_FILE" > "$TEMP_SQL"

echo "Dropping and recreating database..."
docker exec -i $CONTAINER_NAME psql -U $DB_USER -c "DROP DATABASE IF EXISTS $DB_NAME;"
docker exec -i $CONTAINER_NAME psql -U $DB_USER -c "CREATE DATABASE $DB_NAME;"

echo "Restoring backup to local database..."
cat "$TEMP_SQL" | docker exec -i $CONTAINER_NAME psql -U $DB_USER -d $DB_NAME

if [ $? -eq 0 ]; then
    echo ""
    echo "=== Restore completed successfully! ==="
    echo "Database: $DB_NAME"
    echo "Connection: postgresql://$DB_USER@localhost:5432/$DB_NAME"
    echo ""
    echo "Database tables:"
    docker exec -i $CONTAINER_NAME psql -U $DB_USER -d $DB_NAME -c "\dt"
else
    echo ""
    echo "Restore failed!"
    exit 1
fi

# Cleanup
rm -f "$TEMP_SQL"
