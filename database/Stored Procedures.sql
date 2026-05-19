-- ============================================
-- Stored Procedures and Functions
-- Business Logic for Classroom Management
-- ============================================

USE classroom_management;

DELIMITER //

-- ============================================
-- Procedure: Check for Conflicts
-- Checks if a classroom is available at a specific time slot
-- ============================================
CREATE PROCEDURE CheckClassroomConflict(
    IN p_classroom_id INT,
    IN p_slot_id INT,
    IN p_semester_id INT,
    OUT p_has_conflict BOOLEAN
)
BEGIN
    DECLARE conflict_count INT;
    
    -- Check for existing assignments
    SELECT COUNT(*) INTO conflict_count
    FROM Classroom_Assignment
    WHERE classroom_id = p_classroom_id
      AND slot_id = p_slot_id
      AND semester_id = p_semester_id
      AND is_active = TRUE;
    
    -- Check for blackout periods
    IF conflict_count = 0 THEN
        SELECT COUNT(*) INTO conflict_count
        FROM Blackout_Period bp
        INNER JOIN Time_Slot ts ON bp.slot_id = ts.slot_id
        WHERE bp.classroom_id = p_classroom_id
          AND bp.slot_id = p_slot_id
          AND (bp.semester_id = p_semester_id OR bp.semester_id IS NULL)
          AND CURDATE() BETWEEN bp.start_date AND bp.end_date;
    END IF;
    
    SET p_has_conflict = (conflict_count > 0);
END //

-- ============================================
-- Procedure: Find Available Classroom
-- Finds an available classroom matching requirements
-- ============================================
CREATE PROCEDURE FindAvailableClassroom(
    IN p_required_capacity INT,
    IN p_slot_id INT,
    IN p_semester_id INT,
    IN p_preferred_building_id INT,
    IN p_dept_id INT,
    OUT p_classroom_id INT
)
BEGIN
    DECLARE has_conflict BOOLEAN;
    DECLARE done INT DEFAULT FALSE;
    DECLARE temp_classroom_id INT;
    
    DECLARE classroom_cursor CURSOR FOR
        SELECT c.classroom_id
        FROM Classroom c
        WHERE c.capacity >= p_required_capacity
          AND (p_preferred_building_id IS NULL OR c.building_id = p_preferred_building_id)
        ORDER BY 
            CASE WHEN c.building_id = p_preferred_building_id THEN 0 ELSE 1 END,
            ABS(c.capacity - p_required_capacity),
            c.classroom_id
        LIMIT 20;
    
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;
    
    SET p_classroom_id = NULL;
    
    -- Try preferred building first
    OPEN classroom_cursor;
    
    read_loop: LOOP
        FETCH classroom_cursor INTO temp_classroom_id;
        IF done THEN
            LEAVE read_loop;
        END IF;
        
        CALL CheckClassroomConflict(temp_classroom_id, p_slot_id, p_semester_id, has_conflict);
        
        IF NOT has_conflict THEN
            SET p_classroom_id = temp_classroom_id;
            LEAVE read_loop;
        END IF;
    END LOOP;
    
    CLOSE classroom_cursor;
    
    -- If not found in preferred building, try department's building preference
    IF p_classroom_id IS NULL AND p_preferred_building_id IS NOT NULL THEN
        SET done = FALSE;
        
        -- Get department's preferred building
        OPEN classroom_cursor;
        
        read_loop2: LOOP
            FETCH classroom_cursor INTO temp_classroom_id;
            IF done THEN
                LEAVE read_loop2;
            END IF;
            
            CALL CheckClassroomConflict(temp_classroom_id, p_slot_id, p_semester_id, has_conflict);
            
            IF NOT has_conflict THEN
                SET p_classroom_id = temp_classroom_id;
                LEAVE read_loop2;
            END IF;
        END LOOP;
        
        CLOSE classroom_cursor;
    END IF;
END //

