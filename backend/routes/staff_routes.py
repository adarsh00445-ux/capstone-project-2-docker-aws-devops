from flask import Blueprint, request, jsonify, session

from modules.staff import (
    check_staff_login,
    get_staff_by_id,
    get_staff_stats,
    get_staff_jobs
)

from modules.bookings import (
    get_pending_bookings,
    accept_booking,
    get_booking_by_id,
    set_completion_otp,
    complete_booking,
    reset_booking_to_pending
)

from modules.email_service import (
    generate_otp,
    send_completion_otp,
    send_booking_info_to_mechanic
)


staff_bp = Blueprint("staff_api", __name__, url_prefix="/api/staff")


def _payload():
    return request.get_json(silent=True) or request.form.to_dict()


def _staff_required():
    staff_id = session.get("staff_id")

    if not staff_id:
        return False

    staff = get_staff_by_id(staff_id)

    if not staff or not staff.get("is_active"):
        session.clear()
        return False

    # Refresh session information from the database.
    session["staff_name"] = staff["name"]
    session["staff_email"] = staff["email"]

    return True


@staff_bp.post("/login")
def login():
    data = _payload()

    identity = str(
        data.get("email_or_phone", data.get("email", ""))
    ).strip()

    password = str(data.get("password", ""))

    if identity.isdigit() and len(identity) == 10:
        identity = "+91" + identity

    staff = check_staff_login(identity, password)

    if not staff:
        return jsonify(error="Invalid credentials or inactive account."), 401

    session.clear()

    session["staff_id"] = staff["id"]
    session["staff_name"] = staff["name"]
    session["staff_email"] = staff["email"]

    return jsonify(
        message="Login successful.",
        staff={
            "id": staff["id"],
            "name": staff["name"],
            "email": staff["email"]
        }
    )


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

    return jsonify(
        staff={
            "id": session["staff_id"],
            "name": session.get("staff_name"),
            "email": session.get("staff_email")
        }
    )


@staff_bp.get("/dashboard")
def dashboard():
    if not _staff_required():
        return jsonify(error="Authentication required"), 401

    staff_id = session["staff_id"]

    return jsonify(
        bookings=get_pending_bookings(),
        stats=get_staff_stats(staff_id),
        name=session.get("staff_name", "Staff")
    )


@staff_bp.get("/jobs")
def jobs():
    if not _staff_required():
        return jsonify(error="Authentication required"), 401

    return jsonify(
        jobs=get_staff_jobs(session["staff_id"])
    )


@staff_bp.get("/statistics")
def statistics():
    if not _staff_required():
        return jsonify(error="Authentication required"), 401

    staff_id = session["staff_id"]

    return jsonify(
        stats=get_staff_stats(staff_id),
        jobs=get_staff_jobs(staff_id)
    )


@staff_bp.post("/bookings/<int:booking_id>/accept")
def accept(booking_id):
    if not _staff_required():
        return jsonify(error="Authentication required"), 401

    staff_id = session["staff_id"]

    if not accept_booking(booking_id, staff_id):
        return jsonify(
            error="Booking is no longer available."
        ), 409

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
        return jsonify(
            error="Could not set completion OTP."
        ), 500

    if not send_completion_otp(
        booking["user_email"],
        otp,
        session.get("staff_name", "Mechanic")
    ):
        return jsonify(
            error="OTP generated but email delivery failed."
        ), 502

    return jsonify(
        message="Completion OTP sent to customer."
    )


@staff_bp.post("/bookings/<int:booking_id>/complete")
def complete(booking_id):
    if not _staff_required():
        return jsonify(error="Authentication required"), 401

    otp = str(_payload().get("otp", "")).strip()

    if not otp:
        return jsonify(error="OTP is required."), 400

    if not complete_booking(booking_id, otp):
        return jsonify(
            error="Invalid OTP or booking cannot be completed."
        ), 409

    return jsonify(message="Service completed.")


@staff_bp.post("/bookings/<int:booking_id>/release")
def release(booking_id):
    if not _staff_required():
        return jsonify(error="Authentication required"), 401

    if not reset_booking_to_pending(booking_id):
        return jsonify(
            error="Could not release this job."
        ), 409

    return jsonify(
        message="Job released and returned to pending queue."
    )