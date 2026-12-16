import re


def validate_phone(phone):
    phone = str(phone or "").replace(" ", "").replace("-", "").replace("+", "")
    if phone.startswith("91") and len(phone) > 10:
        phone = phone[2:]
    return (True, phone) if len(phone) == 10 and phone.isdigit() else (False, None)


def validate_email(email):
    return bool(re.match(r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$", str(email or "")))


def validate_password(password):
    return isinstance(password, str) and len(password) >= 6
