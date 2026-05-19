"""
Secretary Routes
Handles classroom requests for department secretaries
"""

from flask import Blueprint, request, jsonify, session
from database.db_connection import execute_query, get_db_connection, close_connection
from routes.auth_routes import require_auth, require_role

secretary_bp = Blueprint('secretary', __name__)

@secretary_bp.route('/requests', methods=['GET'])
@require_role('Secretary', 'Administrator')
def get_requests():
    """
    Get all requests for secretary's department
    GET /api/secretary/requests
    """
    try:
        dept_id = session.get('dept_id')
        user_type = session.get('user_type')
        
        # For administrators without a dept_id, show all requests
        if user_type == 'Administrator' and not dept_id:
            query = """
                SELECT 
                    cr.request_id,
                    c.course_number,
                    cs.section_number,
                    cs.instructor_name,
                    cr.required_capacity,
                    CONCAT(IFNULL(b.building_code, ''), ' ', IFNULL(cl.room_number, '')) AS assigned_room,
                    ts.slot_name,
                    cr.status,
                    DATE_FORMAT(cr.request_date, '%%Y-%%m-%%d %%H:%%i') AS request_date
                FROM Classroom_Request cr
                INNER JOIN Class_Section cs ON cr.section_id = cs.section_id
                INNER JOIN Course c ON cs.course_id = c.course_id
                LEFT JOIN Classroom cl ON cr.classroom_id = cl.classroom_id
                LEFT JOIN Building b ON cl.building_id = b.building_id
                LEFT JOIN Time_Slot ts ON cr.slot_id = ts.slot_id
                ORDER BY cr.request_date DESC
            """
            results = execute_query(query)
        else:
            if not dept_id:
                return jsonify({'error': 'Department ID not found in session'}), 400
            
            query = """
                SELECT 
                    cr.request_id,
                    c.course_number,
                    cs.section_number,
                    cs.instructor_name,
                    cr.required_capacity,
                    CONCAT(IFNULL(b.building_code, ''), ' ', IFNULL(cl.room_number, '')) AS assigned_room,
                    ts.slot_name,
                    cr.status,
                    DATE_FORMAT(cr.request_date, '%%Y-%%m-%%d %%H:%%i') AS request_date
                FROM Classroom_Request cr
                INNER JOIN Class_Section cs ON cr.section_id = cs.section_id
                INNER JOIN Course c ON cs.course_id = c.course_id
                LEFT JOIN Classroom cl ON cr.classroom_id = cl.classroom_id
                LEFT JOIN Building b ON cl.building_id = b.building_id
                LEFT JOIN Time_Slot ts ON cr.slot_id = ts.slot_id
                WHERE c.dept_id = %s
                ORDER BY cr.request_date DESC
            """
            results = execute_query(query, (dept_id,))
        
        if results is None:
            return jsonify({'error': 'Database error'}), 500
        
        requests = []
        for row in results:
            requests.append({
                'requestId': row['request_id'],
                'courseNumber': row['course_number'],
                'section': row['section_number'],
                'instructor': row['instructor_name'],
                'capacity': row['required_capacity'],
                'assignedRoom': row['assigned_room'].strip() if row['assigned_room'] else 'Not Assigned',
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
        print(f"Error getting requests: {e}")
        return jsonify({'error': f'Server error: {str(e)}'}), 500

@secretary_bp.route('/requests', methods=['POST'])
@require_role('Secretary', 'Administrator')
def create_request():
    """
    Submit new classroom request
    POST /api/secretary/requests
    Body: {
        "courseNumber": "CS440",
        "sectionNumber": "01",
        "instructor": "Dr. Smith",
        "capacity": 30,
        "preferredBuilding": 1,
        "timeSlot": 5
    }
    """
    connection = None
    cursor = None
    try:
        data = request.get_json()
        
        if not data:
            return jsonify({'error': 'No JSON data received'}), 400
        
        user_id = session.get('user_id')
        dept_id = session.get('dept_id')
        user_type = session.get('user_type')
        
        print(f"Creating request - User: {user_id}, Dept: {dept_id}, Type: {user_type}")
        print(f"Request data: {data}")
        
        # For administrators without a dept_id, use CS department (dept_id=1) as default
        if user_type == 'Administrator' and not dept_id:
            dept_id = 1  # Default to Computer Science department
            print(f"Admin user - defaulting to dept_id: {dept_id}")
        
        if not dept_id:
            return jsonify({'error': 'Department ID not found. Please log in as a department secretary.'}), 400
        
        if not user_id:
            return jsonify({'error': 'User ID not found in session. Please log in again.'}), 401
        
        # Validate required fields
        required = ['courseNumber', 'sectionNumber', 'capacity']
        for field in required:
            if field not in data or data[field] is None or data[field] == '':
                return jsonify({'error': f'{field} is required'}), 400
        
        course_number = str(data['courseNumber']).strip()
        section_number = str(data['sectionNumber']).strip()
        instructor = str(data.get('instructor', 'TBA')).strip() or 'TBA'
        
        try:
            capacity = int(data['capacity'])
        except (ValueError, TypeError):
            return jsonify({'error': 'Capacity must be a valid number'}), 400
        
        if capacity < 1:
            return jsonify({'error': 'Capacity must be at least 1'}), 400
        
        # Handle optional fields - convert empty strings and 0 to None
        preferred_building = data.get('preferredBuilding')
        if preferred_building in [None, '', 0, '0']:
            preferred_building = None
        else:
            try:
                preferred_building = int(preferred_building)
            except (ValueError, TypeError):
                preferred_building = None
        
        time_slot = data.get('timeSlot')
        if time_slot in [None, '', 0, '0']:
            time_slot = None
        else:
            try:
                time_slot = int(time_slot)
            except (ValueError, TypeError):
                time_slot = None
        
        print(f"Parsed values - Course: {course_number}, Section: {section_number}, Instructor: {instructor}, Capacity: {capacity}, Building: {preferred_building}, Slot: {time_slot}")
        
        connection = get_db_connection()
        if not connection:
            return jsonify({'error': 'Database connection failed'}), 500
            
        cursor = connection.cursor(dictionary=True)
        
        # Get or create course
        cursor.execute(
            "SELECT course_id FROM Course WHERE course_number = %s AND dept_id = %s",
            (course_number, dept_id)
        )
        course = cursor.fetchone()
        
        if course:
            course_id = course['course_id']
            print(f"Found existing course: {course_id}")
        else:
            cursor.execute(
                "INSERT INTO Course (course_number, course_name, dept_id) VALUES (%s, %s, %s)",
                (course_number, f"Course {course_number}", dept_id)
            )
            course_id = cursor.lastrowid
            print(f"Created new course: {course_id}")
        
        # Get current semester
        cursor.execute("SELECT semester_id FROM Semester WHERE is_current = TRUE LIMIT 1")
        semester = cursor.fetchone()
        
        if not semester:
            return jsonify({'error': 'No current semester found. Please contact administrator.'}), 400
        
        semester_id = semester['semester_id']
        print(f"Using semester: {semester_id}")
        
        # Check if section already exists
        cursor.execute(
            """SELECT section_id FROM Class_Section 
               WHERE course_id = %s AND section_number = %s AND semester_id = %s""",
            (course_id, section_number, semester_id)
        )
        existing_section = cursor.fetchone()
        
        if existing_section:
            # Section already exists - check if it has a pending request
            cursor.execute(
                """SELECT request_id, status FROM Classroom_Request 
                   WHERE section_id = %s ORDER BY request_date DESC LIMIT 1""",
                (existing_section['section_id'],)
            )
            existing_request = cursor.fetchone()
            
            if existing_request:
                return jsonify({
                    'error': f'A request already exists for {course_number} Section {section_number} (Status: {existing_request["status"]})'
                }), 400
            
            # Use existing section
            section_id = existing_section['section_id']
            print(f"Using existing section: {section_id}")
        else:
            # Create new class section
            cursor.execute(
                """INSERT INTO Class_Section 
                   (course_id, section_number, semester_id, instructor_name, expected_enrollment)
                   VALUES (%s, %s, %s, %s, %s)""",
                (course_id, section_number, semester_id, instructor, capacity)
            )
            section_id = cursor.lastrowid
            print(f"Created new section: {section_id}")
        
        # Create classroom request
        cursor.execute(
            """INSERT INTO Classroom_Request 
               (section_id, requested_by, required_capacity, preferred_building_id, slot_id, status, priority)
               VALUES (%s, %s, %s, %s, %s, 'Pending', 5)""",
            (section_id, user_id, capacity, preferred_building, time_slot)
        )
        request_id = cursor.lastrowid
        print(f"Created request: {request_id}")
        
        connection.commit()
        
        return jsonify({
            'success': True,
            'requestId': request_id,
            'message': 'Request submitted successfully'
        }), 201
        
    except Exception as e:
        if connection:
            connection.rollback()
        print(f"Error creating request: {e}")
        import traceback
        traceback.print_exc()
        return jsonify({'error': f'Server error: {str(e)}'}), 500
    finally:
        if cursor:
            cursor.close()
        if connection:
            close_connection(connection)

@secretary_bp.route('/requests/<int:request_id>', methods=['DELETE'])
@require_role('Secretary', 'Administrator')
def cancel_request(request_id):
    """
    Cancel a pending request
    DELETE /api/secretary/requests/{id}
    """
    try:
        # First check if the request exists and is pending
        check_query = "SELECT status FROM Classroom_Request WHERE request_id = %s"
        result = execute_query(check_query, (request_id,), fetch_one=True)
        
        if not result:
            return jsonify({'error': 'Request not found'}), 404
        
        if result['status'] != 'Pending':
            return jsonify({'error': f'Cannot cancel request with status: {result["status"]}'}), 400
        
        # Delete the request
        query = "DELETE FROM Classroom_Request WHERE request_id = %s AND status = 'Pending'"
        affected = execute_query(query, (request_id,), commit=True)
        
        if affected and affected > 0:
            return jsonify({
                'success': True,
                'message': 'Request cancelled successfully'
            }), 200
        else:
            return jsonify({'error': 'Failed to cancel request'}), 500
            
    except Exception as e:
        print(f"Error cancelling request: {e}")
        return jsonify({'error': f'Server error: {str(e)}'}), 500

@secretary_bp.route('/stats', methods=['GET'])
@require_role('Secretary', 'Administrator')
def get_stats():
    """
    Get statistics for secretary's department
    GET /api/secretary/stats
    """
    try:
        dept_id = session.get('dept_id')
        user_type = session.get('user_type')
        
        # For administrators without a dept_id, show all stats
        if user_type == 'Administrator' and not dept_id:
            query = """
                SELECT 
                    COUNT(*) AS total,
                    SUM(CASE WHEN cr.status = 'Approved' THEN 1 ELSE 0 END) AS approved,
                    SUM(CASE WHEN cr.status = 'Pending' THEN 1 ELSE 0 END) AS pending,
                    SUM(CASE WHEN cr.status = 'Rejected' THEN 1 ELSE 0 END) AS rejected
                FROM Classroom_Request cr
            """
            result = execute_query(query, fetch_one=True)
        else:
            if not dept_id:
                return jsonify({'error': 'Department ID not found'}), 400
            
            query = """
                SELECT 
                    COUNT(*) AS total,
                    SUM(CASE WHEN cr.status = 'Approved' THEN 1 ELSE 0 END) AS approved,
                    SUM(CASE WHEN cr.status = 'Pending' THEN 1 ELSE 0 END) AS pending,
                    SUM(CASE WHEN cr.status = 'Rejected' THEN 1 ELSE 0 END) AS rejected
                FROM Classroom_Request cr
                INNER JOIN Class_Section cs ON cr.section_id = cs.section_id
                INNER JOIN Course c ON cs.course_id = c.course_id
                WHERE c.dept_id = %s
            """
            result = execute_query(query, (dept_id,), fetch_one=True)
        
        if result:
            return jsonify({
                'success': True,
                'stats': {
                    'total': int(result['total'] or 0),
                    'approved': int(result['approved'] or 0),
                    'pending': int(result['pending'] or 0),
                    'rejected': int(result['rejected'] or 0)
                }
            }), 200
        else:
            return jsonify({
                'success': True,
                'stats': {
                    'total': 0,
                    'approved': 0,
                    'pending': 0,
                    'rejected': 0
                }
            }), 200
            
    except Exception as e:
        print(f"Error getting stats: {e}")
        return jsonify({'error': f'Server error: {str(e)}'}), 500