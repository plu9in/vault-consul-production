#!/bin/bash
# scripts/init-vault.sh

set -e

echo "🔐 Initializing Vault..."

check_vault_status() {
    if vault status 2>/dev/null | grep -q "Sealed.*true"; then
        return 1
    else
        return 0
    fi
}

init_vault() {
    echo "Initializing Vault cluster..."
    
    # Check if already initialized
    if check_vault_status; then
        echo "Vault is already initialized and unsealed"
        return 0
    fi
    
    # Initialize Vault
    INIT_OUTPUT=$(vault operator init -key-shares=5 -key-threshold=3 -format=json)
    
    # Save initialization data
    mkdir -p secrets/tokens
    echo "$INIT_OUTPUT" > secrets/tokens/vault-init.json
    
    # Extract keys and token
    for i in {0..4}; do
        key=$(echo "$INIT_OUTPUT" | jq -r ".unseal_keys_b64[$i]")
        echo "Unseal Key $((i+1)): $key" >> secrets/tokens/unseal-keys.txt
    done
    
    ROOT_TOKEN=$(echo "$INIT_OUTPUT" | jq -r '.root_token')
    echo "Root Token: $ROOT_TOKEN" >> secrets/tokens/root-token.txt
    
    echo "Vault initialized successfully"
    echo "Unseal keys saved to: secrets/tokens/unseal-keys.txt"
    echo "Root token saved to: secrets/tokens/root-token.txt"
    
    # Unseal Vault
    unseal_vault
}

unseal_vault() {
    echo "Unsealing Vault..."
    
    if [ ! -f "secrets/tokens/unseal-keys.txt" ]; then
        echo "Error: Unseal keys not found"
        exit 1
    fi
    
    # Use first 3 keys to unseal
    for i in {1..3}; do
        key=$(grep "Unseal Key $i:" secrets/tokens/unseal-keys.txt | cut -d' ' -f4)
        if [ -n "$key" ]; then
            vault operator unseal "$key"
        fi
    done
    
    echo "Vault unsealed successfully"
}

configure_vault() {
    echo "Configuring Vault..."
    
    # Set root token
    export VAULT_TOKEN=$(grep "Root Token:" secrets/tokens/root-token.txt | cut -d' ' -f3)
    
    if [ -z "$VAULT_TOKEN" ]; then
        echo "Error: Root token not found"
        return 1
    fi
    
    # Enable audit logging
    vault audit enable file file_path=/vault/logs/audit.log
    
    # Enable KV v2 secrets engine
    vault secrets enable -version=2 -path=secret kv
    
    # Create basic policies
    vault policy write admin - << EOF
path "*" {
  capabilities = ["create", "read", "update", "delete", "list", "sudo"]
}
EOF
    
    echo "Vault configuration completed"
}

main() {
    # Wait for Vault to be ready
    echo "Waiting for Vault to be ready..."
    until vault status 2>/dev/null | grep -q "Initialized"; do
        sleep 2
    done
    
    # Check if initialized
    if vault status 2>/dev/null | grep -q "Initialized.*true"; then
        echo "Vault is already initialized"
        unseal_vault
    else
        init_vault
    fi
    
    configure_vault
    
    echo "🎉 Vault initialization completed!"
    echo ""
    echo "Important:"
    echo "  - Store unseal keys securely: secrets/tokens/unseal-keys.txt"
    echo "  - Root token: secrets/tokens/root-token.txt"
    echo "  - Never commit these files to git!"
}

main "$@"