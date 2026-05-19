"""
Database Connection Module
Handles MySQL database connections using connection pooling
"""

import mysql.connector
from mysql.connector import pooling
import os

# Database configuration
DB_CONFIG = {
    'host': 'localhost',
    'port': 3306,
    'user': 'root',
    'password': 'password',  # UPDATE THIS
    'database': 'classroom_management',
    'charset': 'utf8mb4',
    'use_unicode': True,
    'autocommit': False
}

# Connection pool
connection_pool = None

def init_connection_pool():
    """Initialize database connection pool"""
    global connection_pool
    try:
        connection_pool = pooling.MySQLConnectionPool(
            pool_name="classroom_pool",
            pool_size=10,
            pool_reset_session=True,
            **DB_CONFIG
        )
        print("✓ Connection pool created successfully")
        return True
    except mysql.connector.Error as err:
        print(f"✗ Error creating connection pool: {err}")
        return False

def get_db_connection():
    """Get a connection from the pool"""
    global connection_pool
    
    if connection_pool is None:
        init_connection_pool()
    
    try:
        connection = connection_pool.get_connection()
        return connection
    except mysql.connector.Error as err:
        print(f"Error getting connection from pool: {err}")
        return None

def close_connection(connection):
    """Return connection to the pool"""
    if connection and connection.is_connected():
        connection.close()

def execute_query(query, params=None, fetch_one=False, fetch_all=True, commit=False):
    """
    Execute a query and return results
    
    Args:
        query: SQL query string
        params: Query parameters (tuple or dict)
        fetch_one: Return single row
        fetch_all: Return all rows
        commit: Commit transaction
    
    Returns:
        Query results or None
    """
    connection = get_db_connection()
    if not connection:
        return None
    
    cursor = None
    try:
        cursor = connection.cursor(dictionary=True)
        cursor.execute(query, params or ())
        
        if commit:
            connection.commit()
            return cursor.lastrowid if cursor.lastrowid else cursor.rowcount
        
        if fetch_one:
            return cursor.fetchone()
        
        if fetch_all:
            return cursor.fetchall()
        
        return cursor.rowcount
        
    except mysql.connector.Error as err:
        print(f"Database error: {err}")
        if commit:
            connection.rollback()
        return None
        
    finally:
        if cursor:
            cursor.close()
        close_connection(connection)

def execute_many(query, params_list, commit=True):
    """
    Execute query multiple times with different parameters
    
    Args:
        query: SQL query string
        params_list: List of parameter tuples
        commit: Commit transaction
    
    Returns:
        Number of affected rows or None
    """
    connection = get_db_connection()
    if not connection:
        return None
    
    cursor = None
    try:
        cursor = connection.cursor()
        cursor.executemany(query, params_list)
        
        if commit:
            connection.commit()
        
        return cursor.rowcount
        
    except mysql.connector.Error as err:
        print(f"Database error: {err}")
        if commit:
            connection.rollback()
        return None
        
    finally:
        if cursor:
            cursor.close()
        close_connection(connection)

def call_procedure(procedure_name, params=None):
    """
    Call a stored procedure
    
    Args:
        procedure_name: Name of stored procedure
        params: Procedure parameters (list)
    
    Returns:
        Procedure results
    """
    connection = get_db_connection()
    if not connection:
        return None
    
    cursor = None
    try:
        cursor = connection.cursor(dictionary=True)
        
        # Build procedure call
        if params:
            placeholders = ', '.join(['%s'] * len(params))
            query = f"CALL {procedure_name}({placeholders})"
            cursor.callproc(procedure_name, params)
        else:
            cursor.callproc(procedure_name)
        
        # Fetch results
        results = []
        for result in cursor.stored_results():
            results.extend(result.fetchall())
        
        connection.commit()
        return results
        
    except mysql.connector.Error as err:
        print(f"Procedure error: {err}")
        connection.rollback()
        return None
        
    finally:
        if cursor:
            cursor.close()
        close_connection(connection)

def test_connection():
    """Test database connection"""
    connection = get_db_connection()
    if connection:
        try:
            cursor = connection.cursor()
            cursor.execute("SELECT 1")
            cursor.fetchone()
            cursor.close()
            close_connection(connection)
            return True
        except:
            return False
    return False

# Initialize pool on module import
init_connection_pool()