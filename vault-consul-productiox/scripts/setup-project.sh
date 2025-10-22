#!/bin/bash
# scripts/setup-project.sh

set -e

echo "🚀 Vault & Consul Production Setup"
echo "=================================="

# Couleurs pour l'output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Fonctions d'affichage
log_info() { echo -e "${BLUE}ℹ️ $1${NC}"; }
log_success() { echo -e "${GREEN}✅ $1${NC}"; }
log_warning() { echo -e "${YELLOW}⚠️ $1${NC}"; }
log_error() { echo -e "${RED}❌ $1${NC}"; }

# Vérification des prérequis
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    local missing=()
    
    for cmd in docker docker-compose git openssl; do
        if ! command -v "$cmd" &> /dev/null; then
            missing+=("$cmd")
        fi
    done
    
    if [ ${#missing[@]} -gt 0 ]; then
        log_error "Missing prerequisites: ${missing[*]}"
        exit 1
    fi
    
    log_success "All prerequisites met"
}

# Création de la structure de dossiers
create_directory_structure() {
    log_info "Creating directory structure..."
    
    local dirs=(
        "secrets/tls/vault"
        "secrets/tls/consul"
        "secrets/tls/haproxy"
        "secrets/tokens"
        "secrets/keys"
        "volumes/vault/data"
        "volumes/vault/logs"
        "volumes/vault/audit"
        "volumes/consul/data"
        "backups/vault"
        "backups/consul"
        "backups/config"
        "config/vault/policies"
        "config/consul"
        "config/haproxy"
        "scripts/tls"
        "scripts/git-hooks"
        "templates"
        "examples/single-node"
        "examples/multi-node"
        "examples/ha-setup"
    )
    
    for dir in "${dirs[@]}"; do
        mkdir -p "$dir"
    done
    
    log_success "Directory structure created"
}

# Copie des scripts
setup_scripts() {
    log_info "Setting up scripts..."
    
    # Rendre les scripts exécutables
    find scripts/ -name "*.sh" -exec chmod +x {} \; 2>/dev/null || true
    
    log_success "Scripts setup completed"
}

# Configuration Git hooks
setup_git_hooks() {
    log_info "Setting up Git hooks..."
    
    if [ -d ".git" ]; then
        if [ -f "scripts/setup-git-hooks.sh" ]; then
            ./scripts/setup-git-hooks.sh
        else
            log_warning "Git hooks setup script not found"
        fi
    else
        log_warning "Not a Git repository. Skipping Git hooks."
    fi
}

# Création des fichiers de configuration de base
create_config_templates() {
    log_info "Creating configuration templates..."
    
    # Fichier .env.example
    cat > .env.example << 'EOF'
# Vault & Consul Configuration
# Copy to .env and update with your values

# Versioning
VAULT_VERSION=1.15.0
CONSUL_VERSION=1.16.0

# Network
DOMAIN=company.com
VAULT_API_ADDR=https://vault.company.com:8200
CONSUL_HTTP_ADDR=https://consul.company.com:8500

# Security
VAULT_DISABLE_MLOCK=false
CONSUL_ACL_DEFAULT_POLICY=deny

# Deployment
DEPLOYMENT_ENV=development  # development, production, ha
NODE_COUNT=3

# Backup
BACKUP_RETENTION_DAYS=30
BACKUP_ENCRYPTION_KEY_ID=backup@company.com

# TLS
TLS_ENABLED=false  # Set to true for production
EOF

    # Template de configuration Vault
    cat > config/vault/vault.hcl.template << 'EOF'
storage "consul" {
  address = "{{CONSUL_ADDRESS}}"
  path    = "vault/"
  token   = "{{CONSUL_TOKEN}}"
}

listener "tcp" {
  address       = "0.0.0.0:8200"
  tls_cert_file = "{{TLS_CERT_FILE}}"
  tls_key_file  = "{{TLS_KEY_FILE}}"
  tls_disable   = "{{TLS_DISABLE}}"
}

api_addr     = "{{API_ADDR}}"
cluster_addr = "{{CLUSTER_ADDR}}"

ui = true

telemetry {
  prometheus_retention_time = "30s"
  disable_hostname = true
}
EOF

    # Template de configuration Consul
    cat > config/consul/consul.hcl.template << 'EOF'
datacenter = "{{DATACENTER}}"
data_dir = "{{DATA_DIR}}"
server = {{SERVER}}
bootstrap_expect = {{BOOTSTRAP_EXPECT}}
client_addr = "0.0.0.0"

ports {
  http = 8500
  https = 8501
}

acl {
  enabled = {{ACL_ENABLED}}
  default_policy = "{{ACL_DEFAULT_POLICY}}"
  enable_token_persistence = true
}

tls {
  defaults {
    ca_file = "{{TLS_CA_FILE}}"
    cert_file = "{{TLS_CERT_FILE}}"
    key_file = "{{TLS_KEY_FILE}}"
    verify_incoming = {{TLS_VERIFY_INCOMING}}
    verify_outgoing = {{TLS_VERIFY_OUTGOING}}
  }
}
EOF

    log_success "Configuration templates created"
}

# Génération des configurations initiales
generate_initial_configs() {
    log_info "Generating initial configurations..."
    
    if [ -f "scripts/generate-configs.sh" ]; then
        ./scripts/generate-configs.sh --env development
    else
        log_warning "Config generation script not found"
    fi
}

# Main execution
main() {
    log_info "Starting Vault & Consul production setup..."
    
    check_prerequisites
    create_directory_structure
    setup_scripts
    create_config_templates
    setup_git_hooks
    generate_initial_configs
    
    log_success "🎉 Setup completed successfully!"
    echo ""
    log_info "Next steps:"
    echo "  1. Review and update .env.example then copy to .env"
    echo "  2. For production: Generate TLS certificates"
    echo "  3. Start services: docker-compose -f docker-compose.dev.yml up -d"
    echo "  4. Initialize Vault: ./scripts/init-vault.sh"
    echo ""
    log_info "Quick start for development:"
    echo "  ./scripts/setup-project.sh"
    echo "  docker-compose -f docker-compose.dev.yml up -d"
    echo "  ./scripts/init-vault.sh"
}

main "$@"