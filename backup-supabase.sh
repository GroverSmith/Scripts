#!/bin/bash

# Configuration
SUPABASE_PASSWORD="change_me"
SUPABASE_DB_URL="postgresql://postgres.tacrlgamtlqlblvybprz:${SUPABASE_PASSWORD}@aws-1-us-east-2.pooler.supabase.com:6543/postgres"

# Script settings - use absolute Windows path for Docker
BACKUP_DIR="/cygdrive/d/Cursor-Workspace/warplay-database/backups"
BACKUP_DIR_WINDOWS="d:/Cursor-Workspace/warplay-database/backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="warplay_backup_${TIMESTAMP}.sql"

echo "Starting backup from Supabase..."

# Use absolute Windows path for Docker volume mount
docker run --rm \
  -v "${BACKUP_DIR_WINDOWS}:/backups" \
  postgres:17 \
  pg_dump "$SUPABASE_DB_URL" \
  --no-owner \
  --no-privileges \
  --clean \
  --if-exists \
  -f "/backups/${BACKUP_FILE}"

if [ $? -eq 0 ]; then
    echo "Backup completed successfully: ${BACKUP_DIR}/${BACKUP_FILE}"
    
    # Compress the backup
    gzip "${BACKUP_DIR}/${BACKUP_FILE}"
    echo "Backup compressed: ${BACKUP_DIR}/${BACKUP_FILE}.gz"
    
    # Show backup info
    ls -lh "${BACKUP_DIR}/${BACKUP_FILE}.gz"
    
    # Keep only last 30 days of backups
    find $BACKUP_DIR -name "*.sql.gz" -mtime +30 -delete
    echo "Old backups cleaned up (keeping last 30 days)"
else
    echo "Backup failed!"
    exit 1
fi
