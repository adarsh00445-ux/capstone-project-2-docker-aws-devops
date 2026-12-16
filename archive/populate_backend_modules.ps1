$ErrorActionPreference = 'Stop'
$Root = (Get-Location).Path
$Backend = Join-Path $Root 'backend'
if (-not (Test-Path $Backend)) { throw 'Run this script from the 3-Tier-Project root folder.' }

$Path = Join-Path $Root 'backend\modules\admin.py'
$Directory = Split-Path $Path -Parent
New-Item -ItemType Directory -Force -Path $Directory | Out-Null
@'
from werkzeug.security import check_password_hash
from database import get_connection


def check_admin_login(username, password):
    conn = get_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("SELECT * FROM admin WHERE username = %s", (username,))
            admin = cursor.fetchone()
        if admin and check_password_hash(admin["password"], password):
            return admin
        return None
    finally:
        conn.close()


def get_admin_stats():
    conn = get_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("SELECT COUNT(*) AS total FROM users")
            total_users = cursor.fetchone()["total"]
            cursor.execute("SELECT COUNT(*) AS total FROM staff")
            total_staff = cursor.fetchone()["total"]
            cursor.execute("SELECT COUNT(*) AS total FROM bookings")
            total_bookings = cursor.fetchone()["total"]
            cursor.execute("SELECT COUNT(*) AS total FROM bookings WHERE status = 'completed' AND DATE(completed_at) = CURDATE()")
            today_services = cursor.fetchone()["total"]
            cursor.execute("SELECT COUNT(*) AS total FROM bookings WHERE status = 'completed'")
            completed = cursor.fetchone()["total"]
            cursor.execute("SELECT COUNT(*) AS total FROM bookings WHERE status = 'pending'")
            pending = cursor.fetchone()["total"]
            cursor.execute("SELECT COUNT(*) AS total FROM bookings WHERE status = 'accepted'")
            in_progress = cursor.fetchone()["total"]
        return {
            "total_users": total_users, "total_staff": total_staff,
            "total_bookings": total_bookings, "completed_bookings": completed,
            "pending_bookings": pending, "today_services": today_services,
            "total_services": completed, "pending_services": pending,
            "in_progress": in_progress
        }
    finally:
        conn.close()
'@ | Set-Content -Path $Path -Encoding UTF8
Write-Host 'Created: backend\modules\admin.py' -ForegroundColor Green

$Path = Join-Path $Root 'backend\modules\bookings.py'
$Directory = Split-Path $Path -Parent
New-Item -ItemType Directory -Force -Path $Directory | Out-Null
@'
from database import get_connection


def create_booking(user_id, address, registered_phone, alternate_phone=None,
                   problem_type="", description="", latitude=None, longitude=None):
    conn = get_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("""INSERT INTO bookings
                (user_id, address, registered_phone, alternate_phone, problem_type,
                 problem_description, status, latitude, longitude)
                VALUES (%s, %s, %s, %s, %s, %s, 'pending', %s, %s)""",
                (user_id, address, registered_phone, alternate_phone, problem_type,
                 description, latitude, longitude))
            booking_id = cursor.lastrowid
        conn.commit()
        return booking_id
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def get_user_bookings(user_id):
    conn = get_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("""SELECT b.*, u.name AS user_name, u.phone AS user_phone,
                u.email AS user_email, s.name AS mechanic_name, s.phone AS mechanic_phone,
                s.specialization AS mechanic_specialization
                FROM bookings b LEFT JOIN users u ON b.user_id=u.id
                LEFT JOIN staff s ON b.staff_id=s.id WHERE b.user_id=%s
                ORDER BY b.created_at DESC""", (user_id,))
            return cursor.fetchall()
    finally:
        conn.close()


def get_pending_bookings():
    conn = get_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("""SELECT b.*, u.name AS user_name, u.phone AS user_phone,
                u.email AS user_email FROM bookings b JOIN users u ON b.user_id=u.id
                WHERE b.status='pending' ORDER BY b.created_at DESC""")
            return cursor.fetchall()
    finally:
        conn.close()


