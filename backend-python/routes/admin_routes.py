"""
Admin Routes
Handles administrator operations
"""

from flask import Blueprint, request, jsonify, session
from database.db_connection import execute_query, call_procedure, get_db_connection, close_connection
from routes.auth_routes import require_role

admin_bp = Blueprint('admin', __name__)

@admin_bp.route('/stats', methods=['GET'])
@require_role('Administrator')
def get_stats():
    """
    Get dashboard statistics
    GET /api/admin/stats
    """
    try:
        stats = {}
        
        # Total classrooms
        result = execute_query("SELECT COUNT(*) as count FROM Classroom", fetch_one=True)
        stats['totalClassrooms'] = result['count'] if result else 0
        
        # Total assignments
        result = execute_query(
            "SELECT COUNT(*) as count FROM Classroom_Assignment WHERE is_active = TRUE",
            fetch_one=True
        )
        stats['totalAssignments'] = result['count'] if result else 0
        
        # Pending requests
        result = execute_query(
            "SELECT COUNT(*) as count FROM Classroom_Request WHERE status = 'Pending'",
            fetch_one=True
        )
        stats['pendingRequests'] = result['count'] if result else 0
        
        # Conflicts
        result = execute_query(
            "SELECT COUNT(*) as count FROM vw_conflict_report",
            fetch_one=True
        )
        stats['conflicts'] = result['count'] if result else 0
        
        # Utilization rate
        result = execute_query(
            """SELECT AVG(utilization) AS avg_util FROM (
                SELECT GetClassroomUtilization(classroom_id, 
                    (SELECT semester_id FROM Semester WHERE is_current = TRUE LIMIT 1)
                ) AS utilization 
                FROM Classroom
            ) AS util_data""",
            fetch_one=True
        )
        stats['utilizationRate'] = round(result['avg_util'], 2) if result and result['avg_util'] else 0
        
        return jsonify({
            'success': True,
            'stats': stats
        }), 200
        
    except Exception as e:
        print(f"Error getting stats: {e}")
        return jsonify({'error': 'Server error'}), 500

@admin_bp.route('/pending-requests', methods=['GET'])
@require_role('Administrator')
def get_pending_requests():
    """
    Get all pending requests
    GET /api/admin/pending-requests
    """
    try:
        query = """
            SELECT 
                cr.request_id,
                CONCAT(c.course_number, ' - ', c.course_name) AS course,
                d.dept_name,
                cr.required_capacity,
                ts.slot_name,
                cr.status,
                DATE_FORMAT(cr.request_date, '%%Y-%%m-%%d') AS request_date
            FROM Classroom_Request cr
            INNER JOIN Class_Section cs ON cr.section_id = cs.section_id
            INNER JOIN Course c ON cs.course_id = c.course_id
            INNER JOIN Department d ON c.dept_id = d.dept_id
            LEFT JOIN Time_Slot ts ON cr.slot_id = ts.slot_id
            WHERE cr.status = 'Pending'
            ORDER BY cr.priority DESC, cr.request_date
        """
        
        results = execute_query(query)
        
        if results is None:
            return jsonify({'error': 'Database error'}), 500
        
        requests = []
        for row in results:
            requests.append({
                'requestId': row['request_id'],
                'course': row['course'],
                'department': row['dept_name'],
                'capacity': row['required_capacity'],
                'timeSlot': row['slot_name'] or 'Not Set',
                'status': row['status'],
                'requestDate': row['request_date']
            })
        
        return jsonify({
            'success': True,
            'count': len(requests),
            'requests': requests
        }), 200
        
    except Exception as e:
        print(f"Error getting pending requests: {e}")
        return jsonify({'error': 'Server error'}), 500

