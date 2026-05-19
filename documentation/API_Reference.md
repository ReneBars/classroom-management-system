# Classroom Management System - API Reference

## Base URL
```
http://localhost:5000
```

## Authentication
Most endpoints require authentication via session cookies. Login first to get a session.

---

## 🔐 Authentication Endpoints

### Login
```http
POST /api/auth/login
Content-Type: application/json

{
  "username": "admin",
  "password": "password123"
}
```

**Response:**
```json
{
  "success": true,
  "user": {
    "userId": 1,
    "username": "admin",
    "fullName": "System Administrator",
    "email": "admin@university.edu",
    "userType": "Administrator",
    "deptId": null
  }
}
```

### Logout
```http
POST /api/auth/logout
```

**Response:**
```json
{
  "success": true,
  "message": "Logged out successfully"
}
```

### Get Session
```http
GET /api/auth/session
```

**Response:**
```json
{
  "authenticated": true,
  "user": {
    "userId": 1,
    "username": "admin",
    "fullName": "System Administrator",
    "userType": "Administrator"
  }
}
```

---

## 🔍 Search Endpoints (Public)

### Search Classes
```http
GET /api/search/?courseNumber=CS440&department=CS&building=ENG&dayOfWeek=Monday&instructor=Smith&semester=Spring 2025
```

**Query Parameters:**
- `courseNumber` (optional) - Course number to search
- `department` (optional) - Department code (CS, MATH, etc.)
- `building` (optional) - Building code (ENG, SCI, etc.)
- `dayOfWeek` (optional) - Day of week (Monday, Tuesday, etc.)
- `instructor` (optional) - Instructor name
- `semester` (optional) - Semester (e.g., "Spring 2025")

**Response:**
```json
{
  "success": true,
  "count": 5,
  "results": [
    {
      "deptCode": "CS",
      "courseNumber": "CS440",
      "courseName": "Database Design",
      "section": "01",
      "instructor": "Dr. Yu",
      "room": "ENG 102",
      "building": "ENG",
      "day": "Thursday",
      "startTime": "11:00 AM",
      "endTime": "12:15 PM",
      "enrollment": 30,
      "capacity": 30,
      "semester": "Spring 2025"
    }
  ]
}
```

### Get Buildings
```http
GET /api/search/buildings
```

**Response:**
```json
{
  "success": true,
  "buildings": [
    {"id": 1, "name": "Engineering Building", "code": "ENG"},
    {"id": 2, "name": "Science Building", "code": "SCI"}
  ]
}
```

### Get Departments
```http
GET /api/search/departments
```

**Response:**
```json
{
  "success": true,
  "departments": [
    {"id": 1, "name": "Computer Science", "code": "CS"},
    {"id": 2, "name": "Mathematics", "code": "MATH"}
  ]
}
```

### Get Time Slots
```http
GET /api/search/time-slots
```

**Response:**
```json
{
  "success": true,
  "timeSlots": [
    {
      "name": "MWF 8:00-8:50",
      "day": "Monday",
      "startTime": "08:00 AM",
      "endTime": "08:50 AM"
    }
  ]
}
```

---

## 📝 Secretary Endpoints (Requires Secretary/Admin Role)

### Get Department Requests
```http
GET /api/secretary/requests
```

**Response:**
```json
{
  "success": true,
  "count": 5,
  "requests": [
    {
      "requestId": 1,
      "courseNumber": "CS440",
      "section": "01",
      "instructor": "Dr. Yu",
      "capacity": 30,
      "assignedRoom": "ENG 102",
      "timeSlot": "TR 11:00-12:15",
      "status": "Approved",
      "requestDate": "2024-12-01 10:30"
    }
  ]
}
```

### Submit New Request
```http
POST /api/secretary/requests
Content-Type: application/json

{
  "courseNumber": "CS450",
  "sectionNumber": "01",
  "instructor": "Dr. Smith",
  "capacity": 25,
  "preferredBuilding": 1,
  "timeSlot": 5
}
```

**Response:**
```json
{
  "success": true,
  "requestId": 14,
  "message": "Request submitted successfully"
}
```

### Cancel Request
```http
DELETE /api/secretary/requests/14
```

**Response:**
```json
{
  "success": true,
  "message": "Request cancelled successfully"
}
```

### Get Department Statistics
```http
GET /api/secretary/stats
```

**Response:**
```json
{
  "success": true,
  "stats": {
    "total": 10,
    "approved": 7,
    "pending": 2,
    "rejected": 1
  }
}
```

---

## 👨‍💼 Admin Endpoints (Requires Administrator Role)

