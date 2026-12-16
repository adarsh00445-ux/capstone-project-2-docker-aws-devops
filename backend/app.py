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
