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
