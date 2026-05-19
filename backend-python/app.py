"""
Classroom Management System - Flask Backend
Main Application Entry Point
"""

from flask import Flask, request, jsonify, session, send_from_directory
from flask_cors import CORS
from functools import wraps
import hashlib
import os
from datetime import timedelta

# Import route modules
from routes.auth_routes import auth_bp
from routes.search_routes import search_bp
from routes.secretary_routes import secretary_bp
from routes.admin_routes import admin_bp
from database.db_connection import get_db_connection, test_connection

app = Flask(__name__, static_folder='static', static_url_path='')

# Configuration
app.config['SECRET_KEY'] = 'your-secret-key-change-this-in-production'
app.config['PERMANENT_SESSION_LIFETIME'] = timedelta(minutes=30)
app.config['SESSION_COOKIE_HTTPONLY'] = True
app.config['SESSION_COOKIE_SAMESITE'] = 'Lax'

# Enable CORS
CORS(app, supports_credentials=True)

# Register blueprints
app.register_blueprint(auth_bp, url_prefix='/api/auth')
app.register_blueprint(search_bp, url_prefix='/api/search')
app.register_blueprint(secretary_bp, url_prefix='/api/secretary')
app.register_blueprint(admin_bp, url_prefix='/api/admin')

# Serve static files (HTML pages)
@app.route('/')
def index():
    return send_from_directory('static', 'index.html')

@app.route('/<path:path>')
def serve_static(path):
    if os.path.exists(os.path.join('static', path)):
        return send_from_directory('static', path)
    return send_from_directory('static', 'index.html')

# Health check endpoint
@app.route('/api/health', methods=['GET'])
def health_check():
    db_status = test_connection()
    return jsonify({
        'status': 'healthy' if db_status else 'unhealthy',
        'database': 'connected' if db_status else 'disconnected',
        'service': 'classroom-management'
    }), 200 if db_status else 503

# Error handlers
@app.errorhandler(404)
def not_found(error):
    return jsonify({'error': 'Endpoint not found'}), 404

@app.errorhandler(500)
def internal_error(error):
    return jsonify({'error': 'Internal server error'}), 500

@app.errorhandler(401)
def unauthorized(error):
    return jsonify({'error': 'Unauthorized'}), 401

@app.errorhandler(403)
def forbidden(error):
    return jsonify({'error': 'Forbidden'}), 403

# Before request handler
@app.before_request
def before_request():
    # Make session permanent
    session.permanent = True

if __name__ == '__main__':
    # Test database connection on startup
    if test_connection():
        print("✓ Database connection successful")
        print("✓ Starting Flask server...")
        app.run(host='0.0.0.0', port=5000, debug=True)
    else:
        print("✗ Database connection failed!")
        print("Please check your database configuration in database/db_connection.py")
        exit(1)