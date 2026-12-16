# Populate the three API route files and backend/app.py
# Run this script from the 3-Tier-Project root folder.

$ErrorActionPreference = "Stop"

$required = @(
    "backend",
    "backend\routes",
    "backend\modules",
    "backend\app.py",
    "backend\config.py",
    "backend\database.py",
    "backend\modules\users.py",
    "backend\modules\staff.py",
    "backend\modules\admin.py",
    "backend\modules\bookings.py",
    "backend\modules\email_service.py",
    "backend\modules\ai_service.py",
    "backend\modules\validators.py"
)

foreach ($item in $required) {
    if (-not (Test-Path $item)) {
        throw "Missing expected project path: $item. Run this script from the 3-Tier-Project root."
    }
}

$files = @{
"backend\routes\user_routes.py" = @'
import secrets
from flask import Blueprint, request, jsonify, session
from modules.users import create_user, check_user_login, check_user_exists, get_user_by_id
from modules.bookings import create_booking, get_user_bookings, cancel_user_booking
from modules.email_service import generate_otp, save_otp, verify_otp, send_otp
from modules.validators import validate_phone, validate_email, validate_password
from modules.ai_service import get_ai_response, save_chat, get_chat_history

user_bp = Blueprint("user_api", __name__, url_prefix="/api/user")

def _payload():
    return request.get_json(silent=True) or request.form.to_dict()

@user_bp.get("/me")
def me():
    if "user_id" not in session:
        return jsonify(error="Authentication required"), 401
    return jsonify(user={
        "id": session["user_id"],
        "name": session.get("user_name"),
        "email": session.get("user_email"),
        "phone": session.get("user_phone")
    })

@user_bp.post("/register")
def register():
    data = _payload()
    name = str(data.get("name", "")).strip()
    phone = str(data.get("phone", "")).strip()
    email = str(data.get("email", "")).strip().lower()
    password = str(data.get("password", ""))
    confirm = str(data.get("confirm_password", ""))

    valid_phone, clean_phone = validate_phone(phone)
    if not name or not valid_phone or not validate_email(email):
        return jsonify(error="Enter a valid name, 10-digit phone number and email."), 400
    if not validate_password(password):
        return jsonify(error="Password must be at least 6 characters."), 400
    if password != confirm:
        return jsonify(error="Passwords do not match."), 400

    full_phone = "+91" + clean_phone
    if check_user_exists(email, full_phone):
        return jsonify(error="Email or phone is already registered."), 409

    session["temp_user"] = {
        "name": name, "phone": full_phone, "email": email, "password": password
    }
    otp = generate_otp()
    save_otp(email, otp, "registration")
    if not send_otp(email, otp, "Registration"):
        session.pop("temp_user", None)
        return jsonify(error="Could not send verification email."), 502
    return jsonify(message="OTP sent. Verify your email to finish registration."), 200

@user_bp.post("/verify-otp")
def verify_registration_otp():
    data = _payload()
    otp = str(data.get("otp", "")).strip()
    pending = session.get("temp_user")
    if not pending:
        return jsonify(error="No pending registration. Register again."), 400
    if not verify_otp(pending["email"], otp):
        return jsonify(error="Invalid or expired OTP."), 400
    user_id = create_user(
        pending["name"], pending["phone"], pending["email"], pending["password"]
    )
    session.pop("temp_user", None)
    return jsonify(message="Registration successful.", user_id=user_id), 201

@user_bp.post("/resend-otp")
def resend_registration_otp():
    pending = session.get("temp_user")
    if not pending:
        return jsonify(error="No pending registration."), 400
    otp = generate_otp()
    save_otp(pending["email"], otp, "registration")
    if not send_otp(pending["email"], otp, "Registration"):
        return jsonify(error="Could not send OTP."), 502
    return jsonify(message="A new OTP has been sent.")

@user_bp.post("/login")
def login():
    data = _payload()
    identity = str(data.get("email_or_phone", data.get("email", ""))).strip()
    password = str(data.get("password", ""))
    if identity.isdigit() and len(identity) == 10:
        identity = "+91" + identity
    user = check_user_login(identity, password)
    if not user:
        return jsonify(error="Invalid email/phone or password."), 401
    session.clear()
    session["user_id"] = user["id"]
    session["user_name"] = user["name"]
    session["user_email"] = user["email"]
    session["user_phone"] = user["phone"]
    return jsonify(message="Login successful.", user={
        "id": user["id"], "name": user["name"],
        "email": user["email"], "phone": user["phone"]
    })

@user_bp.post("/logout")
def logout():
    session.clear()
    return jsonify(message="Logged out.")

@user_bp.get("/dashboard")
def dashboard():
    if "user_id" not in session:
        return jsonify(error="Authentication required"), 401
    bookings = get_user_bookings(session["user_id"])
    return jsonify(name=session.get("user_name", "User"), bookings=bookings[:5])

@user_bp.route("/bookings", methods=["GET", "POST"])
def bookings():
    if "user_id" not in session:
        return jsonify(error="Authentication required"), 401
    if request.method == "GET":
        return jsonify(bookings=get_user_bookings(session["user_id"]))
    data = _payload()
    address = str(data.get("address", "")).strip()
    problem_type = str(data.get("problem_type", "")).strip()
    if not address or not problem_type:
        return jsonify(error="Address and problem type are required."), 400
    try:
        latitude = float(data["latitude"]) if data.get("latitude") not in (None, "") else None
        longitude = float(data["longitude"]) if data.get("longitude") not in (None, "") else None
    except (TypeError, ValueError):
        return jsonify(error="Invalid latitude or longitude."), 400
    booking_id = create_booking(
        user_id=session["user_id"],
        address=address,
        registered_phone=session.get("user_phone", ""),
        alternate_phone=str(data.get("alternate_phone", "")).strip() or None,
        problem_type=problem_type,
        description=str(data.get("description", "")).strip(),
        latitude=latitude,
        longitude=longitude
    )
    if not booking_id:
        return jsonify(error="Booking could not be created."), 500
    return jsonify(message="Booking created.", booking_id=booking_id), 201

@user_bp.post("/bookings/<int:booking_id>/cancel")
def cancel_booking(booking_id):
    if "user_id" not in session:
        return jsonify(error="Authentication required"), 401
    if not cancel_user_booking(booking_id, session["user_id"]):
        return jsonify(error="This booking cannot be cancelled."), 409
    return jsonify(message="Booking cancelled.")

@user_bp.get("/chat/history")
def chat_history():
    if "user_id" not in session:
        return jsonify(error="Authentication required"), 401
    return jsonify(messages=get_chat_history(session["user_id"]))

@user_bp.post("/chat")
def chat():
    if "user_id" not in session:
        return jsonify(error="Authentication required"), 401
    data = _payload()
    message = str(data.get("message", "")).strip()
    if not message:
        return jsonify(error="Message is required."), 400
    answer = get_ai_response(message)
    save_chat(session["user_id"], message, answer)
    return jsonify(message=message, response=answer)
'@

"backend\routes\staff_routes.py" = @'
from flask import Blueprint, request, jsonify, session
from modules.staff import check_staff_login, get_staff_stats, get_staff_jobs
from modules.bookings import (
    get_pending_bookings, accept_booking, get_booking_by_id,
    set_completion_otp, complete_booking, reset_booking_to_pending
)
from modules.email_service import generate_otp, send_completion_otp, send_booking_info_to_mechanic

staff_bp = Blueprint("staff_api", __name__, url_prefix="/api/staff")

def _payload():
    return request.get_json(silent=True) or request.form.to_dict()

def _staff_required():
    return "staff_id" in session

@staff_bp.post("/login")
def login():
    data = _payload()
    identity = str(data.get("email_or_phone", data.get("email", ""))).strip()
    password = str(data.get("password", ""))
    if identity.isdigit() and len(identity) == 10:
        identity = "+91" + identity
    staff = check_staff_login(identity, password)
    if not staff:
        return jsonify(error="Invalid credentials."), 401
    session.clear()
    session["staff_id"] = staff["id"]
    session["staff_name"] = staff["name"]
    session["staff_email"] = staff["email"]
    return jsonify(message="Login successful.", staff={
        "id": staff["id"], "name": staff["name"], "email": staff["email"]
    })

@staff_bp.post("/logout")
def logout():
    if not _staff_required():
        return jsonify(error="Authentication required"), 401
    session.clear()
    return jsonify(message="Logged out.")

@staff_bp.get("/me")
def me():
    if not _staff_required():
        return jsonify(error="Authentication required"), 401
    return jsonify(staff={
        "id": session["staff_id"], "name": session.get("staff_name"),
        "email": session.get("staff_email")
    })

@staff_bp.get("/dashboard")
def dashboard():
    if not _staff_required():
        return jsonify(error="Authentication required"), 401
    return jsonify(
        bookings=get_pending_bookings(),
        stats=get_staff_stats(session["staff_id"]),
        name=session.get("staff_name", "Staff")
    )

@staff_bp.get("/jobs")
def jobs():
    if not _staff_required():
        return jsonify(error="Authentication required"), 401
    return jsonify(jobs=get_staff_jobs(session["staff_id"]))

@staff_bp.get("/statistics")
def statistics():
    if not _staff_required():
        return jsonify(error="Authentication required"), 401
    return jsonify(stats=get_staff_stats(session["staff_id"]),
                   jobs=get_staff_jobs(session["staff_id"]))

@staff_bp.post("/bookings/<int:booking_id>/accept")
def accept(booking_id):
    if not _staff_required():
        return jsonify(error="Authentication required"), 401
    if not accept_booking(booking_id, session["staff_id"]):
        return jsonify(error="Booking is no longer available."), 409
    booking = get_booking_by_id(booking_id)
    if booking:
        send_booking_info_to_mechanic(
            mechanic_email=session.get("staff_email", ""),
            user_name=booking.get("user_name", "Customer"),
            user_email=booking.get("user_email", ""),
            user_phone=booking.get("registered_phone", ""),
            alternate_phone=booking.get("alternate_phone"),
            problem_type=booking.get("problem_type", ""),
            address=booking.get("address", ""),
            booking_id=booking_id
        )
    return jsonify(message="Booking accepted.")

@staff_bp.post("/bookings/<int:booking_id>/resolve")
def resolve(booking_id):
    if not _staff_required():
        return jsonify(error="Authentication required"), 401
    booking = get_booking_by_id(booking_id)
    if not booking:
        return jsonify(error="Booking not found."), 404
    otp = generate_otp()
    if not set_completion_otp(booking_id, otp):
        return jsonify(error="Could not set completion OTP."), 500
    if not send_completion_otp(booking["user_email"], otp, session.get("staff_name", "Mechanic")):
        return jsonify(error="OTP generated but email delivery failed."), 502
    return jsonify(message="Completion OTP sent to customer.")

@staff_bp.post("/bookings/<int:booking_id>/complete")
def complete(booking_id):
    if not _staff_required():
        return jsonify(error="Authentication required"), 401
    otp = str(_payload().get("otp", "")).strip()
    if not otp:
        return jsonify(error="OTP is required."), 400
    if not complete_booking(booking_id, otp):
        return jsonify(error="Invalid OTP or booking cannot be completed."), 409
    return jsonify(message="Service completed.")

@staff_bp.post("/bookings/<int:booking_id>/release")
def release(booking_id):
    if not _staff_required():
        return jsonify(error="Authentication required"), 401
    if not reset_booking_to_pending(booking_id):
        return jsonify(error="Could not release this job."), 409
    return jsonify(message="Job released and returned to pending queue.")
'@

"backend\routes\admin_routes.py" = @'
import csv
import io
from flask import Blueprint, request, jsonify, session, Response
from modules.admin import check_admin_login, get_admin_stats
from modules.staff import create_staff, check_staff_exists, get_all_staff, delete_staff
from modules.bookings import get_all_bookings, get_service_history, cancel_booking
from modules.email_service import generate_otp, save_otp, verify_otp, send_otp
from modules.validators import validate_phone, validate_email, validate_password

admin_bp = Blueprint("admin_api", __name__, url_prefix="/api/admin")

def _payload():
    return request.get_json(silent=True) or request.form.to_dict()

def _admin_required():
    return "admin_id" in session

@admin_bp.post("/login")
def login():
    data = _payload()
    admin = check_admin_login(str(data.get("username", "")).strip(),
                              str(data.get("password", "")))
    if not admin:
        return jsonify(error="Invalid admin credentials."), 401
    session.clear()
    session["admin_id"] = admin["id"]
    session["admin_name"] = str(data.get("username", "")).strip()
    return jsonify(message="Login successful.", admin={
        "id": admin["id"], "username": session["admin_name"]
    })

@admin_bp.post("/logout")
def logout():
    if not _admin_required():
        return jsonify(error="Authentication required"), 401
    session.clear()
    return jsonify(message="Logged out.")

@admin_bp.get("/dashboard")
def dashboard():
    if not _admin_required():
        return jsonify(error="Authentication required"), 401
    return jsonify(name=session.get("admin_name", "Admin"), stats=get_admin_stats())

@admin_bp.get("/staff")
def staff_list():
    if not _admin_required():
        return jsonify(error="Authentication required"), 401
    return jsonify(staff=get_all_staff())

@admin_bp.post("/staff/register")
def register_staff():
    if not _admin_required():
        return jsonify(error="Authentication required"), 401
    data = _payload()
    name = str(data.get("name", "")).strip()
    phone = str(data.get("phone", "")).strip()
    email = str(data.get("email", "")).strip().lower()
    password = str(data.get("password", ""))
    specialization = str(data.get("specialization", "General")).strip() or "General"
    valid_phone, clean_phone = validate_phone(phone)
    if not name or not valid_phone or not validate_email(email):
        return jsonify(error="Enter valid name, phone and email."), 400
    if not validate_password(password):
        return jsonify(error="Password must be at least 6 characters."), 400
    full_phone = "+91" + clean_phone
    if check_staff_exists(email, full_phone):
        return jsonify(error="Email or phone already registered."), 409
    session["temp_staff"] = {
        "name": name, "phone": full_phone, "email": email,
        "password": password, "specialization": specialization
    }
    otp = generate_otp()
    save_otp(email, otp, "staff_registration")
    if not send_otp(email, otp, "Staff Registration"):
        session.pop("temp_staff", None)
        return jsonify(error="Could not send staff verification email."), 502
    return jsonify(message="Staff OTP sent.")

@admin_bp.post("/staff/verify-otp")
def verify_staff():
    if not _admin_required():
        return jsonify(error="Authentication required"), 401
    pending = session.get("temp_staff")
    if not pending:
        return jsonify(error="No pending staff registration."), 400
    otp = str(_payload().get("otp", "")).strip()
    if not verify_otp(pending["email"], otp):
        return jsonify(error="Invalid or expired OTP."), 400
    staff_id = create_staff(
        pending["name"], pending["phone"], pending["email"],
        pending["password"], pending["specialization"]
    )
    session.pop("temp_staff", None)
    return jsonify(message="Staff registered.", staff_id=staff_id), 201

@admin_bp.post("/staff/resend-otp")
def resend_staff_otp():
    if not _admin_required():
        return jsonify(error="Authentication required"), 401
    pending = session.get("temp_staff")
    if not pending:
        return jsonify(error="No pending staff registration."), 400
    otp = generate_otp()
    save_otp(pending["email"], otp, "staff_registration")
    if not send_otp(pending["email"], otp, "Staff Registration"):
        return jsonify(error="Could not send OTP."), 502
    return jsonify(message="New staff OTP sent.")

@admin_bp.delete("/staff/<int:staff_id>")
def remove_staff(staff_id):
    if not _admin_required():
        return jsonify(error="Authentication required"), 401
    if not delete_staff(staff_id):
        return jsonify(error="Staff not found or has protected accepted/completed jobs."), 409
    return jsonify(message="Staff deleted.")

@admin_bp.get("/bookings")
def bookings():
    if not _admin_required():
        return jsonify(error="Authentication required"), 401
    return jsonify(bookings=get_all_bookings())

@admin_bp.post("/bookings/<int:booking_id>/cancel")
def cancel(booking_id):
    if not _admin_required():
        return jsonify(error="Authentication required"), 401
    if not cancel_booking(booking_id):
        return jsonify(error="Booking cannot be cancelled."), 409
    return jsonify(message="Booking cancelled.")

@admin_bp.get("/service-history")
def service_history():
    if not _admin_required():
        return jsonify(error="Authentication required"), 401
    return jsonify(history=get_service_history())

@admin_bp.get("/export/bookings.csv")
def export_bookings():
    if not _admin_required():
        return jsonify(error="Authentication required"), 401
    rows = get_all_bookings()
    output = io.StringIO()
    writer = csv.writer(output)
    writer.writerow(["Booking ID", "Customer", "Customer Phone", "Problem Type",
                     "Address", "Staff", "Status", "Created At", "Accepted At", "Completed At"])
    for row in rows:
        b = dict(row)
        writer.writerow([b.get("id"), b.get("user_name"), b.get("user_phone"),
                         b.get("problem_type"), b.get("address"),
                         b.get("staff_display_name") or b.get("staff_name") or "Unassigned",
                         b.get("status"), b.get("created_at"), b.get("accepted_at"),
                         b.get("completed_at")])
    return Response(output.getvalue(), mimetype="text/csv",
                    headers={"Content-Disposition": "attachment; filename=all_bookings.csv"})

@admin_bp.get("/export/service-history.csv")
def export_history():
    if not _admin_required():
        return jsonify(error="Authentication required"), 401
    rows = get_service_history()
    output = io.StringIO()
    writer = csv.writer(output)
    writer.writerow(["Booking ID", "Customer", "Customer Phone", "Problem Type",
                     "Staff", "Status", "Completed At"])
    for row in rows:
        b = dict(row)
        writer.writerow([b.get("id"), b.get("user_name"), b.get("user_phone"),
                         b.get("problem_type"), b.get("staff_display_name") or b.get("staff_name"),
                         b.get("status"), b.get("completed_at") or b.get("created_at")])
    return Response(output.getvalue(), mimetype="text/csv",
                    headers={"Content-Disposition": "attachment; filename=service_history.csv"})
'@

"backend\app.py" = @'
import os
from flask import Flask, jsonify, session
from config import SECRET_KEY
from database import test_connection
from routes.user_routes import user_bp
from routes.staff_routes import staff_bp
from routes.admin_routes import admin_bp

def create_app():
    app = Flask(__name__)
    if not SECRET_KEY:
        raise RuntimeError("SECRET_KEY is missing. Set it in the backend environment.")
    app.config.update(
        SECRET_KEY=SECRET_KEY,
        SESSION_COOKIE_HTTPONLY=True,
        SESSION_COOKIE_SAMESITE="Lax",
        SESSION_COOKIE_SECURE=os.getenv("COOKIE_SECURE", "false").lower() == "true",
        MAX_CONTENT_LENGTH=2 * 1024 * 1024
    )

    app.register_blueprint(user_bp)
    app.register_blueprint(staff_bp)
    app.register_blueprint(admin_bp)

    @app.get("/api/health")
    def health():
        if not test_connection():
            return jsonify(status="unhealthy", database="disconnected"), 503
        return jsonify(status="healthy", database="connected")

    @app.get("/api/csrf-token")
    def csrf_token():
        # Session cookie is HttpOnly; this token is returned for the frontend
        # to send as X-CSRF-Token on state-changing API requests.
        import secrets
        token = session.get("csrf_token")
        if not token:
            token = secrets.token_urlsafe(32)
            session["csrf_token"] = token
        return jsonify(csrf_token=token)

    @app.before_request
    def protect_state_changes():
        from flask import request
        if request.method in ("POST", "PUT", "PATCH", "DELETE"):
            # Login and initial registration need a token too. Frontend should
            # fetch /api/csrf-token first and send X-CSRF-Token.
            expected = session.get("csrf_token")
            supplied = request.headers.get("X-CSRF-Token")
            if not expected or not supplied or not secrets_compare(expected, supplied):
                return jsonify(error="CSRF validation failed. Fetch a fresh CSRF token."), 403

    @app.get("/")
    def root():
        return jsonify(message="Vehicle Assistance API is running.", health="/api/health")

    return app

def secrets_compare(expected, supplied):
    import hmac
    return hmac.compare_digest(str(expected), str(supplied))

app = create_app()

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.getenv("PORT", "5000")), debug=False)
'@
}

# Preserve the empty package initializer; it is intentionally empty.
foreach ($path in $files.Keys) {
    $parent = Split-Path $path -Parent
    if ($parent -and -not (Test-Path $parent)) {
        New-Item -ItemType Directory -Force -Path $parent | Out-Null
    }
    Set-Content -Path $path -Value $files[$path] -Encoding UTF8
    Write-Host "Created: $path" -ForegroundColor Green
}

Write-Host ""
Write-Host "Route and Flask application files populated." -ForegroundColor Green
Write-Host "This is an initial API migration. Do not deploy until the module contracts and endpoints are tested." -ForegroundColor Yellow
