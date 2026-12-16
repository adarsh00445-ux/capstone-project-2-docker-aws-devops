from google import genai
from config import GEMINI_API_KEY
from database import get_connection

SYSTEM_PROMPT = """You are a vehicle breakdown assistance AI chatbot.
Only answer vehicle-related questions. Give brief initial safety advice, avoid detailed
repair instructions, and recommend booking a professional mechanic for actual repairs.
If the situation is unsafe, advise the user to stop driving and seek professional help.
Keep responses to 2-3 sentences. Politely refuse unrelated questions."""


def get_ai_response(user_message):
    if not GEMINI_API_KEY:
        return "The vehicle assistant is temporarily unavailable. Please book a mechanic if you need roadside assistance."
    try:
        client = genai.Client(api_key=GEMINI_API_KEY)
        response = client.models.generate_content(
            model="gemini-2.5-flash",
            contents=f"{SYSTEM_PROMPT}\n\nUser: {user_message}"
        )
        return response.text or "I couldn't generate a response. Please try again or book a mechanic."
    except Exception as exc:
        print(f"AI service error: {exc}")
        return "I'm having trouble connecting right now. If your vehicle is unsafe to drive, stop in a safe place and book a mechanic."


def save_chat(user_id, user_message, ai_response):
    conn = get_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("INSERT INTO chat_history (user_id,user_message,ai_response) VALUES (%s,%s,%s)", (user_id, user_message, ai_response))
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def get_chat_history(user_id, limit=20):
    limit = max(1, min(int(limit), 100))
    conn = get_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute(f"SELECT * FROM chat_history WHERE user_id=%s ORDER BY created_at DESC LIMIT {limit}", (user_id,))
            rows = cursor.fetchall()
        return list(reversed(rows))
    finally:
        conn.close()
