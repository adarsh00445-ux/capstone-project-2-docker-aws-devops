$ErrorActionPreference = "Stop"

$projectRoot = Get-Location
$staffPath = Join-Path $projectRoot "backend\modules\staff.py"
$sqlPath = Join-Path $projectRoot "database\init.sql"

if (-not (Test-Path (Join-Path $projectRoot "backend\database.py"))) {
    throw "Run this script from your 3-Tier-Project root folder. I cannot find backend\database.py."
}
if (-not (Test-Path (Split-Path $staffPath))) {
    throw "Missing folder: backend\modules"
}
if (-not (Test-Path (Split-Path $sqlPath))) {
    throw "Missing folder: database"
}

$staffCode = @'
from werkzeug.security import generate_password_hash, check_password_hash
from database import get_connection


def create_staff(name, phone, email, password, specialization="General"):
    conn = None
    try:
        conn = get_connection()
        hashed_password = generate_password_hash(password)
        with conn.cursor() as cursor:
            cursor.execute(
                """INSERT INTO staff (name, phone, email, password, specialization)
                   VALUES (%s, %s, %s, %s, %s)""",
                (name, phone, email, hashed_password, specialization)
            )
            staff_id = cursor.lastrowid
        conn.commit()
        return staff_id
    except Exception as error:
        if conn:
            conn.rollback()
        print(f"Error creating staff: {error}")
        raise
    finally:
        if conn:
            conn.close()


def check_staff_login(email_or_phone, password):
    conn = None
    try:
        conn = get_connection()
        with conn.cursor() as cursor:
            cursor.execute(
                "SELECT * FROM staff WHERE email = %s OR phone = %s",
                (email_or_phone, email_or_phone)
            )
            staff = cursor.fetchone()
        if staff and check_password_hash(staff["password"], password):
            return staff
        return None
    except Exception as error:
        print(f"Error during staff login: {error}")
        return None
    finally:
        if conn:
            conn.close()


def check_staff_exists(email, phone):
    conn = None
    try:
        conn = get_connection()
        with conn.cursor() as cursor:
            cursor.execute(
                "SELECT id FROM staff WHERE email = %s OR phone = %s",
                (email, phone)
            )
            return cursor.fetchone() is not None
    except Exception as error:
        print(f"Error checking staff existence: {error}")
        return False
    finally:
        if conn:
            conn.close()


def get_staff_by_id(staff_id):
    conn = None
    try:
        conn = get_connection()
        with conn.cursor() as cursor:
            cursor.execute("SELECT * FROM staff WHERE id = %s", (staff_id,))
            return cursor.fetchone()
    except Exception as error:
        print(f"Error fetching staff: {error}")
        return None
    finally:
        if conn:
            conn.close()


def get_all_staff():
    conn = None
    try:
        conn = get_connection()
        with conn.cursor() as cursor:
            cursor.execute("""
                SELECT s.*,
                       (SELECT COUNT(*) FROM bookings b
                        WHERE b.staff_id = s.id AND b.status = 'completed') AS jobs_completed
                FROM staff s
                ORDER BY s.created_at DESC
            """)
            return cursor.fetchall()
    except Exception as error:
        print(f"Error fetching staff list: {error}")
        return []
    finally:
        if conn:
            conn.close()


def delete_staff(staff_id):
    conn = None
    try:
        conn = get_connection()
        with conn.cursor() as cursor:
            cursor.execute("SELECT name FROM staff WHERE id = %s", (staff_id,))
            staff_row = cursor.fetchone()
            if not staff_row:
                return False

            staff_name = staff_row["name"]
            cursor.execute("""
                SELECT COUNT(*) AS linked_jobs
                FROM bookings
                WHERE staff_id = %s AND LOWER(status) IN ('accepted', 'completed')
            """, (staff_id,))
            linked_jobs = cursor.fetchone()["linked_jobs"]
            if linked_jobs > 0:
                return False

            cursor.execute("""
                UPDATE bookings
                SET assigned_staff_name = %s
                WHERE staff_id = %s
                  AND (assigned_staff_name IS NULL OR assigned_staff_name = '')
            """, (staff_name, staff_id))
            cursor.execute("DELETE FROM staff WHERE id = %s", (staff_id,))
            deleted = cursor.rowcount > 0
        conn.commit()
        return deleted
    except Exception as error:
        if conn:
            conn.rollback()
        print(f"Error deleting staff: {error}")
        raise
    finally:
        if conn:
            conn.close()


