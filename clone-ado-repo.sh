#!/usr/bin/env bash

# Script to clone Azure DevOps repositories with proper authentication setup
# Usage: ./clone-ado-repo.sh <username> <repo-url> [credential-store]
# Compatible with Linux and macOS

set -e

# Check if correct number of arguments provided
if [ $# -lt 2 ] || [ $# -gt 3 ]; then
    echo "Usage: $0 <username> <repo-url> [credential-store]"
    echo "Example: $0 b-bvesel@microsoft.com https://dev.azure.com/msazure/AzureRedHatOpenShift/_git/sdp-pipelines"
    echo "Example: $0 b-bvesel@microsoft.com https://dev.azure.com/msazure/AzureRedHatOpenShift/_git/sdp-pipelines cache"
    echo "Example: $0 b-bvesel@microsoft.com https://dev.azure.com/msazure/AzureRedHatOpenShift/_git/sdp-pipelines keychain  # macOS"
    echo ""
    echo "credential-store: Defaults to 'cache'. Common options include:"
    echo "  - cache: In-memory storage (all platforms)"
    echo "  - gpg: GPG-encrypted storage (Linux)"
    echo "  - keychain: macOS Keychain (macOS only)"
    echo "  - wincred: Windows Credential Manager (Windows only)"
    echo "  - plaintext: Unencrypted storage (not recommended)"
    exit 1
fi

USERNAME="$1"
REPO_URL="$2"

# Detect platform and set appropriate default credential store
if [ -z "$3" ]; then
    case "$(uname -s)" in
        Darwin*)
            CREDENTIAL_STORE="keychain"
            echo "Detected macOS: defaulting to 'keychain' credential store"
            ;;
        Linux*)
            CREDENTIAL_STORE="cache"
            echo "Detected Linux: defaulting to 'cache' credential store"
            ;;
        CYGWIN*|MINGW*|MSYS*)
            CREDENTIAL_STORE="wincred"
            echo "Detected Windows: defaulting to 'wincred' credential store"
            ;;
        *)
            CREDENTIAL_STORE="cache"
            echo "Unknown platform: defaulting to 'cache' credential store"
            ;;
    esac
else
    CREDENTIAL_STORE="$3"
fi

# Extract repository name from URL
# This handles URLs like: https://dev.azure.com/org/project/_git/repo-name
REPO_NAME=$(basename "$REPO_URL")
if [ -z "$REPO_NAME" ]; then
    echo "Error: Could not extract repository name from URL: $REPO_URL"
    exit 1
fi

echo "Cloning repository: $REPO_NAME"
echo "Repository URL: $REPO_URL"
echo "Username: $USERNAME"
echo "Credential store: $CREDENTIAL_STORE"
echo

# Create and enter repository directory
if [ -d "$REPO_NAME" ]; then
    echo "Warning: Directory $REPO_NAME already exists. Please remove it or choose a different location."
    exit 1
fi

mkdir "$REPO_NAME"
cd "$REPO_NAME"

# Initialize git repository
echo "Initializing git repository..."
git init

# Add remote origin
echo "Adding remote origin..."
git remote add origin "$REPO_URL"

# Check if git-credential-manager is installed and get its path
GCM_PATH=$(command -v git-credential-manager 2>/dev/null)
if [ -z "$GCM_PATH" ]; then
    echo "ERROR: git-credential-manager is not installed!"
    echo
    echo "To continue with Azure DevOps authentication, you need to install git-credential-manager."
    echo
    echo "Installation instructions:"
    echo "  - Visit: https://github.com/git-ecosystem/git-credential-manager/blob/main/docs/install.md"
    echo "  - Or download directly from: https://github.com/git-ecosystem/git-credential-manager/releases"
    echo
    echo "Platform-specific install options:"
    echo "  macOS:"
    echo "    - Homebrew: brew install git-credential-manager"
    echo "    - Download .pkg from releases page"
    echo "  Linux:"
    echo "    - Ubuntu/Debian: Download .deb package from releases page"
    echo "    - Fedora/RHEL: Download .rpm package or build from source"
    echo "    - Arch Linux: yay -S git-credential-manager"
    echo "    - Generic: Download tarball and extract to PATH"
    echo "  Windows:"
    echo "    - Download .exe installer from releases page"
    echo "    - Chocolatey: choco install git-credential-manager"
    echo
    echo "After installation, re-run this script."
    exit 1
else
    echo "git-credential-manager is installed at: $GCM_PATH"
fi

# Configure Azure DevOps authentication
echo "Configuring Azure DevOps authentication..."
git config --local credential.helper "$GCM_PATH"
git config --local credential.azreposcredentialtype oauth
git config --local credential.credentialstore "$CREDENTIAL_STORE"
git config --local credential.https://dev.azure.com.usehttppath true
git config --local credential.azrepos:org/msazure.username "$USERNAME"
git config --local credential.azrepos:org/msazure.azureauthority https://login.microsoftonline.com/72f988bf-86f1-41af-91ab-2d7cd011db47

# Fetch and determine default branch
echo "Fetching repository..."
git fetch origin

# Try to determine the default branch (main or master)
DEFAULT_BRANCH=""
if git ls-remote --heads origin | grep -q "refs/heads/main"; then
    DEFAULT_BRANCH="main"
elif git ls-remote --heads origin | grep -q "refs/heads/master"; then
    DEFAULT_BRANCH="master"
else
    echo "Warning: Could not determine default branch."
    echo "Available branches:"
    git ls-remote --heads origin
    echo "Please manually checkout the desired branch."
    exit 0
fi

echo "Checking out default branch: $DEFAULT_BRANCH"
git checkout "$DEFAULT_BRANCH"

echo
echo "Repository cloned successfully!"
echo "Location: $(pwd)"
echo "Branch: $DEFAULT_BRANCH"
echo "Authentication configured for: $USERNAME"
echo "Credential store: $CREDENTIAL_STORE"
echo
echo "You can now work with your repository. The authentication is configured locally for this repository."