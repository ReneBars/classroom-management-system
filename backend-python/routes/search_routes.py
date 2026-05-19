"""
Search Routes
Handles class schedule search (public access)
"""

from flask import Blueprint, request, jsonify
from database.db_connection import execute_query

search_bp = Blueprint('search', __name__)

@search_bp.route('/', methods=['GET'])
def search_classes():
    """
    Search class schedules
    GET /api/search?courseNumber=CS440&department=CS&building=ENG&day=Monday&instructor=Smith&semester=Spring 2025
    """
    try:
        # Get search parameters
        course_number = request.args.get('courseNumber', '').strip()
        department = request.args.get('department', '').strip()
        building = request.args.get('building', '').strip()
        day_of_week = request.args.get('dayOfWeek', '').strip()
        instructor = request.args.get('instructor', '').strip()
        semester = request.args.get('semester', 'Spring 2025').strip()
        
        # Build dynamic query - get raw time values, we'll format in Python
        query = """
            SELECT 
                dept_code,
                course_number,
                course_name,
                section_number,
                instructor_name,
                room_location,
                building_code,
                day_of_week,
                start_time,
                end_time,
                expected_enrollment,
                room_capacity,
                semester_name,
                year
            FROM vw_class_schedule
            WHERE 1=1
        """
        
        params = []
        
        if course_number:
            query += " AND course_number LIKE %s"
            params.append(f"%{course_number}%")
        
        if department:
            query += " AND dept_code = %s"
            params.append(department)
        
        if building:
            query += " AND building_code = %s"
            params.append(building)
        
        if day_of_week:
            query += " AND day_of_week = %s"
            params.append(day_of_week)
        
        if instructor:
            query += " AND instructor_name LIKE %s"
            params.append(f"%{instructor}%")
        
        if semester:
            parts = semester.split()
            if len(parts) == 2:
                query += " AND semester_name = %s AND year = %s"
                params.extend([parts[0], int(parts[1])])
        
        query += " ORDER BY dept_code, course_number, section_number, day_of_week, start_time"
        
        # Execute query
        results = execute_query(query, tuple(params) if params else None)
        
        if results is None:
            return jsonify({'error': 'Database error'}), 500
        
        # Format results
        classes = []
        for row in results:
            # Format time in Python instead of SQL
            start_time = format_time(row['start_time'])
            end_time = format_time(row['end_time'])
            
            classes.append({
                'deptCode': row['dept_code'],
                'courseNumber': row['course_number'],
                'courseName': row['course_name'],
                'section': row['section_number'],
                'instructor': row['instructor_name'],
                'room': row['room_location'],
                'building': row['building_code'],
                'day': row['day_of_week'],
                'startTime': start_time,
                'endTime': end_time,
                'enrollment': row['expected_enrollment'],
                'capacity': row['room_capacity'],
                'semester': f"{row['semester_name']} {row['year']}"
            })
        
        return jsonify({
            'success': True,
            'count': len(classes),
            'results': classes
        }), 200
        
    except Exception as e:
        print(f"Search error: {e}")
        import traceback
        traceback.print_exc()
        return jsonify({'error': f'Server error: {str(e)}'}), 500


def format_time(time_value):
    """
    Format a time value to 12-hour format with AM/PM
    Handles timedelta, time, and string inputs
    """
    if time_value is None:
        return 'TBA'
    
    try:
        # If it's a timedelta (common with MySQL TIME columns)
        if hasattr(time_value, 'total_seconds'):
            total_seconds = int(time_value.total_seconds())
            hours = total_seconds // 3600
            minutes = (total_seconds % 3600) // 60
        # If it's a time object
        elif hasattr(time_value, 'hour'):
            hours = time_value.hour
            minutes = time_value.minute
        # If it's a string like "08:00:00"
        elif isinstance(time_value, str):
            parts = time_value.split(':')
            hours = int(parts[0])
            minutes = int(parts[1])
        else:
            return str(time_value)
        
        # Convert to 12-hour format
        period = 'AM' if hours < 12 else 'PM'
        display_hour = hours % 12
        if display_hour == 0:
            display_hour = 12
        
        return f"{display_hour}:{minutes:02d} {period}"
    except Exception as e:
        print(f"Time format error: {e} for value: {time_value}")
        return str(time_value)


@search_bp.route('/buildings', methods=['GET'])
def get_buildings():
    """Get list of all buildings"""
    try:
        query = "SELECT building_id, building_name, building_code FROM Building ORDER BY building_name"
        results = execute_query(query)
        
        if results is None:
            return jsonify({'error': 'Database error'}), 500
        
        buildings = []
        for row in results:
            buildings.append({
                'id': row['building_id'],
                'name': row['building_name'],
                'code': row['building_code']
            })
        
        return jsonify({'success': True, 'buildings': buildings}), 200
    except Exception as e:
        print(f"Error: {e}")
        return jsonify({'error': 'Server error'}), 500

@search_bp.route('/departments', methods=['GET'])
def get_departments():
    """Get list of all departments"""
    try:
        query = "SELECT dept_id, dept_name, dept_code FROM Department ORDER BY dept_name"
        results = execute_query(query)
        
        if results is None:
            return jsonify({'error': 'Database error'}), 500
        
        departments = []
        for row in results:
            departments.append({
                'id': row['dept_id'],
                'name': row['dept_name'],
                'code': row['dept_code']
            })
        
        return jsonify({'success': True, 'departments': departments}), 200
    except Exception as e:
        print(f"Error: {e}")
        return jsonify({'error': 'Server error'}), 500

@search_bp.route('/time-slots', methods=['GET'])
def get_time_slots():
    """Get list of all time slots"""
    try:
        query = """
            SELECT DISTINCT slot_id, slot_name, day_of_week, start_time, end_time
            FROM Time_Slot
            ORDER BY 
                FIELD(day_of_week, 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'),
                start_time
        """
        results = execute_query(query)
        
        if results is None:
            return jsonify({'error': 'Database error'}), 500
        
        slots = []
        for row in results:
            slots.append({
                'id': row['slot_id'],
                'name': row['slot_name'],
                'day': row['day_of_week'],
                'startTime': format_time(row['start_time']),
                'endTime': format_time(row['end_time'])
            })
        
        return jsonify({'success': True, 'timeSlots': slots}), 200
    except Exception as e:
        print(f"Error: {e}")
        import traceback
        traceback.print_exc()
        return jsonify({'error': 'Server error'}), 500