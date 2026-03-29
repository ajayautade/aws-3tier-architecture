"""
Flask Application - 3-Tier Architecture Demo
Author: Ajay Autade

Simple Flask app that displays a greeting message
and checks the MySQL database connectivity.
"""

import os

import pymysql
from flask import Flask, render_template

app = Flask(__name__)

# DB config from environment variables
DB_HOST = os.environ.get("DB_HOST", "localhost")
DB_NAME = os.environ.get("DB_NAME", "flaskapp")
DB_USER = os.environ.get("DB_USER", "admin")
DB_PASS = os.environ.get("DB_PASSWORD", "password")


def get_instance_id():
    """Fetch the EC2 instance ID from metadata service."""
    try:
        import urllib.request

        token_req = urllib.request.Request(
            "http://169.254.169.254/latest/api/token",
            headers={"X-aws-ec2-metadata-token-ttl-seconds": "21600"},
            method="PUT",
        )
        token = urllib.request.urlopen(token_req, timeout=2).read().decode()

        id_req = urllib.request.Request(
            "http://169.254.169.254/latest/meta-data/instance-id",
            headers={"X-aws-ec2-metadata-token": token},
        )
        return urllib.request.urlopen(id_req, timeout=2).read().decode()
    except Exception:
        return "local-dev"


def check_db_connection():
    """Check if MySQL database is reachable."""
    try:
        conn = pymysql.connect(
            host=DB_HOST,
            user=DB_USER,
            password=DB_PASS,
            database=DB_NAME,
            connect_timeout=3,
        )
        conn.close()
        return True
    except Exception:
        return False


@app.route("/")
def home():
    """Main page - shows the greeting message."""
    instance_id = get_instance_id()
    db_connected = check_db_connection()

    return render_template(
        "index.html",
        instance_id=instance_id,
        db_status="Connected" if db_connected else "Unreachable",
        db_class="healthy" if db_connected else "unhealthy",
    )


@app.route("/health")
def health():
    """Health check endpoint for ALB target group."""
    return {"status": "healthy"}, 200


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=80, debug=True)
