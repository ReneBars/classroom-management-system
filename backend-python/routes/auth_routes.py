"""
Authentication Routes
Handles user login, logout, and session management
"""

from flask import Blueprint, request, jsonify, session
from database.db_connection import execute_query
import hashlib
from datetime import datetime

auth_bp = Blueprint('auth', __name__)

def hash_password(password):
    """Hash password using SHA-256"""
    return hashlib.sha256(password.encode()).hexdigest()

@auth_bp.route('/login', methods=['POST'])
def login():
    """
    User login endpoint
    POST /api/auth/login
    Body: {"username": "admin", "password": "password123"}
    """
    try:
        data = request.get_json()
        
        if not data or 'username' not in data or 'password' not in data:
            return jsonify({'error': 'Username and password are required'}), 400
        
        username = data['username']
        password = data['password']
        
        # Hash password
        password_hash = hash_password(password)
        
        # Query user
        query = """
            SELECT user_id, username, full_name, email, user_type, dept_id
            FROM User
            WHERE username = %s AND password_hash = %s AND is_active = TRUE
        """
        
        user = execute_query(query, (username, password_hash), fetch_one=True)
        
        if user:
            # Create session
            session['user_id'] = user['user_id']
            session['username'] = user['username']
            session['full_name'] = user['full_name']
            session['user_type'] = user['user_type']
            session['email'] = user['email']
            
            if user['dept_id']:
                session['dept_id'] = user['dept_id']
            
            # Update last login
            update_query = "UPDATE User SET last_login = NOW() WHERE user_id = %s"
            execute_query(update_query, (user['user_id'],), commit=True)
            
            # Return user info
            return jsonify({
                'success': True,
                'user': {
                    'userId': user['user_id'],
                    'username': user['username'],
                    'fullName': user['full_name'],
                    'email': user['email'],
                    'userType': user['user_type'],
                    'deptId': user['dept_id']
                }
            }), 200
        else:
            return jsonify({'error': 'Invalid username or password'}), 401
            
    except Exception as e:
        print(f"Login error: {e}")
        return jsonify({'error': 'Server error'}), 500

@auth_bp.route('/logout', methods=['POST'])
def logout():
    """
    User logout endpoint
    POST /api/auth/logout
    """
    try:
        session.clear()
        return jsonify({'success': True, 'message': 'Logged out successfully'}), 200
    except Exception as e:
        print(f"Logout error: {e}")
        return jsonify({'error': 'Server error'}), 500

@auth_bp.route('/session', methods=['GET'])
def get_session():
    """
    Get current session info
    GET /api/auth/session
    """
    try:
        if 'user_id' in session:
            return jsonify({
                'authenticated': True,
                'user': {
                    'userId': session['user_id'],
                    'username': session['username'],
                    'fullName': session['full_name'],
                    'userType': session['user_type'],
                    'email': session.get('email'),
                    'deptId': session.get('dept_id')
                }
            }), 200
        else:
            return jsonify({'authenticated': False}), 200
    except Exception as e:
        print(f"Session error: {e}")
        return jsonify({'error': 'Server error'}), 500

def require_auth(f):
    """Decorator to require authentication"""
    from functools import wraps
    @wraps(f)
    def decorated_function(*args, **kwargs):
        if 'user_id' not in session:
            return jsonify({'error': 'Authentication required'}), 401
        return f(*args, **kwargs)
    return decorated_function

def require_role(*roles):
    """Decorator to require specific role"""
    from functools import wraps
    def decorator(f):
        @wraps(f)
        def decorated_function(*args, **kwargs):
            if 'user_id' not in session:
                return jsonify({'error': 'Authentication required'}), 401
            
            if session.get('user_type') not in roles:
                return jsonify({'error': 'Insufficient permissions'}), 403
            
            return f(*args, **kwargs)
        return decorated_function
    return decorator