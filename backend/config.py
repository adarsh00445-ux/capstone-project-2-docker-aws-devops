import os
from dotenv import load_dotenv

load_dotenv()

# Flask configuration
SECRET_KEY = os.getenv("SECRET_KEY")

# MySQL configuration
DB_HOST = os.getenv("DB_HOST", "database")
DB_PORT = int(os.getenv("DB_PORT", 3306))
DB_NAME = os.getenv("DB_NAME", "vehicle_assistance")
DB_USER = os.getenv("DB_USER", "vehicle_user")
DB_PASSWORD = os.getenv("DB_PASSWORD")

# Email configuration
SMTP_HOST = os.getenv("SMTP_HOST", "smtp.gmail.com")
SMTP_PORT = int(os.getenv("SMTP_PORT", 587))
SMTP_EMAIL = os.getenv("SMTP_EMAIL")
SMTP_FROM_EMAIL = os.getenv("SMTP_FROM_EMAIL")
SMTP_PASSWORD = os.getenv("SMTP_PASSWORD")

# Gemini configuration
GEMINI_API_KEY = os.getenv("GEMINI_API_KEY")