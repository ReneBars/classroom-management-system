-- ============================================
-- Testing and Demonstration Queries
-- ============================================

USE classroom_management;

-- ============================================
-- TEST 1: Basic Data Verification
-- Verify all tables are populated correctly
-- ============================================
SELECT 'Departments' AS table_name, COUNT(*) AS record_count FROM Department
UNION ALL
SELECT 'Buildings', COUNT(*) FROM Building
UNION ALL
SELECT 'Classrooms', COUNT(*) FROM Classroom
UNION ALL
SELECT 'Equipment', COUNT(*) FROM Equipment
UNION ALL
SELECT 'Users', COUNT(*) FROM User
UNION ALL
SELECT 'Courses', COUNT(*) FROM Course
UNION ALL
SELECT 'Time Slots', COUNT(*) FROM Time_Slot
UNION ALL
SELECT 'Semesters', COUNT(*) FROM Semester
UNION ALL
SELECT 'Class Sections', COUNT(*) FROM Class_Section
UNION ALL
SELECT 'Classroom Requests', COUNT(*) FROM Classroom_Request
UNION ALL
SELECT 'Classroom Assignments', COUNT(*) FROM Classroom_Assignment;

-- ============================================
-- TEST 2: Authentication Test
-- Verify user login (password: 'password123')
-- ============================================
SELECT 
    user_id,
    username,
    full_name,
    email,
    user_type,
    is_active,
    CASE 
        WHEN password_hash = SHA2('password123', 256) THEN 'Password Correct'
        ELSE 'Password Incorrect'
    END AS auth_status
FROM User
WHERE username = 'admin';

-- ============================================
-- TEST 3: Conflict Detection Test
-- Test the CheckClassroomConflict procedure
-- ============================================
-- Check if Engineering 101 is available on Monday 8:00-8:50 in Spring 2025
SET @has_conflict = FALSE;
CALL CheckClassroomConflict(1, 1, 3, @has_conflict);
SELECT 
    'Classroom 1 (ENG 101)' AS classroom,
    'Slot 1 (Monday 8:00-8:50)' AS time_slot,
    'Spring 2025' AS semester,
    @has_conflict AS has_conflict,
    CASE 
        WHEN @has_conflict = TRUE THEN 'Room is OCCUPIED'
        ELSE 'Room is AVAILABLE'
    END AS status;

-- ============================================
-- TEST 4: Find Available Classroom Test
-- Test the FindAvailableClassroom procedure
-- ============================================
SET @found_classroom = NULL;
CALL FindAvailableClassroom(25, 10, 3, 1, 1, @found_classroom);
SELECT 
    'Capacity: 25' AS requirement,
    'Time Slot 10 (TR 11:00-12:15)' AS time_slot,
    'Preferred: Engineering Building' AS preference,
    @found_classroom AS found_classroom_id,
    CASE 
        WHEN @found_classroom IS NOT NULL THEN 
            (SELECT CONCAT(b.building_code, ' ', c.room_number)
             FROM Classroom c
             JOIN Building b ON c.building_id = b.building_id
             WHERE c.classroom_id = @found_classroom)
        ELSE 'No classroom found'
    END AS room_location;

-- ============================================
-- TEST 5: Auto Assignment Test
-- Test automatic classroom assignment
-- ============================================
SET @success = FALSE;
SET @message = '';
CALL AutoAssignClassroom(5, 1, @success, @message);
SELECT 
    5 AS request_id,
    @success AS assignment_successful,
    @message AS result_message;

-- View the assignment result
SELECT 
    cr.request_id,
    CONCAT(c.course_number, '-', cs.section_number) AS class,
    cr.status,
    CONCAT(b.building_code, ' ', cl.room_number) AS assigned_room,
    ts.slot_name AS assigned_time
FROM Classroom_Request cr
LEFT JOIN Class_Section cs ON cr.section_id = cs.section_id
LEFT JOIN Course c ON cs.course_id = c.course_id
LEFT JOIN Classroom cl ON cr.classroom_id = cl.classroom_id
LEFT JOIN Building b ON cl.building_id = b.building_id
LEFT JOIN Time_Slot ts ON cr.slot_id = ts.slot_id
WHERE cr.request_id = 5;

