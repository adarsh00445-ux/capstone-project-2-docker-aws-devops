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
