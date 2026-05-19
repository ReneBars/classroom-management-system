-- ============================================
-- Views and Common Queries
-- ============================================

USE classroom_management;

-- ============================================
-- VIEW: Complete Class Schedule
-- Shows all assigned classes with full details
-- ============================================
CREATE OR REPLACE VIEW vw_class_schedule AS
SELECT 
    ca.assignment_id,
    d.dept_code,
    c.course_number,
    c.course_name,
    cs.section_number,
    cs.instructor_name,
    cs.expected_enrollment,
    b.building_name,
    b.building_code,
    cr.room_number,
    CONCAT(b.building_code, ' ', cr.room_number) AS room_location,
    cr.capacity AS room_capacity,
    ts.day_of_week,
    ts.start_time,
    ts.end_time,
    ts.slot_name,
    s.semester_name,
    s.year,
    ca.is_active
FROM Classroom_Assignment ca
INNER JOIN Class_Section cs ON ca.section_id = cs.section_id
INNER JOIN Course c ON cs.course_id = c.course_id
INNER JOIN Department d ON c.dept_id = d.dept_id
INNER JOIN Classroom cr ON ca.classroom_id = cr.classroom_id
INNER JOIN Building b ON cr.building_id = b.building_id
INNER JOIN Time_Slot ts ON ca.slot_id = ts.slot_id
INNER JOIN Semester s ON ca.semester_id = s.semester_id
WHERE ca.is_active = TRUE;

-- ============================================
-- VIEW: Room Assignment by Building
-- Groups assignments by building for reports
-- ============================================
CREATE OR REPLACE VIEW vw_assignments_by_building AS
SELECT 
    b.building_id,
    b.building_name,
    b.building_code,
    cr.room_number,
    cr.capacity,
    COUNT(DISTINCT ca.assignment_id) AS total_assignments,
    s.semester_name,
    s.year
FROM Building b
LEFT JOIN Classroom cr ON b.building_id = cr.building_id
LEFT JOIN Classroom_Assignment ca ON cr.classroom_id = ca.classroom_id AND ca.is_active = TRUE
LEFT JOIN Semester s ON ca.semester_id = s.semester_id
GROUP BY b.building_id, b.building_name, b.building_code, cr.room_number, 
         cr.capacity, s.semester_name, s.year
ORDER BY b.building_name, cr.room_number;

-- ============================================
-- VIEW: Room Assignment by Time Slot
-- Groups assignments by time slot for reports
-- ============================================
CREATE OR REPLACE VIEW vw_assignments_by_timeslot AS
SELECT 
    ts.slot_id,
    ts.day_of_week,
    ts.start_time,
    ts.end_time,
    ts.slot_name,
    COUNT(DISTINCT ca.assignment_id) AS total_classes,
    s.semester_name,
    s.year
FROM Time_Slot ts
LEFT JOIN Classroom_Assignment ca ON ts.slot_id = ca.slot_id AND ca.is_active = TRUE
LEFT JOIN Semester s ON ca.semester_id = s.semester_id
GROUP BY ts.slot_id, ts.day_of_week, ts.start_time, ts.end_time, 
         ts.slot_name, s.semester_name, s.year
ORDER BY ts.day_of_week, ts.start_time;

-- ============================================
-- VIEW: Department Classroom Requests
-- Shows all requests with status for departments
-- ============================================
CREATE OR REPLACE VIEW vw_department_requests AS
SELECT 
    cr.request_id,
    d.dept_name,
    d.dept_code,
    c.course_number,
    cs.section_number,
    cs.instructor_name,
    cr.required_capacity,
    b.building_name AS preferred_building,
    ts.slot_name AS preferred_time,
    cl.room_number AS assigned_room,
    cr.status,
    cr.request_date,
    cr.notes,
    s.semester_name,
    s.year
FROM Classroom_Request cr
INNER JOIN Class_Section cs ON cr.section_id = cs.section_id
INNER JOIN Course c ON cs.course_id = c.course_id
INNER JOIN Department d ON c.dept_id = d.dept_id
INNER JOIN Semester s ON cs.semester_id = s.semester_id
LEFT JOIN Building b ON cr.preferred_building_id = b.building_id
LEFT JOIN Time_Slot ts ON cr.slot_id = ts.slot_id
LEFT JOIN Classroom cl ON cr.classroom_id = cl.classroom_id;