def get_booking_by_id(booking_id):
    conn = get_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("""SELECT b.*, u.name AS user_name, u.phone AS user_phone,
                u.email AS user_email FROM bookings b JOIN users u ON b.user_id=u.id
                WHERE b.id=%s""", (booking_id,))
            return cursor.fetchone()
    finally:
        conn.close()


def accept_booking(booking_id, staff_id):
    conn = get_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("""UPDATE bookings SET status='accepted', staff_id=%s,
                assigned_staff_name=(SELECT name FROM staff WHERE id=%s), accepted_at=NOW()
                WHERE id=%s AND status='pending'""", (staff_id, staff_id, booking_id))
            changed = cursor.rowcount > 0
        conn.commit()
        return changed
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def cancel_booking(booking_id):
    conn = get_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("UPDATE bookings SET status='cancelled', staff_id=NULL WHERE id=%s AND status IN ('pending','accepted')", (booking_id,))
            changed = cursor.rowcount > 0
        conn.commit()
        return changed
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def reset_booking_to_pending(booking_id):
    conn = get_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("UPDATE bookings SET status='pending', staff_id=NULL, completion_otp=NULL WHERE id=%s AND status='accepted'", (booking_id,))
            changed = cursor.rowcount > 0
        conn.commit()
        return changed
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def set_completion_otp(booking_id, otp):
    conn = get_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("UPDATE bookings SET completion_otp=%s WHERE id=%s AND status='accepted'", (otp, booking_id))
            changed = cursor.rowcount > 0
        conn.commit()
        return changed
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def complete_booking(booking_id, otp):
    conn = get_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("SELECT id FROM bookings WHERE id=%s AND completion_otp=%s AND status='accepted'", (booking_id, otp))
            found = cursor.fetchone()
            if not found:
                return False
            cursor.execute("UPDATE bookings SET status='completed', completed_at=NOW(), completion_otp=NULL WHERE id=%s", (booking_id,))
            changed = cursor.rowcount > 0
        conn.commit()
        return changed
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def get_all_bookings():
    conn = get_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("""SELECT b.*, u.name AS user_name, u.phone AS user_phone,
                u.email AS user_email, s.name AS mechanic_name, s.phone AS mechanic_phone,
                s.specialization AS mechanic_specialization,
                COALESCE(s.name,b.assigned_staff_name,
                    CASE WHEN b.staff_id IS NOT NULL THEN 'Deleted Staff' ELSE 'Unassigned' END)
                    AS staff_display_name
                FROM bookings b JOIN users u ON b.user_id=u.id
                LEFT JOIN staff s ON b.staff_id=s.id ORDER BY b.created_at DESC""")
            return cursor.fetchall()
    finally:
        conn.close()


def cancel_user_booking(booking_id, user_id):
    conn = get_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("UPDATE bookings SET status='cancelled' WHERE id=%s AND user_id=%s AND status IN ('pending','accepted')", (booking_id, user_id))
            changed = cursor.rowcount > 0
        conn.commit()
        return changed
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def get_service_history():
    conn = get_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("""SELECT b.*, u.name AS user_name, u.phone AS user_phone,
                s.name AS staff_name, s.phone AS staff_phone,
                COALESCE(s.name,b.assigned_staff_name,
                    CASE WHEN b.staff_id IS NOT NULL THEN 'Deleted Staff' ELSE 'Unassigned' END)
                    AS staff_display_name
                FROM bookings b JOIN users u ON b.user_id=u.id
                LEFT JOIN staff s ON b.staff_id=s.id WHERE b.status='completed'
                ORDER BY b.completed_at DESC""")
            return cursor.fetchall()
    finally:
        conn.close()
'@ | Set-Content -Path $Path -Encoding UTF8
Write-Host 'Created: backend\modules\bookings.py' -ForegroundColor Green

$Path = Join-Path $Root 'backend\modules\validators.py'
$Directory = Split-Path $Path -Parent
New-Item -ItemType Directory -Force -Path $Directory | Out-Null
@'
import re