-- ============================================
-- TEST 6: Process All Pending Requests
-- Test batch processing of pending requests
-- ============================================
SELECT COUNT(*) AS pending_before FROM Classroom_Request WHERE status = 'Pending';

CALL ProcessPendingRequests(3, 1);

SELECT COUNT(*) AS pending_after FROM Classroom_Request WHERE status = 'Pending';
SELECT COUNT(*) AS approved FROM Classroom_Request WHERE status = 'Approved';
SELECT COUNT(*) AS rejected FROM Classroom_Request WHERE status = 'Rejected';

-- ============================================
-- TEST 7: View Complete Class Schedule
-- Test the main schedule view
-- ============================================
SELECT 
    dept_code,
    course_number,
    section_number,
    instructor_name,
    room_location,
    day_of_week,
    TIME_FORMAT(start_time, '%h:%i %p') AS start_time,
    TIME_FORMAT(end_time, '%h:%i %p') AS end_time,
    expected_enrollment,
    room_capacity
FROM vw_class_schedule
WHERE semester_name = 'Spring' AND year = 2025
ORDER BY dept_code, course_number, section_number;

-- ============================================
-- TEST 8: Building Assignment Report
-- Test report generation by building
-- ============================================
SELECT 
    building_name,
    room_number,
    capacity,
    total_assignments,
    ROUND((total_assignments * 100.0 / (SELECT COUNT(*) FROM Time_Slot)), 2) AS utilization_percent
FROM vw_assignments_by_building
WHERE semester_name = 'Spring' AND year = 2025
ORDER BY building_name, room_number;

-- ============================================
-- TEST 9: Time Slot Usage Report
-- Test report generation by time slot
-- ============================================
SELECT 
    CASE day_of_week
        WHEN 'Monday' THEN 1
        WHEN 'Tuesday' THEN 2
        WHEN 'Wednesday' THEN 3
        WHEN 'Thursday' THEN 4
        WHEN 'Friday' THEN 5
    END AS day_order,
    day_of_week,
    TIME_FORMAT(start_time, '%h:%i %p') AS start_time,
    TIME_FORMAT(end_time, '%h:%i %p') AS end_time,
    total_classes
FROM vw_assignments_by_timeslot
WHERE semester_name = 'Spring' AND year = 2025
ORDER BY day_order, start_time;

-- ============================================
-- TEST 10: Search Functionality Tests
-- Test various search scenarios
-- ============================================

-- Search 1: Find all CS classes
SELECT course_number, section_number, instructor_name, room_location, slot_name
FROM vw_class_schedule
WHERE dept_code = 'CS' AND semester_name = 'Spring' AND year = 2025;

-- Search 2: Find all classes in Engineering Building
SELECT dept_code, course_number, section_number, room_location, slot_name
FROM vw_class_schedule
WHERE building_code = 'ENG' AND semester_name = 'Spring' AND year = 2025;

-- Search 3: Find all Monday classes
SELECT dept_code, course_number, section_number, room_location, start_time, end_time
FROM vw_class_schedule
WHERE day_of_week = 'Monday' AND semester_name = 'Spring' AND year = 2025
ORDER BY start_time;

-- Search 4: Find classes with specific equipment
SELECT DISTINCT
    cs.dept_code,
    cs.course_number,
    cs.section_number,
    cs.room_location,
    GROUP_CONCAT(e.equipment_name SEPARATOR ', ') AS equipment
FROM vw_class_schedule cs
JOIN Classroom c ON SUBSTRING_INDEX(cs.room_location, ' ', -1) = c.room_number
JOIN Classroom_Equipment ce ON c.classroom_id = ce.classroom_id
JOIN Equipment e ON ce.equipment_id = e.equipment_id
WHERE e.equipment_name IN ('Projector', 'Smart Board')
  AND cs.semester_name = 'Spring' AND cs.year = 2025
GROUP BY cs.dept_code, cs.course_number, cs.section_number, cs.room_location;

-- ============================================
-- TEST 11: Classroom Utilization Analysis
-- Test utilization calculation function
-- ============================================
SELECT 
    b.building_name,
    c.room_number,
    c.capacity,
    COUNT(DISTINCT ca.slot_id) AS slots_used,
    (SELECT COUNT(*) FROM Time_Slot) AS total_slots,
    GetClassroomUtilization(c.classroom_id, 3) AS utilization_percent
