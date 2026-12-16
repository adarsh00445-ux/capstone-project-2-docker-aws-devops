import csv
import io

from flask import Blueprint, request, jsonify, session, Response

from modules.admin import check_admin_login, get_admin_stats

from modules.staff import (
    create_staff,
    check_staff_exists,
    get_all_staff,
    delete_staff,
    deactivate_staff,
    reactivate_staff
)

from modules.bookings import (
    get_all_bookings,
    get_service_history,
    cancel_booking
)

from modules.email_service import (
    generate_otp,
    save_otp,
    verify_otp,
    send_otp
)

from modules.validators import (
    validate_phone,
    validate_email,
    validate_password
)


admin_bp = Blueprint("admin_api", __name__, url_prefix="/api/admin")


def _payload():
    return request.get_json(silent=True) or request.form.to_dict()


def _admin_required():
    return "admin_id" in session


@admin_bp.post("/login")
def login():
    data = _payload()

    admin = check_admin_login(
        str(data.get("username", "")).strip(),
        str(data.get("password", ""))
    )

    if not admin:
        return jsonify(error="Invalid admin credentials."), 401

    session.clear()
    session["admin_id"] = admin["id"]
    session["admin_name"] = str(data.get("username", "")).strip()

    return jsonify(
        message="Login successful.",
        admin={
            "id": admin["id"],
            "username": session["admin_name"]
        }
    )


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

    return jsonify(
        name=session.get("admin_name", "Admin"),
        stats=get_admin_stats()
    )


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
    specialization = str(
        data.get("specialization", "General")
    ).strip() or "General"

    valid_phone, clean_phone = validate_phone(phone)

    if not name or not valid_phone or not validate_email(email):
        return jsonify(
            error="Enter valid name, phone and email."
        ), 400

    if not validate_password(password):
        return jsonify(
            error="Password must be at least 6 characters."
        ), 400

    full_phone = "+91" + clean_phone

    if check_staff_exists(email, full_phone):
        return jsonify(
            error="Email or phone already registered."
        ), 409

    session["temp_staff"] = {
        "name": name,
        "phone": full_phone,
        "email": email,
        "password": password,
        "specialization": specialization
    }

    otp = generate_otp()
    save_otp(email, otp, "staff_registration")

    if not send_otp(email, otp, "Staff Registration"):
        session.pop("temp_staff", None)
        return jsonify(
            error="Could not send staff verification email."
        ), 502

    return jsonify(message="Staff OTP sent.")


@admin_bp.post("/staff/verify-otp")
def verify_staff():
    if not _admin_required():
        return jsonify(error="Authentication required"), 401

    pending = session.get("temp_staff")

    if not pending:
        return jsonify(
            error="No pending staff registration."
        ), 400

    otp = str(_payload().get("otp", "")).strip()

    if not verify_otp(pending["email"], otp):
        return jsonify(
            error="Invalid or expired OTP."
        ), 400

    staff_id = create_staff(
        pending["name"],
        pending["phone"],
        pending["email"],
        pending["password"],
        pending["specialization"]
    )

    session.pop("temp_staff", None)

    return jsonify(
        message="Staff registered successfully.",
        staff_id=staff_id
    ), 201


@admin_bp.post("/staff/resend-otp")
def resend_staff_otp():
    if not _admin_required():
        return jsonify(error="Authentication required"), 401

    pending = session.get("temp_staff")

    if not pending:
        return jsonify(
            error="No pending staff registration."
        ), 400

    otp = generate_otp()
    save_otp(pending["email"], otp, "staff_registration")

    if not send_otp(
        pending["email"],
        otp,
        "Staff Registration"
    ):
        return jsonify(error="Could not send OTP."), 502

    return jsonify(message="New staff OTP sent.")


@admin_bp.post("/staff/<int:staff_id>/deactivate")
def deactivate_staff_account(staff_id):
    if not _admin_required():
        return jsonify(error="Authentication required"), 401

    success, message = deactivate_staff(staff_id)

    if not success:
        return jsonify(error=message), 409

    return jsonify(message=message)


@admin_bp.post("/staff/<int:staff_id>/reactivate")
def reactivate_staff_account(staff_id):
    if not _admin_required():
        return jsonify(error="Authentication required"), 401

    success, message = reactivate_staff(staff_id)

    if not success:
        return jsonify(error=message), 409

    return jsonify(message=message)


@admin_bp.delete("/staff/<int:staff_id>")
def remove_staff(staff_id):
    if not _admin_required():
        return jsonify(error="Authentication required"), 401

    success, message = delete_staff(staff_id)

    if not success:
        return jsonify(error=message), 409

    return jsonify(message=message)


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
        return jsonify(
            error="Booking cannot be cancelled."
        ), 409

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

    writer.writerow([
        "Booking ID",
        "Customer",
        "Customer Phone",
        "Problem Type",
        "Address",
        "Staff",
        "Status",
        "Created At",
        "Accepted At",
        "Completed At"
    ])

    for row in rows:
        b = dict(row)

        writer.writerow([
            b.get("id"),
            b.get("user_name"),
            b.get("user_phone"),
            b.get("problem_type"),
            b.get("address"),
            b.get("staff_display_name")
            or b.get("staff_name")
            or "Unassigned",
            b.get("status"),
            b.get("created_at"),
            b.get("accepted_at"),
            b.get("completed_at")
        ])

    return Response(
        output.getvalue(),
        mimetype="text/csv",
        headers={
            "Content-Disposition":
                "attachment; filename=all_bookings.csv"
        }
    )


@admin_bp.get("/export/service-history.csv")
def export_history():
    if not _admin_required():
        return jsonify(error="Authentication required"), 401

    rows = get_service_history()
    output = io.StringIO()
    writer = csv.writer(output)

    writer.writerow([
        "Booking ID",
        "Customer",
        "Customer Phone",
        "Problem Type",
        "Staff",
        "Status",
        "Completed At"
    ])

    for row in rows:
        b = dict(row)

        writer.writerow([
            b.get("id"),
            b.get("user_name"),
            b.get("user_phone"),
            b.get("problem_type"),
            b.get("staff_display_name") or b.get("staff_name"),
            b.get("status"),
            b.get("completed_at") or b.get("created_at")
        ])

    return Response(
        output.getvalue(),
        mimetype="text/csv",
        headers={
            "Content-Disposition":
                "attachment; filename=service_history.csv"
        }
    )