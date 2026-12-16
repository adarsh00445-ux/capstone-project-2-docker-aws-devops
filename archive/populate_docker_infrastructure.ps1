# Create local Docker infrastructure for 3-Tier-Project.
# Run from the project root. Existing non-empty files are backed up before replacement.

$ErrorActionPreference = "Stop"

if (-not (Test-Path ".\backend\app.py") -or -not (Test-Path ".\frontend\Dockerfile") -or -not (Test-Path ".\database\init.sql")) {
    throw "Run this script from the 3-Tier-Project root. Expected backend\app.py, frontend\Dockerfile and database\init.sql."
}

function Write-ProjectFile([string]$Path, [string]$Content) {
    $dir = Split-Path $Path -Parent
    if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    if (Test-Path $Path) {
        $item = Get-Item $Path
        if ($item.PSIsContainer) { throw "$Path is a directory, not a file. Stop and inspect it." }
        if ($item.Length -gt 0) {
            $backup = "$Path.bak-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
            Copy-Item $Path $backup
            Write-Host "Backup created: $backup" -ForegroundColor Yellow
        }
    }
    Set-Content -Path $Path -Value $Content -Encoding UTF8
    Write-Host "Written: $Path" -ForegroundColor Green
}

$backendDockerfile = @'
FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

WORKDIR /app

RUN addgroup --system app && adduser --system --ingroup app app

COPY requirements.txt .
RUN python -m pip install --upgrade pip && pip install -r requirements.txt

COPY . .

USER app
EXPOSE 5000

CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "2", "--threads", "4", "--timeout", "60", "app:app"]
'@

$compose = @'
services:
  database:
    image: mysql:8.0
    container_name: vehicle-assistance-db
    restart: unless-stopped
    environment:
      MYSQL_DATABASE: ${DB_NAME}
      MYSQL_USER: ${DB_USER}
      MYSQL_PASSWORD: ${DB_PASSWORD}
      MYSQL_ROOT_PASSWORD: ${MYSQL_ROOT_PASSWORD}
    volumes:
      - mysql_data:/var/lib/mysql
      - ./database/init.sql:/docker-entrypoint-initdb.d/01-init.sql:ro
    networks:
      - vehicle-network
    healthcheck:
      test: ["CMD-SHELL", "mysqladmin ping -h 127.0.0.1 -u root -p$${MYSQL_ROOT_PASSWORD} --silent"]
      interval: 10s
      timeout: 5s
      retries: 12
      start_period: 30s

  backend:
    build:
      context: ./backend
      dockerfile: Dockerfile
    container_name: vehicle-assistance-backend
    restart: unless-stopped
    env_file:
      - .env
    environment:
      DB_HOST: database
      DB_PORT: 3306
      PORT: 5000
      COOKIE_SECURE: "false"
    depends_on:
      database:
        condition: service_healthy
    networks:
      - vehicle-network
    healthcheck:
      test: ["CMD", "python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:5000/api/health', timeout=4)"]
      interval: 15s
      timeout: 5s
      retries: 5
      start_period: 25s

  frontend:
    build:
      context: ./frontend
      dockerfile: Dockerfile
    container_name: vehicle-assistance-frontend
    restart: unless-stopped
    ports:
      - "8080:80"
    depends_on:
      backend:
        condition: service_started
    networks:
      - vehicle-network

volumes:
  mysql_data:

networks:
  vehicle-network:
    driver: bridge
'@

$rootDockerignore = @'
.git
.gitignore
.env
.env.*
!.env.example
**/__pycache__
**/*.py[cod]
**/.pytest_cache
**/.venv
**/venv
**/node_modules
*.db
*.sqlite
*.sqlite3
*.log
'@

$backendDockerignore = @'
.env
.env.*
!.env.example
__pycache__
*.py[cod]
.venv
venv
*.db
*.sqlite
*.sqlite3
.pytest_cache
.git
'@

$envExample = @'
# Copy to .env and replace the values before using outside local development.
SECRET_KEY=replace-with-a-long-random-secret
DB_HOST=database
DB_PORT=3306
DB_NAME=vehicle_assistance
DB_USER=vehicle_user
DB_PASSWORD=replace-with-a-strong-database-password
MYSQL_ROOT_PASSWORD=replace-with-a-different-strong-root-password

SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_EMAIL=
SMTP_FROM_EMAIL=
SMTP_PASSWORD=

GEMINI_API_KEY=
'@

Write-ProjectFile ".\backend\Dockerfile" $backendDockerfile
Write-ProjectFile ".\docker-compose.yaml" $compose
Write-ProjectFile ".\.dockerignore" $rootDockerignore
Write-ProjectFile ".\backend\.dockerignore" $backendDockerignore
Write-ProjectFile ".\.env.example" $envExample

if (-not (Test-Path ".\.env")) {
    $secretBytes = New-Object byte[] 48
    [System.Security.Cryptography.RandomNumberGenerator]::Fill($secretBytes)
    $secret = [Convert]::ToBase64String($secretBytes).Replace("+","").Replace("/","").Replace("=","")
    $dbBytes = New-Object byte[] 32
    [System.Security.Cryptography.RandomNumberGenerator]::Fill($dbBytes)
    $dbPassword = [Convert]::ToBase64String($dbBytes).Replace("+","").Replace("/","").Replace("=","")
    $rootBytes = New-Object byte[] 32
    [System.Security.Cryptography.RandomNumberGenerator]::Fill($rootBytes)
    $rootPassword = [Convert]::ToBase64String($rootBytes).Replace("+","").Replace("/","").Replace("=","")
    $envContent = @"
SECRET_KEY=$secret
DB_HOST=database
DB_PORT=3306
DB_NAME=vehicle_assistance
DB_USER=vehicle_user
DB_PASSWORD=$dbPassword
MYSQL_ROOT_PASSWORD=$rootPassword
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_EMAIL=
SMTP_FROM_EMAIL=
SMTP_PASSWORD=
GEMINI_API_KEY=
"@
    Set-Content -Path ".\.env" -Value $envContent -Encoding UTF8
    Write-Host "Created .env with generated local credentials. Keep it private; do not commit it." -ForegroundColor Green
} else {
    Write-Host ".env already exists; left unchanged." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Docker infrastructure files are in place." -ForegroundColor Green
Write-Host "Do NOT run docker compose yet: first validate the Python module/API contracts and the MySQL schema." -ForegroundColor Yellow