-- ============================================
-- VIEW: Available Classrooms
-- Shows classrooms with availability information
-- ============================================
CREATE OR REPLACE VIEW vw_classroom_availability AS
SELECT 
    cr.classroom_id,
    b.building_name,
    b.building_code,
    cr.room_number,
    CONCAT(b.building_code, ' ', cr.room_number) AS room_location,
    cr.capacity,
    cr.room_type,
    GROUP_CONCAT(DISTINCT e.equipment_name ORDER BY e.equipment_name SEPARATOR ', ') AS equipment,
    COUNT(DISTINCT ca.assignment_id) AS current_assignments,
    (SELECT COUNT(DISTINCT slot_id) FROM Time_Slot) - 
    COUNT(DISTINCT ca.slot_id) AS available_slots
FROM Classroom cr
INNER JOIN Building b ON cr.building_id = b.building_id
LEFT JOIN Classroom_Equipment ce ON cr.classroom_id = ce.classroom_id
LEFT JOIN Equipment e ON ce.equipment_id = e.equipment_id
LEFT JOIN Classroom_Assignment ca ON cr.classroom_id = ca.classroom_id 
    AND ca.is_active = TRUE 
    AND ca.semester_id = (SELECT semester_id FROM Semester WHERE is_current = TRUE LIMIT 1)
GROUP BY cr.classroom_id, b.building_name, b.building_code, cr.room_number, 
         cr.capacity, cr.room_type;

-- ============================================
-- VIEW: Conflict Report
-- Shows potential scheduling conflicts
-- ============================================
CREATE OR REPLACE VIEW vw_conflict_report AS
SELECT 
    ca1.assignment_id AS assignment1_id,
    ca2.assignment_id AS assignment2_id,
    cr.room_number,
    b.building_name,
    ts.slot_name,
    c1.course_number AS course1,
    c2.course_number AS course2,
    cs1.section_number AS section1,
    cs2.section_number AS section2,
    'Same Room, Same Time' AS conflict_type
FROM Classroom_Assignment ca1
INNER JOIN Classroom_Assignment ca2 ON 
    ca1.classroom_id = ca2.classroom_id AND
    ca1.slot_id = ca2.slot_id AND
    ca1.semester_id = ca2.semester_id AND
    ca1.assignment_id < ca2.assignment_id AND
    ca1.is_active = TRUE AND
    ca2.is_active = TRUE
INNER JOIN Classroom cr ON ca1.classroom_id = cr.classroom_id
INNER JOIN Building b ON cr.building_id = b.building_id
INNER JOIN Time_Slot ts ON ca1.slot_id = ts.slot_id
INNER JOIN Class_Section cs1 ON ca1.section_id = cs1.section_id
INNER JOIN Class_Section cs2 ON ca2.section_id = cs2.section_id
INNER JOIN Course c1 ON cs1.course_id = c1.course_id
INNER JOIN Course c2 ON cs2.course_id = c2.course_id;

-- ============================================
-- COMMON QUERY 1: Search Classes by Multiple Criteria
-- Students can use this to find classes
-- ============================================
-- Example: Search by department, building, and time
/*
SELECT * FROM vw_class_schedule
WHERE dept_code = 'CS'
  AND building_code = 'ENG'
  AND day_of_week = 'Monday'
  AND semester_name = 'Spring'
  AND year = 2025
ORDER BY start_time;
*/

-- ============================================
-- COMMON QUERY 2: Room Assignment Report by Building
-- For administrators and department secretaries
-- ============================================
/*
SELECT 
    building_name,
    room_number,
    room_capacity,
    dept_code,
    course_number,
    section_number,
    instructor_name,
    slot_name,
    day_of_week,
    start_time,
    end_time
FROM vw_class_schedule
WHERE semester_name = 'Spring' 
  AND year = 2025
ORDER BY building_name, room_number, day_of_week, start_time;
*/

-- ============================================
-- COMMON QUERY 3: Room Assignment Report by Time Slot
-- Shows what's happening at each time slot
-- ============================================
/*
SELECT 
    day_of_week,
    start_time,
    end_time,
    slot_name,
    building_name,
    room_number,
    dept_code,
    course_number,
    section_number,
    instructor_name,
    expected_enrollment
FROM vw_class_schedule
WHERE semester_name = 'Spring' 
  AND year = 2025
ORDER BY day_of_week, start_time, building_name, room_number;
*/

-- ============================================
-- COMMON QUERY 4: Department Course Schedule
-- Shows all courses for a specific department
-- ============================================
/*
SELECT 
    course_number,
    course_name,
    section_number,
    instructor_name,
    room_location,
    slot_name,
    day_of_week,
    start_time,
    end_time
FROM vw_class_schedule
WHERE dept_code = 'CS'
  AND semester_name = 'Spring'
  AND year = 2025
ORDER BY course_number, section_number;
*/