-- ============================================
-- Procedure: Auto Assign Classroom
-- Automatically assigns classroom based on request
-- ============================================
CREATE PROCEDURE AutoAssignClassroom(
    IN p_request_id INT,
    IN p_assigned_by INT,
    OUT p_success BOOLEAN,
    OUT p_message VARCHAR(500)
)
proc_label: BEGIN
    DECLARE v_section_id INT;
    DECLARE v_classroom_id INT;
    DECLARE v_slot_id INT;
    DECLARE v_semester_id INT;
    DECLARE v_required_capacity INT;
    DECLARE v_preferred_building_id INT;
    DECLARE v_dept_id INT;
    DECLARE v_course_id INT;
    DECLARE found_classroom INT;
    DECLARE has_conflict BOOLEAN;
    
    -- Get request details
    SELECT 
        cr.section_id, cr.classroom_id, cr.slot_id, 
        cr.required_capacity, cr.preferred_building_id,
        cs.semester_id, c.dept_id, cs.course_id
    INTO 
        v_section_id, v_classroom_id, v_slot_id,
        v_required_capacity, v_preferred_building_id,
        v_semester_id, v_dept_id, v_course_id
    FROM Classroom_Request cr
    INNER JOIN Class_Section cs ON cr.section_id = cs.section_id
    INNER JOIN Course c ON cs.course_id = c.course_id
    WHERE cr.request_id = p_request_id;
    
    -- If no time slot specified, cannot assign
    IF v_slot_id IS NULL THEN
        SET p_success = FALSE;
        SET p_message = 'Time slot must be specified for assignment';
        LEAVE proc_label;
    END IF;
    
    -- If specific classroom requested, check if available
    IF v_classroom_id IS NOT NULL THEN
        CALL CheckClassroomConflict(v_classroom_id, v_slot_id, v_semester_id, has_conflict);
        
        IF has_conflict THEN
            SET v_classroom_id = NULL;
        END IF;
    END IF;
    
    -- If no classroom or requested classroom not available, find one
    IF v_classroom_id IS NULL THEN
        CALL FindAvailableClassroom(
            v_required_capacity, v_slot_id, v_semester_id, 
            v_preferred_building_id, v_dept_id, found_classroom
        );
        SET v_classroom_id = found_classroom;
    END IF;
    
    -- If still no classroom found, assignment fails
    IF v_classroom_id IS NULL THEN
        SET p_success = FALSE;
        SET p_message = 'No available classroom found matching requirements';
        
        UPDATE Classroom_Request
        SET status = 'Rejected', notes = p_message
        WHERE request_id = p_request_id;
        
        LEAVE proc_label;
    END IF;
    
    -- Create assignment
    INSERT INTO Classroom_Assignment 
        (section_id, classroom_id, slot_id, semester_id, assigned_by, is_active)
    VALUES 
        (v_section_id, v_classroom_id, v_slot_id, v_semester_id, p_assigned_by, TRUE);
    
    -- Update request
    UPDATE Classroom_Request
    SET status = 'Approved', classroom_id = v_classroom_id
    WHERE request_id = p_request_id;
    
    SET p_success = TRUE;
    SET p_message = CONCAT('Classroom assigned successfully: ', v_classroom_id);
END //

-- ============================================
-- Procedure: Process All Pending Requests
-- Processes all pending classroom requests
-- ============================================
CREATE PROCEDURE ProcessPendingRequests(
    IN p_semester_id INT,
    IN p_assigned_by INT
)
BEGIN
    DECLARE done INT DEFAULT FALSE;
    DECLARE v_request_id INT;
    DECLARE v_success BOOLEAN;
    DECLARE v_message VARCHAR(500);
    
    DECLARE request_cursor CURSOR FOR
        SELECT cr.request_id
        FROM Classroom_Request cr
        INNER JOIN Class_Section cs ON cr.section_id = cs.section_id
        WHERE cr.status = 'Pending'
          AND cs.semester_id = p_semester_id
        ORDER BY cr.priority DESC, cr.request_date;
    
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;
    
    OPEN request_cursor;
    
    process_loop: LOOP
        FETCH request_cursor INTO v_request_id;
        IF done THEN
            LEAVE process_loop;
        END IF;
        
        CALL AutoAssignClassroom(v_request_id, p_assigned_by, v_success, v_message);
    END LOOP;
    
    CLOSE request_cursor;
END //

-- ============================================
-- Procedure: Change Classroom Assignment
-- Changes an existing classroom assignment
-- ============================================
CREATE PROCEDURE ChangeClassroomAssignment(
    IN p_assignment_id INT,
    IN p_new_classroom_id INT,
    IN p_new_slot_id INT,
    IN p_change_reason VARCHAR(200),
    IN p_changed_by INT,
    OUT p_success BOOLEAN,
    OUT p_message VARCHAR(500)
)
proc_label: BEGIN
    DECLARE v_old_classroom_id INT;
    DECLARE v_old_slot_id INT;
    DECLARE v_section_id INT;
    DECLARE v_semester_id INT;
    DECLARE has_conflict BOOLEAN;
    
    -- Get current assignment details
    SELECT classroom_id, slot_id, section_id, semester_id
    INTO v_old_classroom_id, v_old_slot_id, v_section_id, v_semester_id
    FROM Classroom_Assignment
    WHERE assignment_id = p_assignment_id AND is_active = TRUE;
    
    -- Check if new assignment has conflicts
    CALL CheckClassroomConflict(p_new_classroom_id, p_new_slot_id, v_semester_id, has_conflict);
    
    IF has_conflict THEN
        SET p_success = FALSE;
        SET p_message = 'New classroom/time slot has conflicts';
        LEAVE proc_label;
    END IF;
    
    -- Record history
    INSERT INTO Assignment_History 
        (assignment_id, section_id, old_classroom_id, new_classroom_id, 
         old_slot_id, new_slot_id, change_reason, changed_by)
    VALUES 
        (p_assignment_id, v_section_id, v_old_classroom_id, p_new_classroom_id,
         v_old_slot_id, p_new_slot_id, p_change_reason, p_changed_by);
    
    -- Update assignment
    UPDATE Classroom_Assignment
    SET classroom_id = p_new_classroom_id,
        slot_id = p_new_slot_id,
        notes = p_change_reason
    WHERE assignment_id = p_assignment_id;
    
    SET p_success = TRUE;
    SET p_message = 'Assignment changed successfully';