def validate_phone(phone):
    phone = str(phone or "").replace(" ", "").replace("-", "").replace("+", "")
    if phone.startswith("91") and len(phone) > 10:
        phone = phone[2:]
    return (True, phone) if len(phone) == 10 and phone.isdigit() else (False, None)


def validate_email(email):
    return bool(re.match(r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$", str(email or "")))


def validate_password(password):
    return isinstance(password, str) and len(password) >= 6
'@ | Set-Content -Path $Path -Encoding UTF8
Write-Host 'Created: backend\modules\validators.py' -ForegroundColor Green

$Path = Join-Path $Root 'backend\modules\ai_service.py'
$Directory = Split-Path $Path -Parent
New-Item -ItemType Directory -Force -Path $Directory | Out-Null
@'
from google import genai
from config import GEMINI_API_KEY
from database import get_connection

SYSTEM_PROMPT = """You are a vehicle breakdown assistance AI chatbot.
Only answer vehicle-related questions. Give brief initial safety advice, avoid detailed
repair instructions, and recommend booking a professional mechanic for actual repairs.
If the situation is unsafe, advise the user to stop driving and seek professional help.
Keep responses to 2-3 sentences. Politely refuse unrelated questions."""


def get_ai_response(user_message):
    if not GEMINI_API_KEY:
        return "The vehicle assistant is temporarily unavailable. Please book a mechanic if you need roadside assistance."
    try:
        client = genai.Client(api_key=GEMINI_API_KEY)
        response = client.models.generate_content(
            model="gemini-2.5-flash",
            contents=f"{SYSTEM_PROMPT}\n\nUser: {user_message}"
        )
        return response.text or "I couldn't generate a response. Please try again or book a mechanic."
    except Exception as exc:
        print(f"AI service error: {exc}")
        return "I'm having trouble connecting right now. If your vehicle is unsafe to drive, stop in a safe place and book a mechanic."


def save_chat(user_id, user_message, ai_response):
    conn = get_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("INSERT INTO chat_history (user_id,user_message,ai_response) VALUES (%s,%s,%s)", (user_id, user_message, ai_response))
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def get_chat_history(user_id, limit=20):
    limit = max(1, min(int(limit), 100))
    conn = get_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute(f"SELECT * FROM chat_history WHERE user_id=%s ORDER BY created_at DESC LIMIT {limit}", (user_id,))
            rows = cursor.fetchall()
        return list(reversed(rows))
    finally:
        conn.close()
'@ | Set-Content -Path $Path -Encoding UTF8
Write-Host 'Created: backend\modules\ai_service.py' -ForegroundColor Green

$Path = Join-Path $Root 'backend\modules\email_service.py'
$Directory = Split-Path $Path -Parent
New-Item -ItemType Directory -Force -Path $Directory | Out-Null
@'
import random
import smtplib
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart
from config import SMTP_HOST, SMTP_PORT, SMTP_EMAIL, SMTP_PASSWORD, SMTP_FROM_EMAIL
from database import get_connection


def generate_otp():
    return f"{random.SystemRandom().randint(0, 999999):06d}"


def save_otp(email, otp, purpose="registration"):
    # Original schema stores email and OTP only; purpose is retained for API compatibility.
    conn = get_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("DELETE FROM otp_verify WHERE email=%s", (email,))
            cursor.execute("INSERT INTO otp_verify (email,otp) VALUES (%s,%s)", (email, otp))
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def verify_otp(email, otp):
    conn = get_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("SELECT id FROM otp_verify WHERE email=%s AND otp=%s", (email, otp))
            row = cursor.fetchone()
            if row:
                cursor.execute("DELETE FROM otp_verify WHERE email=%s", (email,))
        if row:
            conn.commit()
        return row is not None
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def _send_html_email(to_email, subject, body):
    if not all([SMTP_HOST, SMTP_PORT, SMTP_EMAIL, SMTP_PASSWORD, SMTP_FROM_EMAIL]):
        print("Email configuration is incomplete; message was not sent.")
        return False
    msg = MIMEMultipart()
    msg["From"] = f"Vehicle Assistance <{SMTP_FROM_EMAIL}>"
    msg["To"] = to_email
    msg["Subject"] = subject
    msg.attach(MIMEText(body, "html"))
    try:
        with smtplib.SMTP(SMTP_HOST, SMTP_PORT, timeout=20) as server:
            server.starttls()
            server.login(SMTP_EMAIL, SMTP_PASSWORD)
            server.send_message(msg)
        return True
    except Exception as exc:
        print(f"Email delivery error: {exc}")
        return False


def send_otp(to_email, otp, purpose="Registration"):
    body = f"<h2>Vehicle Assistance</h2><p>Your OTP for {purpose} is:</p><h1>{otp}</h1><p>It is valid for 10 minutes.</p>"
    return _send_html_email(to_email, f"Vehicle Assistance - OTP for {purpose}", body)


def send_completion_otp(to_email, otp, mechanic_name):
    body = f"<h2>Service completion verification</h2><p>Mechanic {mechanic_name} marked your service complete.</p><p>Share this OTP only after confirming the work is complete:</p><h1>{otp}</h1>"
    return _send_html_email(to_email, "Service Completion OTP - Vehicle Assistance", body)


def send_booking_info_to_mechanic(mechanic_email, user_name, user_email, user_phone,
                                  alternate_phone, problem_type, address, booking_id):
    alt = f"<p>Alternate phone: {alternate_phone}</p>" if alternate_phone else ""
    body = f"<h2>New booking assigned</h2><p>Booking: #{booking_id}</p><p>Customer: {user_name}</p><p>Email: {user_email}</p><p>Phone: {user_phone}</p>{alt}<p>Problem: {problem_type}</p><p>Address: {address}</p>"
    return _send_html_email(mechanic_email, f"New Booking Assigned - #{booking_id}", body)
'@ | Set-Content -Path $Path -Encoding UTF8
Write-Host 'Created: backend\modules\email_service.py' -ForegroundColor Green

$Path = Join-Path $Root 'backend\modules\web_utils.py'
$Directory = Split-Path $Path -Parent
New-Item -ItemType Directory -Force -Path $Directory | Out-Null
@'
from functools import wraps
import secrets
from flask import jsonify, request, session
from database import get_connection


def add_map_links(bookings):
    result = []
    for row in bookings:
        booking = dict(row)
        lat, lon = booking.get("latitude"), booking.get("longitude")
        booking["map_url"] = f"https://maps.google.com/?q={lat},{lon}" if lat is not None and lon is not None else None
        result.append(booking)
    return result


def generate_csrf_token():
    if "csrf_token" not in session:
        session["csrf_token"] = secrets.token_hex(32)
    return session["csrf_token"]


def verify_csrf_token():
    token = session.get("csrf_token")
    supplied = request.headers.get("X-CSRF-Token") or (request.get_json(silent=True) or {}).get("csrf_token")
    return bool(token and supplied and secrets.compare_digest(token, str(supplied)))


def _require_role(role):
    def decorator(func):
        @wraps(func)
        def wrapper(*args, **kwargs):
            if not session.get(f"{role}_id"):
                return jsonify({"error": "Authentication required"}), 401
            if role == "staff":
                conn = get_connection()
                try:
                    with conn.cursor() as cursor:
                        cursor.execute("SELECT id FROM staff WHERE id=%s", (session["staff_id"],))
                        exists = cursor.fetchone() is not None
                finally:
                    conn.close()
                if not exists:
                    session.clear()
                    return jsonify({"error": "Staff account no longer exists"}), 401
            return func(*args, **kwargs)
        return wrapper
    return decorator


user_required = _require_role("user")
staff_required = _require_role("staff")
admin_required = _require_role("admin")
'@ | Set-Content -Path $Path -Encoding UTF8
Write-Host 'Created: backend\modules\web_utils.py' -ForegroundColor Green

Write-Host ''
Write-Host 'Support modules populated. Existing users.py, staff.py, config.py, database.py and init.sql were not overwritten.' -ForegroundColor Cyan
Write-Host 'Do not run the app yet; API route files and schema verification are still pending.' -ForegroundColor Yellow