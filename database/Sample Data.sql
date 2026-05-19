-- ============================================
-- Sample Data for Classroom Management System
-- ============================================

USE classroom_management;

-- ============================================
-- Insert Departments
-- ============================================
INSERT INTO Department (dept_name, dept_code, building_preference, contact_email) VALUES
('Computer Science', 'CS', 'Engineering Building', 'cs@university.edu'),
('Mathematics', 'MATH', 'Science Building', 'math@university.edu'),
('Physics', 'PHYS', 'Science Building', 'physics@university.edu'),
('English', 'ENG', 'Humanities Building', 'english@university.edu'),
('Business Administration', 'BUS', 'Business Building', 'business@university.edu'),
('Biology', 'BIO', 'Science Building', 'biology@university.edu');

-- ============================================
-- Insert Buildings
-- ============================================
INSERT INTO Building (building_name, building_code, address, total_floors) VALUES
('Engineering Building', 'ENG', '100 Engineering Way', 4),
('Science Building', 'SCI', '200 Science Drive', 5),
('Humanities Building', 'HUM', '300 Liberal Arts Avenue', 3),
('Business Building', 'BUS', '400 Commerce Street', 4),
('Student Center', 'STU', '500 Campus Center', 2);

-- ============================================
-- Insert Equipment
-- ============================================
INSERT INTO Equipment (equipment_name, description) VALUES
('Projector', 'Digital projector for presentations'),
('Whiteboard', 'Large whiteboard for teaching'),
('Computer', 'Desktop computer for instructor'),
('Lab Equipment', 'Science laboratory equipment'),
('Smart Board', 'Interactive digital whiteboard'),
('Sound System', 'Audio amplification system'),
('Video Conference', 'Video conferencing equipment'),
('Document Camera', 'Document projection camera');

-- ============================================
-- Insert Classrooms
-- ============================================
INSERT INTO Classroom (room_number, building_id, capacity, floor_number, room_type) VALUES
-- Engineering Building
('101', 1, 40, 1, 'Lecture'),
('102', 1, 30, 1, 'Lab'),
('201', 1, 50, 2, 'Lecture'),
('202', 1, 35, 2, 'Lab'),
('301', 1, 60, 3, 'Lecture'),
-- Science Building
('101', 2, 45, 1, 'Lecture'),
('102', 2, 25, 1, 'Lab'),
('201', 2, 40, 2, 'Lecture'),
('301', 2, 30, 3, 'Lab'),
('401', 2, 100, 4, 'Auditorium'),
-- Humanities Building
('101', 3, 35, 1, 'Lecture'),
('102', 3, 30, 1, 'Seminar'),
('201', 3, 40, 2, 'Lecture'),
-- Business Building
('101', 4, 45, 1, 'Lecture'),
('201', 4, 50, 2, 'Lecture'),
('301', 4, 25, 3, 'Seminar'),
-- Student Center
('101', 5, 80, 1, 'Auditorium'),
('201', 5, 35, 2, 'Seminar');

-- ============================================
-- Insert Classroom Equipment
-- ============================================
INSERT INTO Classroom_Equipment (classroom_id, equipment_id, quantity) VALUES
-- Standard lecture rooms with projector and whiteboard
(1, 1, 1), (1, 2, 1), (1, 3, 1),
(3, 1, 1), (3, 2, 1), (3, 3, 1), (3, 5, 1),
(5, 1, 1), (5, 2, 1), (5, 3, 1),
(6, 1, 1), (6, 2, 1), (6, 3, 1),
(8, 1, 1), (8, 2, 1), (8, 3, 1),
(11, 1, 1), (11, 2, 1),
(13, 1, 1), (13, 2, 1),
(14, 1, 1), (14, 2, 1), (14, 5, 1),
(15, 1, 1), (15, 2, 1), (15, 5, 1),
-- Lab rooms with specialized equipment
(2, 1, 1), (2, 3, 2), (2, 4, 1),
(4, 1, 1), (4, 3, 2), (4, 4, 1),
(7, 1, 1), (7, 3, 1), (7, 4, 1),
(9, 1, 1), (9, 3, 1), (9, 4, 1),
-- Auditoriums with full equipment
(10, 1, 1), (10, 6, 1), (10, 7, 1), (10, 8, 1),
(17, 1, 1), (17, 6, 1), (17, 7, 1),
-- Seminar rooms
(12, 1, 1), (12, 2, 1), (12, 7, 1),
(16, 1, 1), (16, 2, 1), (16, 7, 1),
(18, 1, 1), (18, 2, 1), (18, 7, 1);

