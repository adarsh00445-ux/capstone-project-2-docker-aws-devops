from werkzeug.security import generate_password_hash, check_password_hash
from database import get_connection


def create_user(name, phone, email, password):
    conn = None

    try:
        conn = get_connection()
        hashed_password = generate_password_hash(password)

        with conn.cursor() as cursor:
            cursor.execute(
                """
                INSERT INTO users (name, phone, email, password)
                VALUES (%s, %s, %s, %s)
                """,
                (name, phone, email, hashed_password)
            )

            user_id = cursor.lastrowid

        conn.commit()
        return user_id

    except Exception as e:
        if conn:
            conn.rollback()

        print(f"Error creating user: {e}")
        raise

    finally:
        if conn:
            conn.close()


def check_user_login(email_or_phone, password):
    conn = None

    try:
        conn = get_connection()

        with conn.cursor() as cursor:
            cursor.execute(
                """
                SELECT *
                FROM users
                WHERE email = %s OR phone = %s
                """,
                (email_or_phone, email_or_phone)
            )

            user = cursor.fetchone()

        if user and check_password_hash(user["password"], password):
            return user

        return None

    except Exception as e:
        print(f"Error during login: {e}")
        return None

    finally:
        if conn:
            conn.close()


def check_user_exists(email, phone):
    conn = None

    try:
        conn = get_connection()

        with conn.cursor() as cursor:
            cursor.execute(
                """
                SELECT id
                FROM users
                WHERE email = %s OR phone = %s
                """,
                (email, phone)
            )

            result = cursor.fetchone()

        return result is not None

    except Exception as e:
        print(f"Error checking user existence: {e}")
        return False

    finally:
        if conn:
            conn.close()


def get_user_by_id(user_id):
    conn = None

    try:
        conn = get_connection()

        with conn.cursor() as cursor:
            cursor.execute(
                "SELECT * FROM users WHERE id = %s",
                (user_id,)
            )

            user = cursor.fetchone()

        return user

    except Exception as e:
        print(f"Error fetching user: {e}")
        return None

    finally:
        if conn:
            conn.close()