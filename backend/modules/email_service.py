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
