#!/bin/bash
# scripts/backup-vault.sh

set -e

echo "💾 Starting Vault backup..."

BACKUP_DIR="/backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RETENTION_DAYS=30

create_backup() {
    echo "Creating backup directory..."
    mkdir -p "$BACKUP_DIR/vault" "$BACKUP_DIR/consul"
    
    # Vault snapshot
    echo "Creating Vault snapshot..."
    vault operator raft snapshot save "$BACKUP_DIR/vault/snapshot_$TIMESTAMP.snap"
    
    # Consul snapshot
    echo "Creating Consul snapshot..."
    consul snapshot save "$BACKUP_DIR/consul/snapshot_$TIMESTAMP.snap"
    
    # Configuration backup
    echo "Backing up configurations..."
    tar -czf "$BACKUP_DIR/config_backup_$TIMESTAMP.tar.gz" \
        config/ \
        docker-compose*.yml \
        .env 2>/dev/null || true
}

encrypt_backup() {
    echo "Encrypting backups..."
    
    # Check if GPG key is available
    if command -v gpg >/dev/null 2>&1; then
        if gpg --list-keys "backup" >/dev/null 2>&1; then
            gpg --batch --yes --encrypt --recipient "backup" \
                "$BACKUP_DIR/vault/snapshot_$TIMESTAMP.snap"
            gpg --batch --yes --encrypt --recipient "backup" \
                "$BACKUP_DIR/consul/snapshot_$TIMESTAMP.snap"
            echo "Backups encrypted with GPG"
        else
            echo "GPG key 'backup' not found, skipping encryption"
        fi
    else
        echo "GPG not available, skipping encryption"
    fi
}

cleanup_old_backups() {
    echo "Cleaning up old backups (older than $RETENTION_DAYS days)..."
    find "$BACKUP_DIR" -name "*.snap" -mtime +$RETENTION_DAYS -delete
    find "$BACKUP_DIR" -name "*.tar.gz" -mtime +$RETENTION_DAYS -delete
    find "$BACKUP_DIR" -name "*.gpg" -mtime +$RETENTION_DAYS -delete
}

verify_backup() {
    echo "Verifying backup integrity..."
    
    if [ -f "$BACKUP_DIR/vault/snapshot_$TIMESTAMP.snap" ]; then
        echo "✅ Vault snapshot created: $BACKUP_DIR/vault/snapshot_$TIMESTAMP.snap"
    else
        echo "❌ Vault snapshot creation failed"
        return 1
    fi
    
    if [ -f "$BACKUP_DIR/consul/snapshot_$TIMESTAMP.snap" ]; then
        echo "✅ Consul snapshot created: $BACKUP_DIR/consul/snapshot_$TIMESTAMP.snap"
    else
        echo "❌ Consul snapshot creation failed"
        return 1
    fi
}

main() {
    create_backup
    verify_backup
    encrypt_backup
    cleanup_old_backups
    
    echo ""
    echo "🎉 Backup completed successfully!"
    echo "Backup files:"
    ls -la "$BACKUP_DIR/vault/snapshot_$TIMESTAMP.snap"*
    ls -la "$BACKUP_DIR/consul/snapshot_$TIMESTAMP.snap"*
}

main "$@"