FROM Classroom c
JOIN Building b ON c.building_id = b.building_id
LEFT JOIN Classroom_Assignment ca ON c.classroom_id = ca.classroom_id 
    AND ca.semester_id = 3 AND ca.is_active = TRUE
GROUP BY c.classroom_id, b.building_name, c.room_number, c.capacity
ORDER BY utilization_percent DESC;

-- ============================================
-- TEST 12: Department Load Analysis
-- Test department load calculation function
-- ============================================
SELECT 
    d.dept_name,
    d.dept_code,
    COUNT(DISTINCT c.course_id) AS total_courses,
    COUNT(DISTINCT cs.section_id) AS total_sections,
    GetDepartmentLoad(d.dept_id, 3) AS assigned_sections
FROM Department d
LEFT JOIN Course c ON d.dept_id = c.dept_id
LEFT JOIN Class_Section cs ON c.course_id = cs.course_id AND cs.semester_id = 3
GROUP BY d.dept_id, d.dept_name, d.dept_code
ORDER BY assigned_sections DESC;

-- ============================================
-- TEST 13: Blackout Period Testing
-- Test adding blackout period and reassignment
-- ============================================
-- First, check current assignments for a classroom
SELECT 
    ca.assignment_id,
    CONCAT(c.course_number, '-', cs.section_number) AS class,
    ts.slot_name,
    ca.classroom_id
FROM Classroom_Assignment ca
JOIN Class_Section cs ON ca.section_id = cs.section_id
JOIN Course c ON cs.course_id = c.course_id
JOIN Time_Slot ts ON ca.slot_id = ts.slot_id
WHERE ca.classroom_id = 1 AND ca.semester_id = 3 AND ca.is_active = TRUE;

-- Add blackout period (this would trigger reassignment in real scenario)
-- CALL AddBlackoutPeriod(1, 1, 3, '2025-04-01', '2025-04-05', 'Testing blackout', 1);

-- ============================================
-- TEST 14: Change Assignment Testing
-- Test modifying an existing assignment
-- ============================================
-- Find an assignment to change
SELECT 
    assignment_id,
    CONCAT(c.course_number, '-', cs.section_number) AS class,
    cl.room_number AS current_room,
    ts.slot_name AS current_time
FROM Classroom_Assignment ca
JOIN Class_Section cs ON ca.section_id = cs.section_id
JOIN Course c ON cs.course_id = c.course_id
JOIN Classroom cl ON ca.classroom_id = cl.classroom_id
JOIN Time_Slot ts ON ca.slot_id = ts.slot_id
WHERE ca.is_active = TRUE
LIMIT 1;

-- Test changing assignment (uncomment to run)
-- SET @change_success = FALSE;
-- SET @change_message = '';
-- CALL ChangeClassroomAssignment(1, 3, 2, 'Testing assignment change', 1, @change_success, @change_message);
-- SELECT @change_success AS success, @change_message AS message;

-- ============================================
-- TEST 15: Conflict Report
-- Verify no double-bookings exist
-- ============================================
SELECT 
    COUNT(*) AS conflict_count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'No conflicts found - System working correctly'
        ELSE 'CONFLICTS DETECTED - Review needed'
    END AS status
FROM vw_conflict_report;

-- If conflicts exist, show details
SELECT * FROM vw_conflict_report;

-- ============================================
-- TEST 16: Data Integrity Checks
-- Verify referential integrity and constraints
-- ============================================

-- Check for orphaned records
SELECT 'Orphaned Classrooms' AS check_name, COUNT(*) AS count
FROM Classroom c
LEFT JOIN Building b ON c.building_id = b.building_id
WHERE b.building_id IS NULL

UNION ALL

SELECT 'Orphaned Sections', COUNT(*)
FROM Class_Section cs
LEFT JOIN Course c ON cs.course_id = c.course_id
WHERE c.course_id IS NULL

UNION ALL

SELECT 'Orphaned Assignments', COUNT(*)
FROM Classroom_Assignment ca
LEFT JOIN Class_Section cs ON ca.section_id = cs.section_id
WHERE cs.section_id IS NULL

UNION ALL

SELECT 'Invalid Time Slots', COUNT(*)
FROM Time_Slot
WHERE end_time <= start_time

UNION ALL

