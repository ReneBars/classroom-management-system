-- ============================================
-- Online Classroom Management System
-- Database Schema for MySQL
-- ============================================

DROP DATABASE IF EXISTS classroom_management;
CREATE DATABASE classroom_management;
USE classroom_management;

-- ============================================
-- TABLE: Department
-- Stores information about academic departments
-- ============================================
CREATE TABLE Department (
    dept_id INT AUTO_INCREMENT PRIMARY KEY,
    dept_name VARCHAR(100) NOT NULL UNIQUE,
    dept_code VARCHAR(10) NOT NULL UNIQUE,
    building_preference VARCHAR(100),
    contact_email VARCHAR(100),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- TABLE: Building
-- Stores information about campus buildings
-- ============================================
CREATE TABLE Building (
    building_id INT AUTO_INCREMENT PRIMARY KEY,
    building_name VARCHAR(100) NOT NULL UNIQUE,
    building_code VARCHAR(10) NOT NULL UNIQUE,
    address VARCHAR(200),
    total_floors INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- TABLE: Equipment
-- Stores types of classroom equipment available
-- ============================================
CREATE TABLE Equipment (
    equipment_id INT AUTO_INCREMENT PRIMARY KEY,
    equipment_name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- TABLE: Classroom
-- Stores information about individual classrooms
-- ============================================
CREATE TABLE Classroom (
    classroom_id INT AUTO_INCREMENT PRIMARY KEY,
    room_number VARCHAR(20) NOT NULL,
    building_id INT NOT NULL,
    capacity INT NOT NULL,
    floor_number INT,
    room_type ENUM('Lecture', 'Lab', 'Seminar', 'Auditorium', 'Other') DEFAULT 'Lecture',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (building_id) REFERENCES Building(building_id) ON DELETE CASCADE,
    UNIQUE KEY unique_room (building_id, room_number)
);

-- ============================================
-- TABLE: Classroom_Equipment
-- Many-to-many relationship between classrooms and equipment
-- ============================================
CREATE TABLE Classroom_Equipment (
    classroom_id INT,
    equipment_id INT,
    quantity INT DEFAULT 1,
    PRIMARY KEY (classroom_id, equipment_id),
    FOREIGN KEY (classroom_id) REFERENCES Classroom(classroom_id) ON DELETE CASCADE,
    FOREIGN KEY (equipment_id) REFERENCES Equipment(equipment_id) ON DELETE CASCADE
);

-- ============================================
-- TABLE: User
-- Stores user information for authentication
-- ============================================
CREATE TABLE User (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    user_type ENUM('Student', 'Secretary', 'Administrator') NOT NULL,
    dept_id INT,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    last_login TIMESTAMP NULL,
    FOREIGN KEY (dept_id) REFERENCES Department(dept_id) ON DELETE SET NULL
);

-- ============================================
-- TABLE: Course
-- Stores course information
-- ============================================
CREATE TABLE Course (
    course_id INT AUTO_INCREMENT PRIMARY KEY,
    course_number VARCHAR(20) NOT NULL,
    course_name VARCHAR(200) NOT NULL,
    dept_id INT NOT NULL,
    credits INT DEFAULT 3,
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (dept_id) REFERENCES Department(dept_id) ON DELETE CASCADE,
    UNIQUE KEY unique_course (dept_id, course_number)
);

-- ============================================
-- TABLE: Time_Slot
-- Stores available time slots for classes
-- ============================================
CREATE TABLE Time_Slot (
    slot_id INT AUTO_INCREMENT PRIMARY KEY,
    day_of_week ENUM('Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday') NOT NULL,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    slot_name VARCHAR(50),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CHECK (end_time > start_time)
);

-- ============================================
-- TABLE: Semester
-- Stores semester information
-- ============================================
CREATE TABLE Semester (
    semester_id INT AUTO_INCREMENT PRIMARY KEY,
    semester_name VARCHAR(50) NOT NULL,
    year INT NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    is_current BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY unique_semester (semester_name, year),
    CHECK (end_date > start_date)
);

-- ============================================
-- TABLE: Class_Section
-- Stores information about specific class sections
-- ============================================
CREATE TABLE Class_Section (
    section_id INT AUTO_INCREMENT PRIMARY KEY,
    course_id INT NOT NULL,
    section_number VARCHAR(10) NOT NULL,
    semester_id INT NOT NULL,
    instructor_name VARCHAR(100),
    expected_enrollment INT,
    actual_enrollment INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (course_id) REFERENCES Course(course_id) ON DELETE CASCADE,
    FOREIGN KEY (semester_id) REFERENCES Semester(semester_id) ON DELETE CASCADE,
    UNIQUE KEY unique_section (course_id, section_number, semester_id)
);

-- ============================================
-- TABLE: Classroom_Request
-- Stores classroom assignment requests from departments
-- ============================================
CREATE TABLE Classroom_Request (
    request_id INT AUTO_INCREMENT PRIMARY KEY,
    section_id INT NOT NULL,
    requested_by INT NOT NULL,
    classroom_id INT,
    slot_id INT,
    preferred_building_id INT,
    required_capacity INT NOT NULL,
    status ENUM('Pending', 'Approved', 'Rejected', 'Modified') DEFAULT 'Pending',
    priority INT DEFAULT 5,
    request_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    notes TEXT,
    FOREIGN KEY (section_id) REFERENCES Class_Section(section_id) ON DELETE CASCADE,
    FOREIGN KEY (requested_by) REFERENCES User(user_id) ON DELETE CASCADE,
    FOREIGN KEY (classroom_id) REFERENCES Classroom(classroom_id) ON DELETE SET NULL,
    FOREIGN KEY (slot_id) REFERENCES Time_Slot(slot_id) ON DELETE SET NULL,
    FOREIGN KEY (preferred_building_id) REFERENCES Building(building_id) ON DELETE SET NULL
);

-- ============================================
-- TABLE: Request_Equipment
-- Stores equipment requirements for classroom requests
-- ============================================
CREATE TABLE Request_Equipment (
    request_id INT,
    equipment_id INT,
    quantity_needed INT DEFAULT 1,
    PRIMARY KEY (request_id, equipment_id),
    FOREIGN KEY (request_id) REFERENCES Classroom_Request(request_id) ON DELETE CASCADE,
    FOREIGN KEY (equipment_id) REFERENCES Equipment(equipment_id) ON DELETE CASCADE
);

-- ============================================
-- TABLE: Classroom_Assignment
-- Stores final classroom assignments
-- ============================================
CREATE TABLE Classroom_Assignment (
    assignment_id INT AUTO_INCREMENT PRIMARY KEY,
    section_id INT NOT NULL,
    classroom_id INT NOT NULL,
    slot_id INT NOT NULL,
    semester_id INT NOT NULL,
    assigned_by INT,
    assignment_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN DEFAULT TRUE,
    notes TEXT,
    FOREIGN KEY (section_id) REFERENCES Class_Section(section_id) ON DELETE CASCADE,
    FOREIGN KEY (classroom_id) REFERENCES Classroom(classroom_id) ON DELETE CASCADE,
    FOREIGN KEY (slot_id) REFERENCES Time_Slot(slot_id) ON DELETE CASCADE,
    FOREIGN KEY (semester_id) REFERENCES Semester(semester_id) ON DELETE CASCADE,
    FOREIGN KEY (assigned_by) REFERENCES User(user_id) ON DELETE SET NULL,
    UNIQUE KEY unique_assignment (classroom_id, slot_id, semester_id, is_active)
);

-- ============================================
-- TABLE: Blackout_Period
-- Stores blackout hours when classrooms are unavailable
-- ============================================
CREATE TABLE Blackout_Period (
    blackout_id INT AUTO_INCREMENT PRIMARY KEY,
    classroom_id INT NOT NULL,
    slot_id INT NOT NULL,
    semester_id INT,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    reason VARCHAR(200),
    created_by INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (classroom_id) REFERENCES Classroom(classroom_id) ON DELETE CASCADE,
    FOREIGN KEY (slot_id) REFERENCES Time_Slot(slot_id) ON DELETE CASCADE,
    FOREIGN KEY (semester_id) REFERENCES Semester(semester_id) ON DELETE SET NULL,
    FOREIGN KEY (created_by) REFERENCES User(user_id) ON DELETE SET NULL,
    CHECK (end_date >= start_date)
);

-- ============================================
-- TABLE: Assignment_History
-- Tracks changes to classroom assignments
-- ============================================
CREATE TABLE Assignment_History (
    history_id INT AUTO_INCREMENT PRIMARY KEY,
    assignment_id INT,
    section_id INT NOT NULL,
    old_classroom_id INT,
    new_classroom_id INT,
    old_slot_id INT,
    new_slot_id INT,
    change_reason VARCHAR(200),
    changed_by INT,
    change_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (assignment_id) REFERENCES Classroom_Assignment(assignment_id) ON DELETE SET NULL,
    FOREIGN KEY (section_id) REFERENCES Class_Section(section_id) ON DELETE CASCADE,
    FOREIGN KEY (old_classroom_id) REFERENCES Classroom(classroom_id) ON DELETE SET NULL,
    FOREIGN KEY (new_classroom_id) REFERENCES Classroom(classroom_id) ON DELETE SET NULL,
    FOREIGN KEY (old_slot_id) REFERENCES Time_Slot(slot_id) ON DELETE SET NULL,
    FOREIGN KEY (new_slot_id) REFERENCES Time_Slot(slot_id) ON DELETE SET NULL,
    FOREIGN KEY (changed_by) REFERENCES User(user_id) ON DELETE SET NULL
);

-- ============================================
-- INDEXES for Performance Optimization
-- ============================================
CREATE INDEX idx_classroom_building ON Classroom(building_id);
CREATE INDEX idx_course_dept ON Course(dept_id);
CREATE INDEX idx_section_course ON Class_Section(course_id);
CREATE INDEX idx_section_semester ON Class_Section(semester_id);
CREATE INDEX idx_request_section ON Classroom_Request(section_id);
CREATE INDEX idx_request_status ON Classroom_Request(status);
CREATE INDEX idx_assignment_classroom ON Classroom_Assignment(classroom_id);
CREATE INDEX idx_assignment_slot ON Classroom_Assignment(slot_id);
CREATE INDEX idx_assignment_semester ON Classroom_Assignment(semester_id);
CREATE INDEX idx_assignment_active ON Classroom_Assignment(is_active);
CREATE INDEX idx_blackout_classroom ON Blackout_Period(classroom_id);
CREATE INDEX idx_user_type ON User(user_type);
CREATE INDEX idx_user_dept ON User(dept_id);