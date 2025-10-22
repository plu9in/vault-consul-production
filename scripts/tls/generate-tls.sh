#!/bin/bash
# scripts/tls/generate-tls.sh

set -e

echo "🔐 Generating TLS certificates..."

CA_DIR="secrets/tls/ca"
VAULT_DIR="secrets/tls/vault"
CONSUL_DIR="secrets/tls/consul"
HAPROXY_DIR="secrets/tls/haproxy"

DOMAIN="${DOMAIN:-localhost}"
DAYS_VALID="${DAYS_VALID:-365}"

generate_ca() {
    echo "Generating Certificate Authority..."
    
    mkdir -p "$CA_DIR"
    
    # Generate CA private key
    openssl genrsa -out "$CA_DIR/ca.key" 4096
    
    # Generate CA certificate
    openssl req -new -x509 -days "$DAYS_VALID" -key "$CA_DIR/ca.key" -out "$CA_DIR/ca.crt" \
        -subj "/C=FR/ST=Paris/L=Paris/O=Company/CN=Vault CA"
    
    echo "✅ CA generated: $CA_DIR/ca.crt"
}

generate_vault_cert() {
    echo "Generating Vault certificates..."
    
    mkdir -p "$VAULT_DIR"
    
    # Generate private key
    openssl genrsa -out "$VAULT_DIR/tls.key" 2048
    
    # Generate CSR
    openssl req -new -key "$VAULT_DIR/tls.key" -out "$VAULT_DIR/tls.csr" \
        -subj "/C=FR/ST=Paris/L=Paris/O=Company/CN=vault.$DOMAIN" \
        -addext "subjectAltName = DNS:vault.$DOMAIN, DNS:localhost, IP:127.0.0.1"
    
    # Sign certificate with CA
    openssl x509 -req -days "$DAYS_VALID" -in "$VAULT_DIR/tls.csr" -CA "$CA_DIR/ca.crt" \
        -CAkey "$CA_DIR/ca.key" -CAcreateserial -out "$VAULT_DIR/tls.crt" \
        -extfile <(echo "subjectAltName = DNS:vault.$DOMAIN, DNS:localhost, IP:127.0.0.1")
    
    echo "✅ Vault certificates generated"
}

generate_consul_cert() {
    echo "Generating Consul certificates..."
    
    mkdir -p "$CONSUL_DIR"
    
    # Generate private key
    openssl genrsa -out "$CONSUL_DIR/server.key" 2048
    
    # Generate CSR
    openssl req -new -key "$CONSUL_DIR/server.key" -out "$CONSUL_DIR/server.csr" \
        -subj "/C=FR/ST=Paris/L=Paris/O=Company/CN=consul.$DOMAIN" \
        -addext "subjectAltName = DNS:consul.$DOMAIN, DNS:localhost, IP:127.0.0.1, DNS:consul-server1, DNS:consul-server2, DNS:consul-server3"
    
    # Sign certificate with CA
    openssl x509 -req -days "$DAYS_VALID" -in "$CONSUL_DIR/server.csr" -CA "$CA_DIR/ca.crt" \
        -CAkey "$CA_DIR/ca.key" -CAcreateserial -out "$CONSUL_DIR/server.crt" \
        -extfile <(echo "subjectAltName = DNS:consul.$DOMAIN, DNS:localhost, IP:127.0.0.1, DNS:consul-server1, DNS:consul-server2, DNS:consul-server3")
    
    echo "✅ Consul certificates generated"
}

generate_haproxy_cert() {
    echo "Generating HAProxy certificate bundle..."
    
    mkdir -p "$HAPROXY_DIR"
    
    # Combine certificate and key for HAProxy
    cat "$VAULT_DIR/tls.crt" "$VAULT_DIR/tls.key" > "$HAPROXY_DIR/vault.pem"
    
    echo "✅ HAProxy certificate bundle generated"
}

verify_certificates() {
    echo ""
    echo "🔍 Verifying certificates..."
    
    # Verify CA
    openssl x509 -in "$CA_DIR/ca.crt" -noout -subject
    
    # Verify Vault certificate
    openssl x509 -in "$VAULT_DIR/tls.crt" -noout -subject
    
    # Verify Consul certificate
    openssl x509 -in "$CONSUL_DIR/server.crt" -noout -subject
    
    echo "✅ All certificates verified"
}

main() {
    echo "TLS Certificate Generation"
    echo "Domain: $DOMAIN"
    echo "Valid for: $DAYS_VALID days"
    echo ""
    
    generate_ca
    generate_vault_cert
    generate_consul_cert
    generate_haproxy_cert
    verify_certificates
    
    echo ""
    echo "🎉 TLS certificates generated successfully!"
    echo ""
    echo "📁 Generated files:"
    echo "  CA: $CA_DIR/ca.crt"
    echo "  Vault: $VAULT_DIR/tls.crt, $VAULT_DIR/tls.key"
    echo "  Consul: $CONSUL_DIR/server.crt, $CONSUL_DIR/server.key"
    echo "  HAProxy: $HAPROXY_DIR/vault.pem"
    echo ""
    echo "⚠️  Remember to:"
    echo "  - Distribute CA certificate to clients"
    echo "  - Update configurations to use TLS"
    echo "  - Set TLS_ENABLED=true in .env file"
}

main "$@"