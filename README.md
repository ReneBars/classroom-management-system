# Classroom Management System

A web application for managing university classroom assignments. Department secretaries submit room requests, administrators approve and auto-assign classrooms, and students search the published class schedule. Built with **Flask**, **MySQL**, and vanilla HTML/CSS/JS.

## What it does

The system supports three user roles:

**Student (public)**

- Search the class schedule by course number, department, building, day of week, instructor, or semester.
- Browse available buildings, departments, and time slots.

**Department Secretary**

- Submit classroom requests for course sections (course, section, instructor, required capacity, preferred building, time slot).
- View all requests for their department with current status.
- Cancel pending requests.
- View department-level statistics (total, approved, pending, rejected).

**Administrator**

- View dashboard statistics: total classrooms, active assignments, pending requests, scheduling conflicts, average utilization.
- Review all pending requests across departments.
- Approve or reject individual requests. Approval auto-assigns a classroom using a best-fit algorithm (preferred building first, then closest capacity match, with conflict checking).
- Batch-process all pending requests at once.
- View classroom utilization report (slots used vs. available per room).

## How it works

The backend is a Flask REST API. The frontend is a set of static HTML pages that call the API with `fetch()`. User sessions are cookie-based (Flask session).

Classroom assignment logic lives in MySQL stored procedures:

| Procedure | Purpose |
|---|---|
| `AutoAssignClassroom` | Finds the best available room for a request by checking the preferred building first, then any building. Rooms ranked by closest capacity match. Conflicts (existing assignments and blackout periods) checked before each candidate. |
| `ProcessPendingRequests` | Iterates all pending requests for a semester in priority order and calls `AutoAssignClassroom` for each one. |
| `FindAvailableClassroom` | Searches for a room matching capacity and building preference with no scheduling conflicts. |
| `CheckClassroomConflict` | Returns whether a room/slot/semester combination has an existing assignment or active blackout. |

Views provide pre-joined queries for the class schedule, conflict report, classroom availability, and department request summaries.

## Database schema (13 tables)

| Table | Purpose |
|---|---|
| `Department` | Academic departments (CS, MATH, PHYS, etc.) |
| `Building` | Campus buildings |
| `Classroom` | Individual rooms with capacity and type |
| `Equipment` | Equipment types (projector, whiteboard, etc.) |
| `Classroom_Equipment` | Many-to-many: which equipment is in which room |
| `User` | Login accounts (Student, Secretary, Administrator) |
| `Course` | Courses linked to departments |
| `Semester` | Semester periods with an `is_current` flag |
| `Time_Slot` | Weekly time slots (MWF 50-min, TR 75-min patterns) |
| `Class_Section` | Specific sections of courses per semester |
| `Classroom_Request` | Room requests from secretaries |
| `Request_Equipment` | Equipment needs per request |
| `Classroom_Assignment` | Final room assignments |
| `Blackout_Period` | Periods when a room is unavailable |
| `Assignment_History` | Audit trail of assignment changes |

The full schema, sample data, stored procedures, and views are in the `database/` folder as individual `.sql` files.

## Project structure

```
database/
  Database Schema.sql           Table definitions and indexes
  Sample Data.sql               Spring 2025 sample seed data
  Stored Procedures.sql         Assignment logic and utility functions
  Views and Common Queries.sql  Pre-built views and example queries
  Testing.sql                   Test queries

backend-python/
  app.py                        Flask entry point, blueprint registration,
                                health check, static file serving
  requirements.txt              Python dependencies
  database/
    db_connection.py            MySQL connection pool, execute_query,
                                call_procedure helpers
  routes/
    auth_routes.py              Login, logout, session check
    search_routes.py            Public class search, building/dept/slot lists
    secretary_routes.py         Request CRUD, department stats
    admin_routes.py             Dashboard stats, approve/reject/process
                                requests, utilization report
  static/
    index.html                  Landing page
    login.html                  Login form
    student-search.html         Class schedule search
    secretary-dashboard.html    Secretary request management
    admin-dashboard.html        Administrator dashboard

documentation/                  Project documentation
Project Demo.pptx               Presentation slides
```

## Requirements

- Python 3.10+
- MySQL Server 8.0+ running on `localhost:3306`
- MySQL Workbench (optional, for manual database management)
- Flask, Flask-CORS, mysql-connector-python (listed in `requirements.txt`)

## Run it

1. Start the MySQL service (run as administrator on Windows):

   ```bash
   net start MySQL95
   ```

2. Create the database. Open MySQL Workbench or a `mysql` terminal and run the SQL files in this order:

   1. `Database Schema.sql`
   2. `Stored Procedures.sql`
   3. `Views and Common Queries.sql`
   4. `Sample Data.sql`

3. Update the database password in `backend-python/database/db_connection.py` (line 15, default: `password`).

4. Install Python dependencies:

   ```bash
   cd backend-python
   py -m pip install -r requirements.txt
   ```

5. Run the app:

   ```bash
   py app.py
   ```

6. Open <http://localhost:5000> in your browser.

## Default login credentials

All passwords are `password123`.

| Username | Role |
|---|---|
| `admin` | Administrator (all departments) |
| `cs_secretary` | Computer Science department secretary |
| `math_secretary` | Mathematics department secretary |
| `phys_secretary` | Physics department secretary |
| `eng_secretary` | English department secretary |
| `bus_secretary` | Business Administration department secretary |

## API endpoints

**Auth**

- `POST /api/auth/login` — log in with username and password
- `POST /api/auth/logout` — end session
- `GET /api/auth/session` — check current session

**Search (public)**

- `GET /api/search` — search class schedule (query params)
- `GET /api/search/buildings`
- `GET /api/search/departments`
- `GET /api/search/time-slots`

**Secretary (Secretary or Administrator role)**

- `GET /api/secretary/requests` — department requests
- `POST /api/secretary/requests` — submit new request
- `DELETE /api/secretary/requests/{id}` — cancel pending request
- `GET /api/secretary/stats` — department statistics

**Admin (Administrator role)**

- `GET /api/admin/stats` — dashboard statistics
- `GET /api/admin/pending-requests` — all pending requests
- `POST /api/admin/process-requests` — batch-process all pending
- `POST /api/admin/approve-request/{id}` — approve single request
- `POST /api/admin/reject-request/{id}` — reject single request
- `GET /api/admin/utilization` — classroom utilization report

**Health**

- `GET /api/health` — database connectivity check
