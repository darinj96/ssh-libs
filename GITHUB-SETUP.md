# GitHub Setup Instructions

This repository is already initialized as a git repository and ready to be pushed to GitHub.

## Quick Setup

### Option 1: Create Repository on GitHub First (Recommended)

1. **Create the repository on GitHub:**
   - Go to: https://github.com/new
   - Repository name: `ssh-libs`
   - Description: "NMSSH builder repository for SPM binaryTarget consumption"
   - Choose Public or Private
   - **Do NOT** initialize with README, .gitignore, or license (we already have these)
   - Click "Create repository"

2. **Connect your local repository:**
   ```bash
   cd /Users/darinjones/Documents/Development/Mac/SSHFramework/ssh-libs
   git remote add origin https://github.com/darinj96/ssh-libs.git
   git branch -M main
   git push -u origin main
   ```

### Option 2: Use GitHub CLI (if installed)

```bash
cd /Users/darinjones/Documents/Development/Mac/SSHFramework/ssh-libs
gh repo create ssh-libs --public --source=. --remote=origin --push
```

## Verify Connection

Check that the remote is set correctly:

```bash
git remote -v
```

Should show:
```
origin  https://github.com/darinj96/ssh-libs.git (fetch)
origin  https://github.com/darinj96/ssh-libs.git (push)
```

## Next Steps

Once the repository is on GitHub:

1. **Build the framework:**
   ```bash
   ./scripts/build.sh
   ```

2. **Create your first release:**
   ```bash
   git tag v1.0.0-ssh
   git push origin v1.0.0-ssh
   ```

3. **Upload the zip file:**
   - Go to: https://github.com/darinj96/ssh-libs/releases/new
   - Select tag: `v1.0.0-ssh`
   - Upload: `dist/NMSSH.xcframework.zip`
   - Publish release

4. **Use in your app:**
   - Copy the snippet from `SPM-Package-Snippet.swift`
   - Replace `TAG` and `CHECKSUM_NMSSH` in your app's `Package.swift`
   - The URL is already configured for your GitHub account

## Authentication

If you encounter authentication issues when pushing:

### Using HTTPS (recommended for most users)
- GitHub will prompt for credentials
- Use a Personal Access Token (not your password)
- Create one at: https://github.com/settings/tokens
- Required scopes: `repo` (full control of private repositories)

### Using SSH
If you prefer SSH:

1. **Change remote URL:**
   ```bash
   git remote set-url origin git@github.com:darinj96/ssh-libs.git
   ```

2. **Ensure SSH key is set up:**
   - Check: `ssh -T git@github.com`
   - If not set up, follow: https://docs.github.com/en/authentication/connecting-to-github-with-ssh

## Current Status

✅ Git repository initialized  
✅ Initial commit created  
✅ All files committed  
✅ Ready to push to GitHub  

Just run the commands in "Option 1" above to connect to GitHub!