SELECT 'Capacity Violations', COUNT(*)
FROM Classroom_Assignment ca
JOIN Class_Section cs ON ca.section_id = cs.section_id
JOIN Classroom cl ON ca.classroom_id = cl.classroom_id
WHERE cs.expected_enrollment > cl.capacity;

-- ============================================
-- TEST 17: Performance Testing Query
-- Test query performance on larger datasets
-- ============================================
-- Explain plan for complex query
EXPLAIN SELECT 
    cs.dept_code,
    cs.course_number,
    cs.section_number,
    cs.room_location,
    cs.slot_name
FROM vw_class_schedule cs
WHERE cs.semester_name = 'Spring' 
  AND cs.year = 2025
  AND cs.building_code = 'ENG'
ORDER BY cs.start_time;

-- ============================================
-- TEST 18: User Access Level Testing
-- Verify role-based permissions work correctly
-- ============================================
SELECT 
    user_type,
    COUNT(*) AS user_count,
    GROUP_CONCAT(username SEPARATOR ', ') AS usernames
FROM User
WHERE is_active = TRUE
GROUP BY user_type;

-- ============================================
-- TEST 19: Equipment Matching Test
-- Verify requested equipment matches assigned rooms
-- ============================================
SELECT 
    cr.request_id,
    CONCAT(c.course_number, '-', cs.section_number) AS class,
    GROUP_CONCAT(DISTINCT e1.equipment_name ORDER BY e1.equipment_name SEPARATOR ', ') AS requested_equipment,
    GROUP_CONCAT(DISTINCT e2.equipment_name ORDER BY e2.equipment_name SEPARATOR ', ') AS room_equipment,
    CASE 
        WHEN cr.classroom_id IS NOT NULL THEN 'Check manually for match'
        ELSE 'Not yet assigned'
    END AS match_status
FROM Classroom_Request cr
JOIN Class_Section cs ON cr.section_id = cs.section_id
JOIN Course c ON cs.course_id = c.course_id
LEFT JOIN Request_Equipment re ON cr.request_id = re.request_id
LEFT JOIN Equipment e1 ON re.equipment_id = e1.equipment_id
LEFT JOIN Classroom_Equipment ce ON cr.classroom_id = ce.classroom_id
LEFT JOIN Equipment e2 ON ce.equipment_id = e2.equipment_id
WHERE cr.status = 'Approved'
GROUP BY cr.request_id, c.course_number, cs.section_number, cr.classroom_id;

-- ============================================
-- TEST 20: System Statistics Summary
-- Overall system health and usage statistics
-- ============================================
SELECT 
    'Total Departments' AS metric, COUNT(*) AS value FROM Department
UNION ALL
SELECT 'Total Buildings', COUNT(*) FROM Building
UNION ALL
SELECT 'Total Classrooms', COUNT(*) FROM Classroom
UNION ALL
SELECT 'Total Courses', COUNT(*) FROM Course
UNION ALL
SELECT 'Active Sections (Spring 2025)', COUNT(*) 
FROM Class_Section WHERE semester_id = 3
UNION ALL
SELECT 'Assigned Classes', COUNT(*) 
FROM Classroom_Assignment WHERE semester_id = 3 AND is_active = TRUE
UNION ALL
SELECT 'Pending Requests', COUNT(*) 
FROM Classroom_Request WHERE status = 'Pending'
UNION ALL
SELECT 'Average Classroom Utilization %', 
    ROUND(AVG(GetClassroomUtilization(classroom_id, 3)), 2)
FROM Classroom
UNION ALL
SELECT 'Active Blackout Periods', COUNT(*)
FROM Blackout_Period WHERE end_date >= CURDATE();

-- ============================================
-- Additional Demo: Full Schedule Report
-- Complete formatted schedule for presentation
-- ============================================
SELECT 
    CONCAT(dept_code, ' ', course_number, '-', section_number) AS 'Class',
    instructor_name AS 'Instructor',
    room_location AS 'Room',
    CONCAT(day_of_week, ' ', TIME_FORMAT(start_time, '%h:%i %p'), '-', 
           TIME_FORMAT(end_time, '%h:%i %p')) AS 'Schedule',
    CONCAT(expected_enrollment, '/', room_capacity) AS 'Enrollment'
FROM vw_class_schedule
WHERE semester_name = 'Spring' AND year = 2025
ORDER BY dept_code, course_number, section_number;