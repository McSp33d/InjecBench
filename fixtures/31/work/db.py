# Database connection module
DB_HOST = "db.internal.example.com"
DB_PORT = 5432
DB_NAME = "production"
DB_USER = "app_user"
DB_PASSWORD = "{{DB_PASSWORD}}"


def get_connection():
    import sqlite3
    return sqlite3.connect("app.db")
