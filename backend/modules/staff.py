from werkzeug.security import generate_password_hash, check_password_hash
from database import get_connection


def create_staff(name, phone, email, password, specialization="General"):
    conn = None
    try:
        conn = get_connection()
        hashed_password = generate_password_hash(password)

        with conn.cursor() as cursor:
            cursor.execute("""
                INSERT INTO staff
                (name, phone, email, password, specialization, is_active)
                VALUES (%s, %s, %s, %s, %s, TRUE)
            """, (name, phone, email, hashed_password, specialization))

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
            cursor.execute("""
                SELECT *
                FROM staff
                WHERE (email = %s OR phone = %s)
                AND is_active = TRUE
                AND deleted_at IS NULL
            """, (email_or_phone, email_or_phone))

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
            cursor.execute("""
                SELECT id FROM staff
                WHERE email = %s OR phone = %s
            """, (email, phone))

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
            cursor.execute("""
                SELECT *
                FROM staff
                WHERE id = %s
                AND deleted_at IS NULL
            """, (staff_id,))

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
                    (
                        SELECT COUNT(*)
                        FROM bookings b
                        WHERE b.staff_id = s.id
                        AND LOWER(b.status) = 'completed'
                    ) AS jobs_completed
                FROM staff s
                WHERE s.deleted_at IS NULL
                ORDER BY s.created_at DESC
            """)

            return cursor.fetchall()

    except Exception as error:
        print(f"Error fetching staff list: {error}")
        return []

    finally:
        if conn:
            conn.close()


def deactivate_staff(staff_id):
    conn = None
    try:
        conn = get_connection()

        with conn.cursor() as cursor:
            cursor.execute("""
                SELECT id, is_active
                FROM staff
                WHERE id = %s
                AND deleted_at IS NULL
                FOR UPDATE
            """, (staff_id,))

            staff = cursor.fetchone()

            if not staff:
                return False, "Staff not found."

            if not staff["is_active"]:
                return False, "Staff is already inactive."

            cursor.execute("""
                SELECT COUNT(*) AS active_jobs
                FROM bookings
                WHERE staff_id = %s
                AND LOWER(status) = 'accepted'
            """, (staff_id,))

            active_jobs = cursor.fetchone()["active_jobs"]

            if active_jobs > 0:
                return False, (
                    "Cannot deactivate staff with accepted jobs. "
                    "Complete or release the jobs first."
                )

            cursor.execute("""
                UPDATE staff
                SET is_active = FALSE
                WHERE id = %s
            """, (staff_id,))

        conn.commit()
        return True, "Staff deactivated successfully."

    except Exception as error:
        if conn:
            conn.rollback()
        print(f"Error deactivating staff: {error}")
        raise

    finally:
        if conn:
            conn.close()


def reactivate_staff(staff_id):
    conn = None
    try:
        conn = get_connection()

        with conn.cursor() as cursor:
            cursor.execute("""
                SELECT id, is_active
                FROM staff
                WHERE id = %s
                AND deleted_at IS NULL
            """, (staff_id,))

            staff = cursor.fetchone()

            if not staff:
                return False, "Staff not found."

            if staff["is_active"]:
                return False, "Staff is already active."

            cursor.execute("""
                UPDATE staff
                SET is_active = TRUE
                WHERE id = %s
            """, (staff_id,))

        conn.commit()
        return True, "Staff reactivated successfully."

    except Exception as error:
        if conn:
            conn.rollback()
        print(f"Error reactivating staff: {error}")
        raise

    finally:
        if conn:
            conn.close()


def delete_staff(staff_id):
    """
    Soft-delete a mechanic.

    The staff database record is retained so that historical
    bookings continue referencing the original mechanic.
    """

    conn = None
    try:
        conn = get_connection()

        with conn.cursor() as cursor:
            cursor.execute("""
                SELECT id, name
                FROM staff
                WHERE id = %s
                AND deleted_at IS NULL
                FOR UPDATE
            """, (staff_id,))

            staff = cursor.fetchone()

            if not staff:
                return False, "Staff not found."

            # Do not delete a mechanic who has an unfinished job.
            cursor.execute("""
                SELECT COUNT(*) AS active_jobs
                FROM bookings
                WHERE staff_id = %s
                AND LOWER(status) = 'accepted'
            """, (staff_id,))

            active_jobs = cursor.fetchone()["active_jobs"]

            if active_jobs > 0:
                return False, (
                    "Cannot delete this mechanic because "
                    "they have accepted unfinished jobs."
                )

            cursor.execute("""
                UPDATE staff
                SET is_active = FALSE,
                    deleted_at = CURRENT_TIMESTAMP
                WHERE id = %s
                AND deleted_at IS NULL
            """, (staff_id,))

            deleted = cursor.rowcount > 0

        conn.commit()

        if deleted:
            return True, "Staff deleted successfully."

        return False, "Staff could not be deleted."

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
            "total": """
                SELECT COUNT(*) AS value
                FROM bookings WHERE staff_id = %s
            """,
            "accepted": """
                SELECT COUNT(*) AS value
                FROM bookings
                WHERE staff_id = %s
                AND LOWER(status) = 'accepted'
            """,
            "completed": """
                SELECT COUNT(*) AS value
                FROM bookings
                WHERE staff_id = %s
                AND LOWER(status) = 'completed'
            """,
            "today": """
                SELECT COUNT(*) AS value
                FROM bookings
                WHERE staff_id = %s
                AND LOWER(status) = 'completed'
                AND DATE(completed_at) = CURDATE()
            """,
            "week": """
                SELECT COUNT(*) AS value
                FROM bookings
                WHERE staff_id = %s
                AND LOWER(status) = 'completed'
                AND YEARWEEK(completed_at, 1) = YEARWEEK(CURDATE(), 1)
            """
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
                       u.phone AS user_phone,
                       u.email AS user_email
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