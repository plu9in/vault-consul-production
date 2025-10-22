#!/bin/bash
# scripts/generate-configs.sh

set -e

# Configuration
TEMPLATES_DIR="config"
OUTPUT_DIR="config"
ENVIRONMENT="development"

show_help() {
    cat << EOF
Generate Vault and Consul configurations

Usage: $0 [OPTIONS]

Options:
  -e, --env ENV    Environment (development, production, ha) [default: development]
  -h, --help       Show this help message
  -o, --output DIR Output directory [default: config]

Examples:
  $0 --env development
  $0 --env production
  $0 --env ha
EOF
}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -e|--env)
            ENVIRONMENT="$2"
            shift 2
            ;;
        -o|--output)
            OUTPUT_DIR="$2"
            shift 2
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            show_help
            exit 1
            ;;
    esac
done

# Variables par environnement
case $ENVIRONMENT in
    development)
        CONSUL_ADDRESS="consul-server:8500"
        CONSUL_TOKEN=""
        TLS_DISABLE="true"
        TLS_CERT_FILE=""
        TLS_KEY_FILE=""
        API_ADDR="http://vault:8200"
        CLUSTER_ADDR="https://vault:8201"
        DATACENTER="dc1"
        SERVER="true"
        BOOTSTRAP_EXPECT="1"
        ACL_ENABLED="false"
        ACL_DEFAULT_POLICY="allow"
        TLS_VERIFY_INCOMING="false"
        TLS_VERIFY_OUTGOING="false"
        ;;
    production)
        CONSUL_ADDRESS="consul-server1:8500"
        CONSUL_TOKEN=""
        TLS_DISABLE="false"
        TLS_CERT_FILE="/vault/tls/tls.crt"
        TLS_KEY_FILE="/vault/tls/tls.key"
        API_ADDR="https://vault-node1:8200"
        CLUSTER_ADDR="https://vault-node1:8201"
        DATACENTER="dc1"
        SERVER="true"
        BOOTSTRAP_EXPECT="3"
        ACL_ENABLED="true"
        ACL_DEFAULT_POLICY="deny"
        TLS_VERIFY_INCOMING="true"
        TLS_VERIFY_OUTGOING="true"
        ;;
    ha)
        CONSUL_ADDRESS="consul-server1:8500"
        CONSUL_TOKEN=""
        TLS_DISABLE="false"
        TLS_CERT_FILE="/vault/tls/tls.crt"
        TLS_KEY_FILE="/vault/tls/tls.key"
        API_ADDR="https://vault.company.com:8200"
        CLUSTER_ADDR="https://vault-node1:8201"
        DATACENTER="dc1"
        SERVER="true"
        BOOTSTRAP_EXPECT="3"
        ACL_ENABLED="true"
        ACL_DEFAULT_POLICY="deny"
        TLS_VERIFY_INCOMING="true"
        TLS_VERIFY_OUTGOING="true"
        ;;
    *)
        echo "Unknown environment: $ENVIRONMENT"
        exit 1
        ;;
esac

echo "Generating configurations for environment: $ENVIRONMENT"

# Génération configuration Vault
echo "Generating Vault configuration..."
sed \
    -e "s|{{CONSUL_ADDRESS}}|$CONSUL_ADDRESS|g" \
    -e "s|{{CONSUL_TOKEN}}|$CONSUL_TOKEN|g" \
    -e "s|{{TLS_DISABLE}}|$TLS_DISABLE|g" \
    -e "s|{{TLS_CERT_FILE}}|$TLS_CERT_FILE|g" \
    -e "s|{{TLS_KEY_FILE}}|$TLS_KEY_FILE|g" \
    -e "s|{{API_ADDR}}|$API_ADDR|g" \
    -e "s|{{CLUSTER_ADDR}}|$CLUSTER_ADDR|g" \
    "$TEMPLATES_DIR/vault/vault.hcl.template" > "$OUTPUT_DIR/vault/vault.hcl"

# Génération configuration Consul
echo "Generating Consul configuration..."
sed \
    -e "s|{{DATACENTER}}|$DATACENTER|g" \
    -e "s|{{DATA_DIR}}|/consul/data|g" \
    -e "s|{{SERVER}}|$SERVER|g" \
    -e "s|{{BOOTSTRAP_EXPECT}}|$BOOTSTRAP_EXPECT|g" \
    -e "s|{{ACL_ENABLED}}|$ACL_ENABLED|g" \
    -e "s|{{ACL_DEFAULT_POLICY}}|$ACL_DEFAULT_POLICY|g" \
    -e "s|{{TLS_CA_FILE}}|/consul/tls/ca.crt|g" \
    -e "s|{{TLS_CERT_FILE}}|/consul/tls/server.crt|g" \
    -e "s|{{TLS_KEY_FILE}}|/consul/tls/server.key|g" \
    -e "s|{{TLS_VERIFY_INCOMING}}|$TLS_VERIFY_INCOMING|g" \
    -e "s|{{TLS_VERIFY_OUTGOING}}|$TLS_VERIFY_OUTGOING|g" \
    "$TEMPLATES_DIR/consul/consul.hcl.template" > "$OUTPUT_DIR/consul/consul.hcl"

echo "Configurations generated successfully in: $OUTPUT_DIR"