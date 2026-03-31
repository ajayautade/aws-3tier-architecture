#!/bin/bash
# -----------------------------------------------
# EC2 User Data - Flask App Bootstrap
# Sets up Python, Flask, and connects to RDS
# -----------------------------------------------

set -e

# Update system packages
yum update -y

# Install Python and pip
yum install -y python3 python3-pip mysql

# Create app directory
mkdir -p /opt/flask-app
cd /opt/flask-app

# Create requirements file
cat > requirements.txt << 'EOF'
flask==3.0.0
pymysql==1.1.0
gunicorn==21.2.0
EOF

# Install dependencies
pip3 install -r requirements.txt

# Create the Flask application
cat > app.py << 'PYEOF'
import os
from flask import Flask, render_template_string
import pymysql

app = Flask(__name__)

# Database config from environment
DB_HOST = os.environ.get("DB_HOST", "${db_host}")
DB_NAME = os.environ.get("DB_NAME", "${db_name}")
DB_USER = os.environ.get("DB_USER", "${db_user}")
DB_PASS = os.environ.get("DB_PASSWORD", "${db_password}")

HTML_TEMPLATE = """
<!DOCTYPE html>
<html>
<head>
    <title>3-Tier App</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            display: flex;
            justify-content: center;
            align-items: center;
            min-height: 100vh;
            margin: 0;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
        }
        .container {
            text-align: center;
            background: rgba(255, 255, 255, 0.1);
            padding: 50px;
            border-radius: 15px;
            backdrop-filter: blur(10px);
        }
        h1 { font-size: 2.5em; margin-bottom: 10px; }
        p { font-size: 1.2em; opacity: 0.9; }
        .author { margin-top: 20px; font-style: italic; opacity: 0.7; }
        .status { margin-top: 15px; font-size: 0.9em; }
        .healthy { color: #4ade80; }
        .unhealthy { color: #f87171; }
    </style>
</head>
<body>
    <div class="container">
        <h1>Hello, How are You doing Today?</h1>
        <p class="author">— from author Ajay Autade</p>
        <div class="status">
            <p>Instance: {{ instance_id }}</p>
            <p>Database: <span class="{{ db_class }}">{{ db_status }}</span></p>
        </div>
    </div>
</body>
</html>
"""

def get_instance_id():
    try:
        import urllib.request
        token_req = urllib.request.Request(
            "http://169.254.169.254/latest/api/token",
            headers={"X-aws-ec2-metadata-token-ttl-seconds": "21600"},
            method="PUT"
        )
        token = urllib.request.urlopen(token_req, timeout=2).read().decode()
        id_req = urllib.request.Request(
            "http://169.254.169.254/latest/meta-data/instance-id",
            headers={"X-aws-ec2-metadata-token": token}
        )
        return urllib.request.urlopen(id_req, timeout=2).read().decode()
    except Exception:
        return "local-dev"

def check_db():
    try:
        conn = pymysql.connect(
            host=DB_HOST, user=DB_USER,
            password=DB_PASS, database=DB_NAME,
            connect_timeout=3
        )
        conn.close()
        return True
    except Exception:
        return False

@app.route("/")
def home():
    instance_id = get_instance_id()
    db_ok = check_db()
    return render_template_string(
        HTML_TEMPLATE,
        instance_id=instance_id,
        db_status="Connected" if db_ok else "Unreachable",
        db_class="healthy" if db_ok else "unhealthy"
    )

@app.route("/health")
def health():
    return {"status": "healthy"}, 200

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=80)
PYEOF

# Create systemd service
cat > /etc/systemd/system/flask-app.service << 'EOF'
[Unit]
Description=Flask Application
After=network.target

[Service]
User=root
WorkingDirectory=/opt/flask-app
ExecStart=/usr/local/bin/gunicorn --bind 0.0.0.0:80 --workers 2 app:app
Restart=always

[Install]
WantedBy=multi-user.target
EOF

# Start the service
systemctl daemon-reload
systemctl enable flask-app
systemctl start flask-app
