#!/bin/bash
# scripts/restore-vault.sh

set -e

echo "🔄 Starting Vault restoration..."

SNAPSHOT_FILE="$1"
SNAPSHOT_TYPE="${2:-vault}"  # vault or consul

show_help() {
    cat << EOF
Restore Vault or Consul from snapshot

Usage: $0 <snapshot_file> [type]

Arguments:
  snapshot_file  Path to snapshot file
  type           Type of snapshot (vault|consul) [default: vault]

Examples:
  $0 /backups/snapshot.snap vault
  $0 /backups/consul.snap consul
  $0 /backups/snapshot.snap.gpg vault  # Encrypted backup
EOF
}

decrypt_backup() {
    local encrypted_file="$1"
    local output_file="${encrypted_file%.gpg}"
    
    if [[ "$encrypted_file" == *.gpg ]]; then
        echo "Decrypting backup file..."
        gpg --batch --yes --decrypt --output "$output_file" "$encrypted_file"
        if [ $? -eq 0 ]; then
            echo "✅ Backup decrypted successfully"
            SNAPSHOT_FILE="$output_file"
        else
            echo "❌ Failed to decrypt backup"
            exit 1
        fi
    fi
}

restore_vault() {
    echo "Restoring Vault from snapshot: $SNAPSHOT_FILE"
    
    # Check if Vault is sealed
    if vault status | grep -q "Sealed.*false"; then
        echo "Vault is unsealed, sealing first..."
        vault operator seal
    fi
    
    # Restore snapshot
    vault operator raft snapshot restore -force "$SNAPSHOT_FILE"
    
    echo "✅ Vault snapshot restored successfully"
    
    # Unseal Vault
    echo "Unsealing Vault..."
    if [ -f "secrets/tokens/unseal-keys.txt" ]; then
        for i in {1..3}; do
            key=$(grep "Unseal Key $i:" secrets/tokens/unseal-keys.txt | cut -d' ' -f4)
            if [ -n "$key" ]; then
                vault operator unseal "$key"
            fi
        done
    else
        echo "⚠️  Unseal keys not found, Vault remains sealed"
    fi
}

restore_consul() {
    echo "Restoring Consul from snapshot: $SNAPSHOT_FILE"
    consul snapshot restore "$SNAPSHOT_FILE"
    echo "✅ Consul snapshot restored successfully"
}

main() {
    if [ $# -lt 1 ]; then
        show_help
        exit 1
    fi
    
    if [ ! -f "$SNAPSHOT_FILE" ]; then
        echo "❌ Snapshot file not found: $SNAPSHOT_FILE"
        exit 1
    fi
    
    # Decrypt if needed
    decrypt_backup "$SNAPSHOT_FILE"
    
    case $SNAPSHOT_TYPE in
        vault)
            restore_vault
            ;;
        consul)
            restore_consul
            ;;
        *)
            echo "❌ Unknown snapshot type: $SNAPSHOT_TYPE"
            show_help
            exit 1
            ;;
    esac
    
    echo ""
    echo "🎉 Restoration completed successfully!"
    echo "Please verify the restoration:"
    echo "  vault status"
    echo "  consul members"
}

main "$@"