def get_staff_stats(staff_id):
    conn = None
    try:
        conn = get_connection()
        stats = {}
        queries = {
            "total": "SELECT COUNT(*) AS value FROM bookings WHERE staff_id = %s",
            "accepted": "SELECT COUNT(*) AS value FROM bookings WHERE staff_id = %s AND LOWER(status) = 'accepted'",
            "completed": "SELECT COUNT(*) AS value FROM bookings WHERE staff_id = %s AND LOWER(status) = 'completed'",
            "today": "SELECT COUNT(*) AS value FROM bookings WHERE staff_id = %s AND LOWER(status) = 'completed' AND DATE(completed_at) = CURDATE()",
            "week": "SELECT COUNT(*) AS value FROM bookings WHERE staff_id = %s AND LOWER(status) = 'completed' AND YEARWEEK(completed_at, 1) = YEARWEEK(CURDATE(), 1)"
        }
        with conn.cursor() as cursor:
            for key, query in queries.items():
                cursor.execute(query, (staff_id,))
                stats[key] = cursor.fetchone()["value"]
        stats["pending"] = stats["accepted"]
        return stats
    except Exception as error:
        print(f"Error fetching staff statistics: {error}")
        raise
    finally:
        if conn:
            conn.close()


def get_staff_jobs(staff_id):
    conn = None
    try:
        conn = get_connection()
        with conn.cursor() as cursor:
            cursor.execute("""
                SELECT b.*, u.name AS user_name,
                       u.phone AS user_phone, u.email AS user_email
                FROM bookings b
                JOIN users u ON b.user_id = u.id
                WHERE b.staff_id = %s
                ORDER BY b.created_at DESC
            """, (staff_id,))
            return cursor.fetchall()
    except Exception as error:
        print(f"Error fetching staff jobs: {error}")
        return []
    finally:
        if conn:
            conn.close()
'@

$schema = @'
-- Vehicle Assistance System: MySQL 8 schema
-- Preserves the six tables and relationships from the original application.
-- No sample users, default admin, or hardcoded credentials are inserted.

CREATE TABLE IF NOT EXISTS users (
    id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    phone VARCHAR(15) NOT NULL UNIQUE,
    email VARCHAR(100) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    KEY idx_users_email (email),
    KEY idx_users_phone (phone)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS staff (
    id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    phone VARCHAR(15) NOT NULL UNIQUE,
    email VARCHAR(100) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    specialization VARCHAR(100) DEFAULT 'General',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    KEY idx_staff_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS admin (
    id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS bookings (
    id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    address TEXT NOT NULL,
    registered_phone VARCHAR(15) NOT NULL,
    alternate_phone VARCHAR(15) DEFAULT NULL,
    problem_type VARCHAR(50) NOT NULL,
    problem_description TEXT,
    status ENUM('pending', 'accepted', 'completed', 'cancelled') DEFAULT 'pending',
    staff_id INT DEFAULT NULL,
    assigned_staff_name VARCHAR(100) DEFAULT NULL,
    completion_otp VARCHAR(6) DEFAULT NULL,
    latitude DECIMAL(10,8) DEFAULT NULL,
    longitude DECIMAL(11,8) DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    accepted_at TIMESTAMP NULL DEFAULT NULL,
    completed_at TIMESTAMP NULL DEFAULT NULL,
    CONSTRAINT fk_bookings_user FOREIGN KEY (user_id)
        REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_bookings_staff FOREIGN KEY (staff_id)
        REFERENCES staff(id) ON DELETE SET NULL,
    KEY idx_bookings_user_id (user_id),
    KEY idx_bookings_staff_id (staff_id),
    KEY idx_bookings_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS otp_verify (
    id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    email VARCHAR(100) NOT NULL,
    otp VARCHAR(6) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    KEY idx_otp_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS chat_history (
    id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    user_message TEXT NOT NULL,
    ai_response TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_chat_user FOREIGN KEY (user_id)
        REFERENCES users(id) ON DELETE CASCADE,
    KEY idx_chat_user_id (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
'@

# Write only the two files the user reported as empty.
Set-Content -LiteralPath $staffPath -Value $staffCode -Encoding UTF8
Set-Content -LiteralPath $sqlPath -Value $schema -Encoding UTF8

Write-Host "Completed. Populated:" -ForegroundColor Green
Write-Host " - backend\modules\staff.py"
Write-Host " - database\init.sql"
Write-Host "No other files were changed."
