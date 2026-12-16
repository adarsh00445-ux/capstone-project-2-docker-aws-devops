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
