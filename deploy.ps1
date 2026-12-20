# deploy.ps1 - one-shot GitHub Pages deployment for the personal site
# Usage: right-click > Run with PowerShell, or:  pwsh -ExecutionPolicy Bypass -File .\deploy.ps1

$ErrorActionPreference = "Stop"
$env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
$site = "C:\Users\A\Doubao\chats\2026-12-20\new-chat\hongjie-profile"

function Say($msg) { Write-Host "[deploy] $msg" }

Set-Location -LiteralPath $site
Say "Working folder: $site"

# ---------- 1. GitHub authentication ----------
$authed = $false
gh auth status *> $null
if ($LASTEXITCODE -eq 0) { $authed = $true }

if (-not $authed) {
  Say "Not signed in. Opening browser for GitHub sign-in..."
  Say "Enter the one-time code in the browser window, then click Authorize."
  gh auth login --hostname github.com --git-protocol https --web
  if ($LASTEXITCODE -ne 0) { throw "GitHub sign-in did not complete." }
}
Say "Signed in."

# ---------- 2. Identity ----------
$login = (gh api user --jq .login).Trim()
if (-not $login) { throw "Could not read GitHub username." }
Say "GitHub account: $login"

$repoName = "$login.github.io"
$repoFull = "$login/$repoName"
Say "Target repository: $repoFull"

# ---------- 3. Local git repo ----------
if (-not (Test-Path -LiteralPath (Join-Path $site ".git"))) {
  git init -b main | Out-Null
  Say "Initialized local repository."
}
git config user.name $login
git config user.email "$login@users.noreply.github.com"

git add -A
$pending = git status --porcelain
if ($pending) {
  git commit -m "Personal profile site: interior design, fit-out and tendering" | Out-Null
  Say "Committed changes."
} else {
  Say "No changes to commit."
}

# ---------- 4. Create or connect remote ----------
gh repo view $repoFull *> $null
$repoExists = ($LASTEXITCODE -eq 0)

if ($repoExists) {
  Say "Repository already exists on GitHub. Connecting remote..."
  $remotes = git remote
  if ($remotes -notcontains "origin") {
    git remote add origin "https://github.com/$repoFull.git"
  } else {
    git remote set-url origin "https://github.com/$repoFull.git"
  }
  git push -u origin main
} else {
  Say "Creating repository on GitHub and pushing..."
  gh repo create $repoName --public --source . --remote origin --push --description "Hong Jie - interior design, fit-out and tendering in Cairo"
  if ($LASTEXITCODE -ne 0) { throw "Repository creation or push failed." }
}

# ---------- 5. Enable GitHub Pages ----------
Say "Enabling GitHub Pages..."
$pagesExists = $false
gh api "repos/$repoFull/pages" *> $null
if ($LASTEXITCODE -eq 0) { $pagesExists = $true }

if ($pagesExists) {
  gh api -X PUT "repos/$repoFull/pages" -f "source[branch]=main" -f "source[path]=/" *> $null
} else {
  gh api -X POST "repos/$repoFull/pages" -f "source[branch]=main" -f "source[path]=/" *> $null
}

if ($LASTEXITCODE -eq 0) {
  Say "Pages enabled."
} else {
  Say "Pages API returned an error; check Settings > Pages manually."
}

# ---------- 6. Report ----------
$url = "https://$login.github.io/"
Say "Done."
Say "Site: $url"
Say "Repo: https://github.com/$repoFull"
Say "First build usually takes 1-2 minutes."