### Get Dashboard Statistics
```http
GET /api/admin/stats
```

**Response:**
```json
{
  "success": true,
  "stats": {
    "totalClassrooms": 18,
    "totalAssignments": 12,
    "pendingRequests": 6,
    "conflicts": 0,
    "utilizationRate": 85.5
  }
}
```

### Get All Pending Requests
```http
GET /api/admin/pending-requests
```

**Response:**
```json
{
  "success": true,
  "count": 6,
  "requests": [
    {
      "requestId": 5,
      "course": "CS301 - Algorithms",
      "department": "Computer Science",
      "capacity": 25,
      "timeSlot": "TR 9:30-10:45",
      "status": "Pending",
      "requestDate": "2024-12-05"
    }
  ]
}
```

### Process All Pending Requests
```http
POST /api/admin/process-requests
```

**Response:**
```json
{
  "success": true,
  "message": "Requests processed successfully",
  "stats": {
    "approved": 10,
    "rejected": 1,
    "pending": 2
  }
}
```

### Approve Single Request
```http
POST /api/admin/approve-request/5
```

**Response:**
```json
{
  "success": true,
  "message": "Classroom 3 assigned successfully"
}
```

### Reject Single Request
```http
POST /api/admin/reject-request/5
```

**Response:**
```json
{
  "success": true,
  "message": "Request rejected"
}
```

### Get Classroom Utilization Report
```http
GET /api/admin/utilization
```

**Response:**
```json
{
  "success": true,
  "count": 18,
  "utilization": [
    {
      "building": "Engineering Building",
      "room": "101",
      "capacity": 40,
      "slotsUsed": 15,
      "totalSlots": 30,
      "utilizationPercent": 50.0
    }
  ]
}
```

---

## ❤️ Health Check

### Check System Health
```http
GET /api/health
```

**Response:**
```json
{
  "status": "healthy",
  "database": "connected",
  "service": "classroom-management"
}
```

---

## Error Responses

### 400 Bad Request
```json
{
  "error": "Username and password are required"
}
```

### 401 Unauthorized
```json
{
  "error": "Authentication required"
}
```

### 403 Forbidden
```json
{
  "error": "Insufficient permissions"
}
```

### 404 Not Found
```json
{
  "error": "Endpoint not found"
}
```

### 500 Internal Server Error
```json
{
  "error": "Server error"
}
```

---

## Testing with cURL

### Login
```bash
curl -X POST http://localhost:5000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"password123"}' \
  -c cookies.txt
```

### Search (with session)
```bash
curl http://localhost:5000/api/search/?department=CS \
  -b cookies.txt
```

### Get Admin Stats
```bash
curl http://localhost:5000/api/admin/stats \
  -b cookies.txt
```

### Process Requests
```bash
curl -X POST http://localhost:5000/api/admin/process-requests \
  -b cookies.txt
```

---

## Testing with JavaScript (Browser Console)

### Login
```javascript
fetch('/api/auth/login', {
  method: 'POST',
  headers: {'Content-Type': 'application/json'},
  body: JSON.stringify({username: 'admin', password: 'password123'}),
  credentials: 'include'
})
.then(r => r.json())
.then(console.log);
```

### Search
```javascript
fetch('/api/search/?department=CS')
.then(r => r.json())
.then(console.log);
```

### Get Stats (Admin)
```javascript
fetch('/api/admin/stats', {credentials: 'include'})
.then(r => r.json())
.then(console.log);
```

---

## Rate Limiting & Best Practices

1. **Session Management**: Sessions expire after 30 minutes of inactivity
2. **Connection Pooling**: Database uses connection pool (max 10 connections)
3. **CORS**: Enabled for all origins in development
4. **Security**: Passwords are hashed with SHA-256
5. **Validation**: All inputs are validated server-side

---

## Demo Credentials

| Username | Password | Role | Access |
|----------|----------|------|--------|
| admin | password123 | Administrator | Full access |
| cs_secretary | password123 | Secretary | CS department only |
| math_secretary | password123 | Secretary | Math department only |
| phys_secretary | password123 | Secretary | Physics department only |

---

## Common Issues & Solutions

### Session not persisting
- Ensure `credentials: 'include'` in fetch requests
- Check cookies are enabled in browser

### CORS errors
- Flask-CORS is configured
- Make sure requests use same origin or configure allowed origins

### 401 Unauthorized
- Login first via `/api/auth/login`
- Session may have expired (30 min timeout)

### Database connection errors
- Check MySQL is running
- Verify credentials in `database/db_connection.py`
- Test with `/api/health` endpoint