-- ============================================
-- COMMON QUERY 5: Classroom Utilization Report
-- Shows how well classrooms are being utilized
-- ============================================
/*
SELECT 
    building_name,
    room_number,
    capacity,
    equipment,
    current_assignments,
    available_slots,
    ROUND((current_assignments * 100.0) / 
          (SELECT COUNT(DISTINCT slot_id) FROM Time_Slot), 2) AS utilization_percent
FROM vw_classroom_availability
ORDER BY utilization_percent DESC, building_name, room_number;
*/

-- ============================================
-- COMMON QUERY 6: Pending Requests Report
-- Shows all pending classroom requests
-- ============================================
/*
SELECT 
    dept_name,
    course_number,
    section_number,
    instructor_name,
    required_capacity,
    preferred_building,
    preferred_time,
    request_date,
    notes
FROM vw_department_requests
WHERE status = 'Pending'
  AND semester_name = 'Spring'
  AND year = 2025
ORDER BY request_date;
*/

-- ============================================
-- COMMON QUERY 7: Equipment Availability Search
-- Find classrooms with specific equipment
-- ============================================
/*
SELECT DISTINCT
    c.classroom_id,
    b.building_name,
    c.room_number,
    c.capacity,
    c.room_type,
    GROUP_CONCAT(DISTINCT e.equipment_name ORDER BY e.equipment_name SEPARATOR ', ') AS all_equipment
FROM Classroom c
INNER JOIN Building b ON c.building_id = b.building_id
INNER JOIN Classroom_Equipment ce ON c.classroom_id = ce.classroom_id
INNER JOIN Equipment e ON ce.equipment_id = e.equipment_id
WHERE c.classroom_id IN (
    SELECT ce2.classroom_id
    FROM Classroom_Equipment ce2
    INNER JOIN Equipment e2 ON ce2.equipment_id = e2.equipment_id
    WHERE e2.equipment_name IN ('Projector', 'Smart Board')
    GROUP BY ce2.classroom_id
    HAVING COUNT(DISTINCT e2.equipment_name) = 2
)
GROUP BY c.classroom_id, b.building_name, c.room_number, c.capacity, c.room_type
ORDER BY b.building_name, c.room_number;
*/

-- ============================================
-- COMMON QUERY 8: Instructor Schedule
-- Shows all classes for a specific instructor
-- ============================================
/*
SELECT 
    course_number,
    course_name,
    section_number,
    room_location,
    day_of_week,
    start_time,
    end_time,
    expected_enrollment
FROM vw_class_schedule
WHERE instructor_name = 'Dr. Smith'
  AND semester_name = 'Spring'
  AND year = 2025
ORDER BY day_of_week, start_time;
*/

-- ============================================
-- COMMON QUERY 9: Blackout Periods Report
-- Shows all active blackout periods
-- ============================================
/*
SELECT 
    b.building_name,
    c.room_number,
    ts.slot_name,
    ts.day_of_week,
    ts.start_time,
    ts.end_time,
    bp.start_date,
    bp.end_date,
    bp.reason,
    s.semester_name,
    s.year
FROM Blackout_Period bp
INNER JOIN Classroom c ON bp.classroom_id = c.classroom_id
INNER JOIN Building b ON c.building_id = b.building_id
INNER JOIN Time_Slot ts ON bp.slot_id = ts.slot_id
LEFT JOIN Semester s ON bp.semester_id = s.semester_id
WHERE bp.end_date >= CURDATE()
ORDER BY bp.start_date, b.building_name, c.room_number;
*/

-- ============================================
-- COMMON QUERY 10: Assignment History
-- Tracks changes to classroom assignments
-- ============================================
/*
SELECT 
    c1.course_number,
    cs.section_number,
    CONCAT(b1.building_code, ' ', cr1.room_number) AS old_room,
    CONCAT(b2.building_code, ' ', cr2.room_number) AS new_room,
    ts1.slot_name AS old_time,
    ts2.slot_name AS new_time,
    ah.change_reason,
    u.full_name AS changed_by,
    ah.change_date
FROM Assignment_History ah
INNER JOIN Class_Section cs ON ah.section_id = cs.section_id
INNER JOIN Course c1 ON cs.course_id = c1.course_id
LEFT JOIN Classroom cr1 ON ah.old_classroom_id = cr1.classroom_id
LEFT JOIN Building b1 ON cr1.building_id = b1.building_id
LEFT JOIN Classroom cr2 ON ah.new_classroom_id = cr2.classroom_id
LEFT JOIN Building b2 ON cr2.building_id = b2.building_id
LEFT JOIN Time_Slot ts1 ON ah.old_slot_id = ts1.slot_id
LEFT JOIN Time_Slot ts2 ON ah.new_slot_id = ts2.slot_id
LEFT JOIN User u ON ah.changed_by = u.user_id
ORDER BY ah.change_date DESC;
*/