-- ============================================
-- Insert Users (Password: 'password123' hashed with SHA256)
-- ============================================
INSERT INTO User (username, password_hash, full_name, email, user_type, dept_id) VALUES
('admin', SHA2('password123', 256), 'System Administrator', 'admin@university.edu', 'Administrator', NULL),
('cs_secretary', SHA2('password123', 256), 'CS Department Secretary', 'cs_sec@university.edu', 'Secretary', 1),
('math_secretary', SHA2('password123', 256), 'Math Department Secretary', 'math_sec@university.edu', 'Secretary', 2),
('phys_secretary', SHA2('password123', 256), 'Physics Department Secretary', 'phys_sec@university.edu', 'Secretary', 3),
('eng_secretary', SHA2('password123', 256), 'English Department Secretary', 'eng_sec@university.edu', 'Secretary', 4),
('bus_secretary', SHA2('password123', 256), 'Business Department Secretary', 'bus_sec@university.edu', 'Secretary', 5);

-- ============================================
-- Insert Semesters
-- ============================================
INSERT INTO Semester (semester_name, year, start_date, end_date, is_current) VALUES
('Spring', 2024, '2024-01-15', '2024-05-15', FALSE),
('Fall', 2024, '2024-08-25', '2024-12-20', FALSE),
('Spring', 2025, '2025-01-15', '2025-05-15', TRUE),
('Fall', 2025, '2025-08-25', '2025-12-20', FALSE);

-- ============================================
-- Insert Time Slots
-- ============================================
INSERT INTO Time_Slot (day_of_week, start_time, end_time, slot_name) VALUES
-- Monday/Wednesday/Friday Schedule
('Monday', '08:00:00', '08:50:00', 'MWF 8:00-8:50'),
('Monday', '09:00:00', '09:50:00', 'MWF 9:00-9:50'),
('Monday', '10:00:00', '10:50:00', 'MWF 10:00-10:50'),
('Monday', '11:00:00', '11:50:00', 'MWF 11:00-11:50'),
('Monday', '13:00:00', '13:50:00', 'MWF 1:00-1:50'),
('Monday', '14:00:00', '14:50:00', 'MWF 2:00-2:50'),
('Monday', '15:00:00', '15:50:00', 'MWF 3:00-3:50'),

-- Tuesday/Thursday Schedule
('Tuesday', '08:00:00', '09:15:00', 'TR 8:00-9:15'),
('Tuesday', '09:30:00', '10:45:00', 'TR 9:30-10:45'),
('Tuesday', '11:00:00', '12:15:00', 'TR 11:00-12:15'),
('Tuesday', '12:30:00', '13:45:00', 'TR 12:30-1:45'),
('Tuesday', '14:00:00', '15:15:00', 'TR 2:00-3:15'),
('Tuesday', '15:30:00', '16:45:00', 'TR 3:30-4:45'),

-- Wednesday (separate entries for MWF pattern)
('Wednesday', '08:00:00', '08:50:00', 'MWF 8:00-8:50'),
('Wednesday', '09:00:00', '09:50:00', 'MWF 9:00-9:50'),
('Wednesday', '10:00:00', '10:50:00', 'MWF 10:00-10:50'),
('Wednesday', '11:00:00', '11:50:00', 'MWF 11:00-11:50'),
('Wednesday', '13:00:00', '13:50:00', 'MWF 1:00-1:50'),
('Wednesday', '14:00:00', '14:50:00', 'MWF 2:00-2:50'),
('Wednesday', '15:00:00', '15:50:00', 'MWF 3:00-3:50'),

-- Thursday (separate entries for TR pattern)
('Thursday', '08:00:00', '09:15:00', 'TR 8:00-9:15'),
('Thursday', '09:30:00', '10:45:00', 'TR 9:30-10:45'),
('Thursday', '11:00:00', '12:15:00', 'TR 11:00-12:15'),
('Thursday', '12:30:00', '13:45:00', 'TR 12:30-1:45'),
('Thursday', '14:00:00', '15:15:00', 'TR 2:00-3:15'),
('Thursday', '15:30:00', '16:45:00', 'TR 3:30-4:45'),

-- Friday (separate entries for MWF pattern)
('Friday', '08:00:00', '08:50:00', 'MWF 8:00-8:50'),
('Friday', '09:00:00', '09:50:00', 'MWF 9:00-9:50'),
('Friday', '10:00:00', '10:50:00', 'MWF 10:00-10:50'),
('Friday', '11:00:00', '11:50:00', 'MWF 11:00-11:50'),
('Friday', '13:00:00', '13:50:00', 'MWF 1:00-1:50'),
('Friday', '14:00:00', '14:50:00', 'MWF 2:00-2:50'),
('Friday', '15:00:00', '15:50:00', 'MWF 3:00-3:50');