END //

-- ============================================
-- Procedure: Add Blackout Period
-- Adds a blackout period and reassigns affected classes
-- ============================================
CREATE PROCEDURE AddBlackoutPeriod(
    IN p_classroom_id INT,
    IN p_slot_id INT,
    IN p_semester_id INT,
    IN p_start_date DATE,
    IN p_end_date DATE,
    IN p_reason VARCHAR(200),
    IN p_created_by INT
)
BEGIN
    DECLARE done INT DEFAULT FALSE;
    DECLARE v_assignment_id INT;
    DECLARE v_section_id INT;
    DECLARE v_required_capacity INT;
    DECLARE v_dept_id INT;
    DECLARE new_classroom INT;
    DECLARE v_success BOOLEAN;
    DECLARE v_message VARCHAR(500);
    
    DECLARE affected_cursor CURSOR FOR
        SELECT ca.assignment_id, ca.section_id, cs.expected_enrollment, c.dept_id
        FROM Classroom_Assignment ca
        INNER JOIN Class_Section cs ON ca.section_id = cs.section_id
        INNER JOIN Course c ON cs.course_id = c.course_id
        WHERE ca.classroom_id = p_classroom_id
          AND ca.slot_id = p_slot_id
          AND ca.semester_id = p_semester_id
          AND ca.is_active = TRUE;
    
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;
    
    -- Insert blackout period
    INSERT INTO Blackout_Period 
        (classroom_id, slot_id, semester_id, start_date, end_date, reason, created_by)
    VALUES 
        (p_classroom_id, p_slot_id, p_semester_id, p_start_date, p_end_date, p_reason, p_created_by);
    
    -- Find and reassign affected classes
    OPEN affected_cursor;
    
    reassign_loop: LOOP
        FETCH affected_cursor INTO v_assignment_id, v_section_id, v_required_capacity, v_dept_id;
        IF done THEN
            LEAVE reassign_loop;
        END IF;
        
        -- Find new classroom
        CALL FindAvailableClassroom(
            v_required_capacity, p_slot_id, p_semester_id, NULL, v_dept_id, new_classroom
        );
        
        IF new_classroom IS NOT NULL THEN
            CALL ChangeClassroomAssignment(
                v_assignment_id, new_classroom, p_slot_id, 
                CONCAT('Reassigned due to blackout: ', p_reason),
                p_created_by, v_success, v_message
            );
        END IF;
    END LOOP;
    
    CLOSE affected_cursor;
END //

-- ============================================
-- Function: Get Department Load
-- Returns number of active assignments for a department
-- ============================================
CREATE FUNCTION GetDepartmentLoad(p_dept_id INT, p_semester_id INT)
RETURNS INT
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE load_count INT;
    
    SELECT COUNT(*)
    INTO load_count
    FROM Classroom_Assignment ca
    INNER JOIN Class_Section cs ON ca.section_id = cs.section_id
    INNER JOIN Course c ON cs.course_id = c.course_id
    WHERE c.dept_id = p_dept_id
      AND ca.semester_id = p_semester_id
      AND ca.is_active = TRUE;
    
    RETURN load_count;
END //

-- ============================================
-- Function: Get Classroom Utilization
-- Returns percentage of time slots used for a classroom
-- ============================================
CREATE FUNCTION GetClassroomUtilization(p_classroom_id INT, p_semester_id INT)
RETURNS DECIMAL(5,2)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE total_slots INT;
    DECLARE used_slots INT;
    DECLARE utilization DECIMAL(5,2);
    
    SELECT COUNT(DISTINCT slot_id) INTO total_slots FROM Time_Slot;
    
    SELECT COUNT(DISTINCT slot_id)
    INTO used_slots
    FROM Classroom_Assignment
    WHERE classroom_id = p_classroom_id
      AND semester_id = p_semester_id
      AND is_active = TRUE;
    
    IF total_slots > 0 THEN
        SET utilization = (used_slots * 100.0) / total_slots;
    ELSE
        SET utilization = 0;
    END IF;
    
    RETURN utilization;
END //

DELIMITER ;