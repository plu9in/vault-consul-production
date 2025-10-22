#!/bin/bash
# scripts/setup-git-hooks.sh

set -e

echo "🔧 Setting up Git hooks..."

HOOKS_SOURCE_DIR="scripts/git-hooks"
HOOKS_TARGET_DIR=".git/hooks"

# Create git hooks directory if it doesn't exist
mkdir -p "$HOOKS_TARGET_DIR"

# Pre-commit hook
cat > "$HOOKS_TARGET_DIR/pre-commit" << 'EOF'
#!/bin/bash

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo "Scanning for sensitive files..."

FORBIDDEN_PATTERNS=(
    "*.key"
    "*.token"
    "*.crt"
    "*.pem"
    "*.p12"
    "*.pfx"
    "unseal_keys*"
    "root_token*"
    ".env"
    "secrets/*"
    "backups/*"
)

SENSITIVE_KEYWORDS=(
    "password.*="
    "token.*="
    "secret.*="
    "key.*="
    "unseal.*key"
    "root.*token"
    "BEGIN.*PRIVATE.*KEY"
    "BEGIN.*RSA.*PRIVATE.*KEY"
    "BEGIN.*CERTIFICATE"
)

ERRORS=0

for file in $(git diff --cached --name-only); do
    for pattern in "${FORBIDDEN_PATTERNS[@]}"; do
        if [[ "$file" == $pattern ]]; then
            echo -e "${RED}COMMIT REJECTED:${NC} Sensitive file: $file"
            ERRORS=$((ERRORS + 1))
        fi
    done
done

for file in $(git diff --cached --name-only); do
    if git diff --cached "$file" | grep -q "Binary files"; then
        continue
    fi
    
    for keyword in "${SENSITIVE_KEYWORDS[@]}"; do
        if git diff --cached "$file" | grep -i -E "$keyword" > /dev/null; then
            echo -e "${RED}COMMIT REJECTED:${NC} Sensitive content in: $file"
            echo -e "   Pattern: $keyword"
            ERRORS=$((ERRORS + 1))
        fi
    done
done

ENV_FILES=$(git diff --cached --name-only | grep "\.env" | grep -v "\.env.example")
if [ -n "$ENV_FILES" ]; then
    echo -e "${RED}COMMIT REJECTED:${NC} .env files: $ENV_FILES"
    ERRORS=$((ERRORS + 1))
fi

if [ $ERRORS -gt 0 ]; then
    echo -e "\n${RED}Commit blocked! $ERRORS security issue(s) found.${NC}"
    echo -e "Use: ${YELLOW}git commit --no-verify${NC} to bypass (not recommended)"
    exit 1
else
    echo -e "${GREEN}No sensitive files detected.${NC}"
fi

exit 0
EOF

# Pre-push hook
cat > "$HOOKS_TARGET_DIR/pre-push" << 'EOF'
#!/bin/bash

RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

echo "Pre-push security scan..."

RECENT_COMMITS=10
SENSITIVE_FILES=$(git log --oneline -n $RECENT_COMMITS --name-only --pretty=format: | sort | uniq | grep -E '\.(key|token|crt|pem|env)$' | grep -v ".env.example")

if [ -n "$SENSITIVE_FILES" ]; then
    echo -e "${RED}PUSH BLOCKED:${NC} Sensitive files in recent commits:"
    echo "$SENSITIVE_FILES"
    echo -e "\nTo fix:"
    echo "1. Remove from history: git filter-branch --force --index-filter 'git rm --cached --ignore-unmatch FILENAME'"
    echo "2. Force push: git push --force"
    exit 1
fi

echo -e "${GREEN}Security scan passed.${NC}"
exit 0
EOF

# Commit-msg hook
cat > "$HOOKS_TARGET_DIR/commit-msg" << 'EOF'
#!/bin/bash

MSG_FILE=$1
COMMIT_MSG=$(cat "$MSG_FILE")

if [ ${#COMMIT_MSG} -lt 10 ]; then
    echo "Commit message too short. Minimum 10 characters required."
    exit 1
fi

if ! echo "$COMMIT_MSG" | grep -qE "^(feat|fix|docs|style|refactor|test|chore|perf|ci|build|revert): "; then
    echo "Consider using: <type>: <description>"
    echo "Types: feat, fix, docs, style, refactor, test, chore, perf, ci, build, revert"
fi
EOF

# Make hooks executable
chmod +x "$HOOKS_TARGET_DIR/pre-commit"
chmod +x "$HOOKS_TARGET_DIR/pre-push"
chmod +x "$HOOKS_TARGET_DIR/commit-msg"

echo "✅ Git hooks installed successfully!"
echo ""
echo "Available hooks:"
echo "  pre-commit    - Security file scanner"
echo "  pre-push      - History security check"
echo "  commit-msg    - Message format validator"