-- ============================================
-- Insert Courses
-- ============================================
INSERT INTO Course (course_number, course_name, dept_id, credits) VALUES
-- Computer Science
('CS101', 'Introduction to Programming', 1, 3),
('CS201', 'Data Structures', 1, 3),
('CS301', 'Algorithms', 1, 3),
('CS440', 'Database Design', 1, 3),
-- Mathematics
('MATH101', 'Calculus I', 2, 4),
('MATH201', 'Calculus II', 2, 4),
('MATH301', 'Linear Algebra', 2, 3),
-- Physics
('PHYS101', 'General Physics I', 3, 4),
('PHYS102', 'General Physics II', 3, 4),
('PHYS201', 'Modern Physics', 3, 3),
-- English
('ENG101', 'English Composition', 4, 3),
('ENG201', 'Literature Survey', 4, 3),
-- Business
('BUS101', 'Introduction to Business', 5, 3),
('BUS301', 'Marketing Management', 5, 3),
('BUS401', 'Strategic Management', 5, 3);

-- ============================================
-- Insert Class Sections
-- ============================================
INSERT INTO Class_Section (course_id, section_number, semester_id, instructor_name, expected_enrollment) VALUES
-- Spring 2025 (semester_id = 3)
(1, '01', 3, 'Dr. Smith', 35),
(1, '02', 3, 'Dr. Johnson', 30),
(2, '01', 3, 'Dr. Williams', 28),
(3, '01', 3, 'Dr. Brown', 25),
(4, '01', 3, 'Dr. Yu', 30),
(5, '01', 3, 'Dr. Davis', 40),
(5, '02', 3, 'Dr. Miller', 38),
(6, '01', 3, 'Dr. Wilson', 35),
(7, '01', 3, 'Dr. Moore', 30),
(8, '01', 3, 'Dr. Taylor', 42),
(8, '02', 3, 'Dr. Anderson', 40),
(9, '01', 3, 'Dr. Thomas', 38),
(10, '01', 3, 'Dr. Jackson', 32),
(11, '01', 3, 'Dr. White', 45),
(11, '02', 3, 'Dr. Harris', 40),
(12, '01', 3, 'Dr. Martin', 35),
(13, '01', 3, 'Dr. Thompson', 50),
(14, '01', 3, 'Dr. Garcia', 30),
(15, '01', 3, 'Dr. Martinez', 28);

-- ============================================
-- Insert Classroom Requests
-- ============================================
INSERT INTO Classroom_Request (section_id, requested_by, classroom_id, slot_id, preferred_building_id, required_capacity, status, priority) VALUES
(1, 2, 1, 1, 1, 35, 'Approved', 5),
(2, 2, 3, 2, 1, 30, 'Approved', 5),
(3, 2, 5, 8, 1, 28, 'Approved', 4),
(4, 2, 2, 9, 1, 25, 'Pending', 3),
(5, 2, NULL, 10, 1, 30, 'Pending', 5),
(6, 3, 6, 3, 2, 40, 'Approved', 5),
(7, 3, 8, 4, 2, 38, 'Approved', 5),
(8, 3, NULL, 11, 2, 35, 'Pending', 4),
(9, 3, NULL, 12, 2, 30, 'Pending', 3),
(10, 4, 7, 5, 2, 42, 'Approved', 5),
(11, 4, 9, 6, 2, 40, 'Approved', 5),
(12, 4, NULL, 13, 2, 38, 'Pending', 4),
(13, 4, NULL, 8, 2, 32, 'Pending', 3);

-- ============================================
-- Insert Request Equipment Requirements
-- ============================================
INSERT INTO Request_Equipment (request_id, equipment_id, quantity_needed) VALUES
(1, 1, 1), (1, 2, 1),
(2, 1, 1), (2, 2, 1), (2, 5, 1),
(3, 1, 1), (3, 2, 1),
(4, 1, 1), (4, 3, 2), (4, 4, 1),
(5, 1, 1), (5, 2, 1),
(6, 1, 1), (6, 2, 1),
(10, 1, 1), (10, 3, 1), (10, 4, 1),
(11, 1, 1), (11, 3, 1), (11, 4, 1);

-- ============================================
-- Insert Classroom Assignments (for approved requests)
-- ============================================
INSERT INTO Classroom_Assignment (section_id, classroom_id, slot_id, semester_id, assigned_by, is_active) VALUES
(1, 1, 1, 3, 1, TRUE),
(2, 3, 2, 3, 1, TRUE),
(3, 5, 8, 3, 1, TRUE),
(6, 6, 3, 3, 1, TRUE),
(7, 8, 4, 3, 1, TRUE),
(10, 7, 5, 3, 1, TRUE),
(11, 9, 6, 3, 1, TRUE);

-- ============================================
-- Insert Blackout Periods
-- ============================================
INSERT INTO Blackout_Period (classroom_id, slot_id, semester_id, start_date, end_date, reason, created_by) VALUES
(1, 1, 3, '2025-03-15', '2025-03-20', 'Equipment Maintenance', 1),
(10, 10, 3, '2025-04-01', '2025-04-05', 'Special Event', 1),
(17, 8, 3, '2025-02-10', '2025-02-14', 'Conference', 1);