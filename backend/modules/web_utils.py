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
