#!/bin/bash
# scripts/health-check.sh

set -e

echo "🏥 Health Check - Vault & Consul"

VERBOSE=false
CHECK_VAULT=true
CHECK_CONSUL=true

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --no-vault)
            CHECK_VAULT=false
            shift
            ;;
        --no-consul)
            CHECK_CONSUL=false
            shift
            ;;
        --verbose)
            VERBOSE=true
            shift
            ;;
        *)
            echo "Unknown option: $1"
            exit 1
            ;;
    esac
done

check_vault() {
    echo ""
    echo "=== Vault Health Check ==="
    
    if ! command -v vault >/dev/null 2>&1; then
        echo "❌ Vault CLI not found"
        return 1
    fi
    
    # Check if Vault is reachable
    if ! vault status >/dev/null 2>&1; then
        echo "❌ Vault is not reachable"
        return 1
    fi
    
    VAULT_STATUS=$(vault status -format=json)
    
    # Parse status
    INITIALIZED=$(echo "$VAULT_STATUS" | jq -r '.initialized')
    SEALED=$(echo "$VAULT_STATUS" | jq -r '.sealed')
    VERSION=$(echo "$VAULT_STATUS" | jq -r '.version')
    CLUSTER_NAME=$(echo "$VAULT_STATUS" | jq -r '.cluster_name')
    
    if [ "$INITIALIZED" = "true" ]; then
        echo "✅ Vault is initialized"
    else
        echo "❌ Vault is not initialized"
    fi
    
    if [ "$SEALED" = "false" ]; then
        echo "✅ Vault is unsealed"
    else
        echo "❌ Vault is sealed"
    fi
    
    echo "📋 Version: $VERSION"
    echo "🏷️  Cluster: $CLUSTER_NAME"
    
    if [ "$VERBOSE" = true ]; then
        echo "🔍 Detailed status:"
        vault status
    fi
    
    # Check if we can read secrets
    if vault kv list secret/ >/dev/null 2>&1; then
        echo "✅ Can access secrets"
    else
        echo "⚠️  Cannot access secrets (may need authentication)"
    fi
}

check_consul() {
    echo ""
    echo "=== Consul Health Check ==="
    
    if ! command -v consul >/dev/null 2>&1; then
        echo "❌ Consul CLI not found"
        return 1
    fi
    
    # Check if Consul is reachable
    if ! consul members >/dev/null 2>&1; then
        echo "❌ Consul is not reachable"
        return 1
    fi
    
    CONSUL_MEMBERS=$(consul members -format=json)
    NODE_COUNT=$(echo "$CONSUL_MEMBERS" | jq 'length')
    ALIVE_COUNT=$(echo "$CONSUL_MEMBERS" | jq '[.[] | select(.Status == "alive")] | length')
    
    echo "👥 Cluster members: $NODE_COUNT"
    echo "❤️  Alive members: $ALIVE_COUNT"
    
    if [ "$ALIVE_COUNT" -eq "$NODE_COUNT" ]; then
        echo "✅ All Consul nodes are healthy"
    else
        echo "⚠️  Some Consul nodes are unhealthy"
    fi
    
    # Check leader
    if CONSUL_LEADER=$(consul operator raft list-peers -format=json 2>/dev/null); then
        LEADER=$(echo "$CONSUL_LEADER" | jq -r '.Peers[] | select(.Leader == true) | .Node')
        if [ -n "$LEADER" ]; then
            echo "👑 Leader: $LEADER"
        else
            echo "⚠️  No leader elected"
        fi
    fi
    
    if [ "$VERBOSE" = true ]; then
        echo "🔍 Detailed member list:"
        consul members
    fi
}

check_docker() {
    echo ""
    echo "=== Docker Health Check ==="
    
    if ! command -v docker >/dev/null 2>&1; then
        echo "❌ Docker not found"
        return 1
    fi
    
    # Check Docker daemon
    if docker info >/dev/null 2>&1; then
        echo "✅ Docker daemon is running"
    else
        echo "❌ Docker daemon is not accessible"
        return 1
    fi
    
    # Check running containers
    VAULT_CONTAINERS=$(docker ps --filter "name=vault" --format "{{.Names}}" | wc -l)
    CONSUL_CONTAINERS=$(docker ps --filter "name=consul" --format "{{.Names}}" | wc -l)
    
    echo "🐳 Vault containers: $VAULT_CONTAINERS"
    echo "🐳 Consul containers: $CONSUL_CONTAINERS"
    
    if [ "$VERBOSE" = true ]; then
        echo "🔍 Running containers:"
        docker ps --filter "name=vault" --filter "name=consul"
    fi
}

check_system() {
    echo ""
    echo "=== System Health Check ==="
    
    # Disk space
    DISK_USAGE=$(df / | awk 'NR==2 {print $5}' | sed 's/%//')
    if [ "$DISK_USAGE" -lt 80 ]; then
        echo "✅ Disk usage: ${DISK_USAGE}%"
    else
        echo "⚠️  High disk usage: ${DISK_USAGE}%"
    fi
    
    # Memory
    MEM_FREE=$(free -m | awk 'NR==2{printf "%.1f", $4*100/$2}')
    echo "💾 Free memory: ${MEM_FREE}%"
    
    # Load average
    LOAD_AVG=$(cat /proc/loadavg | cut -d' ' -f1-3)
    echo "📊 Load average: $LOAD_AVG"
}

main() {
    echo "Starting comprehensive health check..."
    
    check_docker
    check_system
    
    if [ "$CHECK_VAULT" = true ]; then
        check_vault
    fi
    
    if [ "$CHECK_CONSUL" = true ]; then
        check_consul
    fi
    
    echo ""
    echo "🎉 Health check completed!"
}

main "$@"