@admin_bp.route('/process-requests', methods=['POST'])
@require_role('Administrator')
def process_requests():
    """
    Process all pending requests using stored procedure
    POST /api/admin/process-requests
    """
    connection = None
    try:
        user_id = session.get('user_id')
        
        # Get current semester
        semester_result = execute_query(
            "SELECT semester_id FROM Semester WHERE is_current = TRUE LIMIT 1",
            fetch_one=True
        )
        
        if not semester_result:
            return jsonify({'error': 'No current semester found'}), 400
        
        semester_id = semester_result['semester_id']
        
        # Call stored procedure
        connection = get_db_connection()
        cursor = connection.cursor()
        
        cursor.callproc('ProcessPendingRequests', [semester_id, user_id])
        connection.commit()
        
        # Get updated counts
        cursor.execute("SELECT COUNT(*) FROM Classroom_Request WHERE status = 'Approved'")
        approved = cursor.fetchone()[0]
        
        cursor.execute("SELECT COUNT(*) FROM Classroom_Request WHERE status = 'Rejected'")
        rejected = cursor.fetchone()[0]
        
        cursor.execute("SELECT COUNT(*) FROM Classroom_Request WHERE status = 'Pending'")
        pending = cursor.fetchone()[0]
        
        cursor.close()
        
        return jsonify({
            'success': True,
            'message': 'Requests processed successfully',
            'stats': {
                'approved': approved,
                'rejected': rejected,
                'pending': pending
            }
        }), 200
        
    except Exception as e:
        if connection:
            connection.rollback()
        print(f"Error processing requests: {e}")
        return jsonify({'error': f'Server error: {str(e)}'}), 500
    finally:
        if connection:
            close_connection(connection)

@admin_bp.route('/approve-request/<int:request_id>', methods=['POST'])
@require_role('Administrator')
def approve_request(request_id):
    """
    Approve a specific request
    POST /api/admin/approve-request/{id}
    """
    connection = None
    try:
        user_id = session.get('user_id')
        
        connection = get_db_connection()
        cursor = connection.cursor()
        
        # Call AutoAssignClassroom procedure
        # Note: Using OUT parameters requires special handling
        cursor.execute("SET @success = FALSE")
        cursor.execute("SET @message = ''")
        cursor.callproc('AutoAssignClassroom', [request_id, user_id, '@success', '@message'])
        
        cursor.execute("SELECT @success as success, @message as message")
        result = cursor.fetchone()
        
        connection.commit()
        cursor.close()
        
        return jsonify({
            'success': bool(result[0]),
            'message': result[1]
        }), 200
        
    except Exception as e:
        if connection:
            connection.rollback()
        print(f"Error approving request: {e}")
        return jsonify({'error': 'Server error'}), 500
    finally:
        if connection:
            close_connection(connection)

@admin_bp.route('/reject-request/<int:request_id>', methods=['POST'])
@require_role('Administrator')
def reject_request(request_id):
    """
    Reject a specific request
    POST /api/admin/reject-request/{id}
    """
    try:
        query = "UPDATE Classroom_Request SET status = 'Rejected' WHERE request_id = %s"
        affected = execute_query(query, (request_id,), commit=True)
        
        if affected and affected > 0:
            return jsonify({
                'success': True,
                'message': 'Request rejected'
            }), 200
        else:
            return jsonify({'error': 'Request not found'}), 404
            
    except Exception as e:
        print(f"Error rejecting request: {e}")
        return jsonify({'error': 'Server error'}), 500

@admin_bp.route('/utilization', methods=['GET'])
@require_role('Administrator')
def get_utilization():
    """
    Get classroom utilization report
    GET /api/admin/utilization
    """
    try:
        query = """
            SELECT 
                b.building_name,
                c.room_number,
                c.capacity,
                COUNT(DISTINCT ca.slot_id) AS slots_used,
                (SELECT COUNT(*) FROM Time_Slot) AS total_slots,
                GetClassroomUtilization(c.classroom_id, 
                    (SELECT semester_id FROM Semester WHERE is_current = TRUE LIMIT 1)
                ) AS utilization_percent
            FROM Classroom c
            JOIN Building b ON c.building_id = b.building_id
            LEFT JOIN Classroom_Assignment ca ON c.classroom_id = ca.classroom_id 
                AND ca.is_active = TRUE
            GROUP BY c.classroom_id, b.building_name, c.room_number, c.capacity
            ORDER BY utilization_percent DESC
        """
        
        results = execute_query(query)
        
        if results is None:
            return jsonify({'error': 'Database error'}), 500
        
        utilization = []
        for row in results:
            utilization.append({
                'building': row['building_name'],
                'room': row['room_number'],
                'capacity': row['capacity'],
                'slotsUsed': row['slots_used'],
                'totalSlots': row['total_slots'],
                'utilizationPercent': round(float(row['utilization_percent']), 2)
            })
        
        return jsonify({
            'success': True,
            'count': len(utilization),
            'utilization': utilization
        }), 200
        
    except Exception as e:
        print(f"Error getting utilization: {e}")
        return jsonify({'error': 'Server error'}), 500