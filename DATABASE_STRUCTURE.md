# School Teacher App - Database Structure

## Overview

This document outlines the complete database structure for the School Teacher App, a Flutter application built with SQLite. The app manages teachers, students, courses, assignments, grades, messages, documents, and financial transactions.

## Database Information

- **Database File**: `school_teacher.db`
- **Database Version**: 1
- **ORM/Library**: `sqflite` (Flutter SQLite plugin)
- **Location**: Application documents directory

## Table Schema

### 1. Core Tables

#### teachers
Primary table for storing teacher information and authentication.

```sql
CREATE TABLE teachers (
  id TEXT PRIMARY KEY,
  username TEXT UNIQUE NOT NULL,
  email TEXT UNIQUE,
  full_name TEXT NOT NULL,
  bio TEXT,
  university TEXT NOT NULL,
  department TEXT,
  password_hash TEXT NOT NULL,
  profile_image_path TEXT,
  is_active INTEGER DEFAULT 1,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
```

**Sample Data:**
```
id: "teacher_001"
username: "prof_johnson"
email: "johnson@university.edu"
full_name: "Dr. Sarah Johnson"
university: "Tech University"
department: "Computer Science"
is_active: 1
```

#### departments
Organizational structure for academic departments.

```sql
CREATE TABLE departments (
  id TEXT PRIMARY KEY,
  name TEXT UNIQUE NOT NULL,
  code TEXT UNIQUE NOT NULL,
  faculty TEXT NOT NULL,
  head_teacher_id TEXT,
  description TEXT,
  is_active INTEGER DEFAULT 1,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (head_teacher_id) REFERENCES teachers (id)
);
```

### 2. Course Management Tables

#### courses
Main course information and metadata.

```sql
CREATE TABLE courses (
  id TEXT PRIMARY KEY,
  teacher_id TEXT NOT NULL,
  course_code TEXT NOT NULL,
  course_name TEXT NOT NULL,
  department TEXT NOT NULL,
  semester TEXT NOT NULL,
  academic_year TEXT NOT NULL,
  credits INTEGER DEFAULT 3,
  description TEXT,
  is_active INTEGER DEFAULT 1,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  max_students INTEGER DEFAULT 30,
  enrolled_students INTEGER DEFAULT 0,
  status TEXT DEFAULT 'draft',
  prerequisites TEXT,
  meetings TEXT,
  image_url TEXT,
  category TEXT DEFAULT 'core',
  level TEXT DEFAULT 'undergraduate',
  FOREIGN KEY (teacher_id) REFERENCES teachers (id) ON DELETE CASCADE
);
```

**Sample Data:**
```
id: "course_001"
teacher_id: "teacher_001"
course_code: "CS101"
course_name: "Introduction to Programming"
department: "Computer Science"
semester: "Fall"
academic_year: "2024-2025"
credits: 3
max_students: 35
enrolled_students: 28
status: "active"
```

#### course_meetings
Schedule information for courses.

```sql
CREATE TABLE course_meetings (
  id TEXT PRIMARY KEY,
  course_id TEXT NOT NULL,
  day_of_week TEXT NOT NULL,
  start_time TEXT NOT NULL,
  end_time TEXT NOT NULL,
  location TEXT NOT NULL,
  type TEXT DEFAULT 'lecture',
  FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE CASCADE
);
```

### 3. Student Management Tables

#### students
Enhanced student information with academic details.

```sql
CREATE TABLE students (
  id TEXT PRIMARY KEY,
  student_id TEXT UNIQUE NOT NULL,
  first_name TEXT NOT NULL,
  last_name TEXT NOT NULL,
  email TEXT UNIQUE NOT NULL,
  phone TEXT,
  profile_image_url TEXT,
  faculty_id TEXT NOT NULL,
  faculty_name TEXT NOT NULL,
  department_id TEXT NOT NULL,
  department_name TEXT NOT NULL,
  program TEXT,
  level TEXT DEFAULT 'undergraduate',
  year_of_study INTEGER DEFAULT 1,
  gpa REAL,
  academic_status TEXT DEFAULT 'active',
  date_of_birth TEXT,
  gender TEXT,
  nationality TEXT,
  address TEXT,
  emergency_contact TEXT,
  emergency_phone TEXT,
  enrollment_date TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  is_active INTEGER DEFAULT 1,
  FOREIGN KEY (faculty_id) REFERENCES faculties (id),
  FOREIGN KEY (department_id) REFERENCES departments (id)
);
```

#### faculties
Academic faculty organization.

```sql
CREATE TABLE faculties (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT,
  dean TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  is_active INTEGER DEFAULT 1
);
```

#### course_enrollments
Student enrollment in courses with enhanced tracking.

```sql
CREATE TABLE course_enrollments (
  id TEXT PRIMARY KEY,
  course_id TEXT NOT NULL,
  course_name TEXT NOT NULL,
  course_code TEXT NOT NULL,
  student_id TEXT NOT NULL,
  teacher_id TEXT NOT NULL,
  enrolled_at TEXT NOT NULL,
  status TEXT DEFAULT 'active',
  final_grade REAL,
  grade_note TEXT,
  completed_at TEXT,
  attendance_count INTEGER DEFAULT 0,
  total_sessions INTEGER DEFAULT 0,
  FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE CASCADE,
  FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE CASCADE,
  UNIQUE(course_id, student_id)
);
```

### 4. Document and Syllabus Management

#### syllabi
Course syllabus documents with payment support.

```sql
CREATE TABLE syllabi (
  id TEXT PRIMARY KEY,
  course_id TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT,
  file_path TEXT NOT NULL,
  file_size INTEGER,
  file_type TEXT,
  is_paid INTEGER DEFAULT 0,
  price REAL DEFAULT 0.0,
  download_count INTEGER DEFAULT 0,
  is_active INTEGER DEFAULT 1,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE CASCADE
);
```

#### document_folders
Hierarchical folder structure for document organization.

```sql
CREATE TABLE document_folders (
  id TEXT PRIMARY KEY,
  teacher_id TEXT NOT NULL,
  parent_folder_id TEXT,
  name TEXT NOT NULL,
  description TEXT,
  color TEXT DEFAULT 'blue',
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  document_count INTEGER DEFAULT 0,
  FOREIGN KEY (parent_folder_id) REFERENCES document_folders (id) ON DELETE CASCADE
);
```

#### documents
Comprehensive document management with access controls.

```sql
CREATE TABLE documents (
  id TEXT PRIMARY KEY,
  teacher_id TEXT NOT NULL,
  course_id TEXT,
  folder_id TEXT,
  title TEXT NOT NULL,
  description TEXT,
  type TEXT NOT NULL DEFAULT 'general',
  category TEXT NOT NULL DEFAULT 'general',
  file_path TEXT NOT NULL,
  original_file_name TEXT,
  file_size INTEGER DEFAULT 0,
  mime_type TEXT NOT NULL,
  is_created_in_app INTEGER DEFAULT 0,
  access_level TEXT DEFAULT 'public',
  permissions TEXT,
  payment_amount REAL,
  payment_currency TEXT,
  publication_status TEXT DEFAULT 'draft',
  published_at TEXT,
  required_course_ids TEXT,
  required_document_ids TEXT,
  minimum_grade REAL,
  allowed_student_ids TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  download_count INTEGER DEFAULT 0,
  view_count INTEGER DEFAULT 0,
  metadata TEXT,
  questions TEXT,
  allow_student_submissions INTEGER,
  submission_deadline TEXT,
  FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE SET NULL,
  FOREIGN KEY (folder_id) REFERENCES document_folders (id) ON DELETE SET NULL
);
```

#### syllabus_downloads
Tracking of syllabus downloads and payments.

```sql
CREATE TABLE syllabus_downloads (
  id TEXT PRIMARY KEY,
  syllabus_id TEXT NOT NULL,
  student_id TEXT NOT NULL,
  download_date TEXT NOT NULL,
  payment_amount REAL DEFAULT 0.0,
  payment_status TEXT DEFAULT 'free',
  created_at TEXT NOT NULL,
  FOREIGN KEY (syllabus_id) REFERENCES syllabi (id) ON DELETE CASCADE,
  FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE CASCADE
);
```

### 5. Assignment and Assessment Tables

#### assignments
Comprehensive assignment management with multiple types.

```sql
CREATE TABLE assignments (
  id TEXT PRIMARY KEY,
  teacher_id TEXT NOT NULL,
  course_id TEXT NOT NULL,
  course_name TEXT,
  title TEXT NOT NULL,
  description TEXT,
  instructions TEXT,
  type TEXT NOT NULL,
  status TEXT DEFAULT 'draft',
  created_at TEXT NOT NULL,
  due_date TEXT NOT NULL,
  start_date TEXT,
  updated_at TEXT NOT NULL,
  max_points REAL DEFAULT 100.0,
  passing_grade REAL DEFAULT 60.0,
  estimated_minutes INTEGER DEFAULT 60,
  allow_late_submissions INTEGER DEFAULT 1,
  late_penalty_percentage REAL,
  attachments TEXT,
  allowed_file_types TEXT,
  max_file_size INTEGER,
  requires_submission_file INTEGER DEFAULT 0,
  allow_multiple_attempts INTEGER DEFAULT 0,
  max_attempts INTEGER,
  priority TEXT DEFAULT 'medium',
  tags TEXT,
  rubric_id TEXT,
  is_published INTEGER DEFAULT 0,
  enable_peer_review INTEGER DEFAULT 0,
  peer_review_count INTEGER,
  questions TEXT,
  grading_method TEXT DEFAULT 'points',
  auto_grade INTEGER DEFAULT 0,
  external_url TEXT,
  visibility TEXT DEFAULT 'course',
  group_ids TEXT,
  enable_discussion INTEGER DEFAULT 0,
  discussion_prompt TEXT,
  FOREIGN KEY (teacher_id) REFERENCES teachers (id),
  FOREIGN KEY (course_id) REFERENCES courses (id)
);
```

#### assignment_submissions
Student assignment submissions with detailed tracking.

```sql
CREATE TABLE assignment_submissions (
  id TEXT PRIMARY KEY,
  assignment_id TEXT NOT NULL,
  student_id TEXT NOT NULL,
  student_name TEXT,
  submitted_at TEXT NOT NULL,
  last_modified_at TEXT,
  status TEXT DEFAULT 'submitted',
  submission_text TEXT,
  attachments TEXT,
  grade REAL,
  feedback TEXT,
  rubric_scores TEXT,
  is_late INTEGER DEFAULT 0,
  attempt_number INTEGER DEFAULT 1,
  time_spent_minutes INTEGER,
  answers TEXT,
  plagiarism_score TEXT,
  graded_at TEXT,
  graded_by TEXT,
  FOREIGN KEY (assignment_id) REFERENCES assignments (id) ON DELETE CASCADE,
  FOREIGN KEY (student_id) REFERENCES students (id),
  UNIQUE(assignment_id, student_id, attempt_number)
);
```

#### assignment_questions
Question bank for quizzes and exams.

```sql
CREATE TABLE assignment_questions (
  id TEXT PRIMARY KEY,
  assignment_id TEXT NOT NULL,
  question_number INTEGER NOT NULL,
  type TEXT NOT NULL,
  question_text TEXT NOT NULL,
  options TEXT,
  correct_answer TEXT,
  correct_answers TEXT,
  points REAL DEFAULT 1.0,
  explanation TEXT,
  image_url TEXT,
  metadata TEXT,
  FOREIGN KEY (assignment_id) REFERENCES assignments (id) ON DELETE CASCADE
);
```

#### assignment_rubrics
Grading rubrics for assignments.

```sql
CREATE TABLE assignment_rubrics (
  id TEXT PRIMARY KEY,
  assignment_id TEXT NOT NULL,
  name TEXT NOT NULL,
  description TEXT,
  criteria TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (assignment_id) REFERENCES assignments (id) ON DELETE CASCADE
);
```

#### assignment_groups
Group assignments and collaboration.

```sql
CREATE TABLE assignment_groups (
  id TEXT PRIMARY KEY,
  assignment_id TEXT NOT NULL,
  name TEXT NOT NULL,
  description TEXT,
  student_ids TEXT NOT NULL,
  created_at TEXT NOT NULL,
  FOREIGN KEY (assignment_id) REFERENCES assignments (id) ON DELETE CASCADE
);
```

### 6. Grading System

#### grades
Central grading table with flexible grading scales.

```sql
CREATE TABLE grades (
  id TEXT PRIMARY KEY,
  student_id TEXT NOT NULL,
  student_name TEXT NOT NULL,
  teacher_id TEXT NOT NULL,
  course_id TEXT NOT NULL,
  course_name TEXT NOT NULL,
  assignment_id TEXT,
  assignment_name TEXT,
  type TEXT NOT NULL,
  status TEXT NOT NULL,
  scale TEXT NOT NULL,
  numeric_value REAL,
  max_points REAL NOT NULL,
  weight REAL,
  feedback TEXT,
  category TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  graded_at TEXT,
  published_at TEXT,
  FOREIGN KEY (student_id) REFERENCES students (id),
  FOREIGN KEY (teacher_id) REFERENCES teachers (id),
  FOREIGN KEY (course_id) REFERENCES courses (id),
  FOREIGN KEY (assignment_id) REFERENCES assignments (id)
);
```

### 7. Communication System

#### chats
Multi-type chat system for course communication.

```sql
CREATE TABLE chats (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT,
  type TEXT NOT NULL,
  course_id TEXT,
  course_name TEXT,
  participants TEXT NOT NULL,
  participant_details TEXT,
  avatar_url TEXT,
  is_archived INTEGER DEFAULT 0,
  is_muted INTEGER DEFAULT 0,
  is_pinned INTEGER DEFAULT 0,
  allow_student_messages INTEGER DEFAULT 1,
  allow_file_sharing INTEGER DEFAULT 1,
  allow_polls INTEGER DEFAULT 0,
  is_read_only INTEGER DEFAULT 0,
  require_moderation INTEGER DEFAULT 0,
  created_by TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  last_message TEXT,
  unread_count INTEGER DEFAULT 0,
  last_read_at TEXT,
  moderators TEXT,
  admins TEXT
);
```

#### messages
Comprehensive messaging with attachments and reactions.

```sql
CREATE TABLE messages (
  id TEXT PRIMARY KEY,
  chat_id TEXT NOT NULL,
  sender_id TEXT NOT NULL,
  sender_name TEXT NOT NULL,
  sender_role TEXT NOT NULL,
  content TEXT NOT NULL,
  type TEXT NOT NULL,
  status TEXT NOT NULL,
  priority TEXT DEFAULT 'normal',
  reply_to_message_id TEXT,
  attachments TEXT,
  metadata TEXT,
  mentions TEXT,
  reactions TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT,
  read_at TEXT,
  deleted_at TEXT,
  link_url TEXT,
  link_title TEXT,
  link_description TEXT,
  thumbnail_url TEXT,
  poll_options TEXT,
  allow_multiple_votes INTEGER,
  poll_expires_at TEXT,
  system_event_type TEXT,
  system_event_data TEXT,
  thread_count INTEGER DEFAULT 0,
  last_thread_activity TEXT,
  FOREIGN KEY (chat_id) REFERENCES chats (id) ON DELETE CASCADE
);
```

#### message_attachments
File attachments for messages.

```sql
CREATE TABLE message_attachments (
  id TEXT PRIMARY KEY,
  message_id TEXT NOT NULL,
  file_name TEXT NOT NULL,
  file_url TEXT NOT NULL,
  mime_type TEXT NOT NULL,
  file_size INTEGER NOT NULL,
  thumbnail_url TEXT,
  metadata TEXT,
  uploaded_at TEXT NOT NULL,
  FOREIGN KEY (message_id) REFERENCES messages (id) ON DELETE CASCADE
);
```

### 8. Document Submissions

#### document_submissions
Student submissions for questionnaires and forms.

```sql
CREATE TABLE document_submissions (
  id TEXT PRIMARY KEY,
  document_id TEXT NOT NULL,
  student_id TEXT NOT NULL,
  submission_data TEXT NOT NULL,
  submitted_at TEXT NOT NULL,
  grade REAL,
  feedback TEXT,
  FOREIGN KEY (document_id) REFERENCES documents (id) ON DELETE CASCADE,
  UNIQUE(document_id, student_id)
);
```

## Indexes and Performance

### Database Indexes

```sql
-- Message performance indexes
CREATE INDEX idx_messages_chat_id ON messages (chat_id);
CREATE INDEX idx_messages_created_at ON messages (created_at);
CREATE INDEX idx_chats_participants ON chats (participants);

-- Course and enrollment indexes
CREATE INDEX idx_courses_teacher_id ON courses (teacher_id);
CREATE INDEX idx_enrollments_course_id ON course_enrollments (course_id);
CREATE INDEX idx_enrollments_student_id ON course_enrollments (student_id);

-- Assignment and submission indexes
CREATE INDEX idx_assignments_teacher_id ON assignments (teacher_id);
CREATE INDEX idx_assignments_course_id ON assignments (course_id);
CREATE INDEX idx_submissions_assignment_id ON assignment_submissions (assignment_id);
CREATE INDEX idx_submissions_student_id ON assignment_submissions (student_id);

-- Document management indexes
CREATE INDEX idx_documents_teacher_id ON documents (teacher_id);
CREATE INDEX idx_documents_folder_id ON documents (folder_id);
CREATE INDEX idx_documents_course_id ON documents (course_id);

-- Grade tracking indexes
CREATE INDEX idx_grades_teacher_id ON grades (teacher_id);
CREATE INDEX idx_grades_student_id ON grades (student_id);
CREATE INDEX idx_grades_course_id ON grades (course_id);
```

## Relationships and Constraints

### Primary Relationships

1. **Teacher → Courses**: One-to-Many
   - A teacher can have multiple courses
   - Each course belongs to one teacher

2. **Course → Students**: Many-to-Many (via course_enrollments)
   - Students can enroll in multiple courses
   - Courses can have multiple students

3. **Course → Assignments**: One-to-Many
   - Each course can have multiple assignments
   - Each assignment belongs to one course

4. **Assignment → Submissions**: One-to-Many
   - Each assignment can have multiple submissions
   - Each submission belongs to one assignment and one student

5. **Document → Folders**: Many-to-One (Optional)
   - Documents can be organized in folders
   - Folders can contain multiple documents

6. **Chat → Messages**: One-to-Many
   - Each chat can contain multiple messages
   - Each message belongs to one chat

### Foreign Key Constraints

```sql
-- Core relationships
ALTER TABLE courses ADD CONSTRAINT fk_courses_teacher
  FOREIGN KEY (teacher_id) REFERENCES teachers (id) ON DELETE CASCADE;

ALTER TABLE course_enrollments ADD CONSTRAINT fk_enrollments_course
  FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE CASCADE;

ALTER TABLE course_enrollments ADD CONSTRAINT fk_enrollments_student
  FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE CASCADE;

-- Assignment relationships
ALTER TABLE assignments ADD CONSTRAINT fk_assignments_teacher
  FOREIGN KEY (teacher_id) REFERENCES teachers (id);

ALTER TABLE assignments ADD CONSTRAINT fk_assignments_course
  FOREIGN KEY (course_id) REFERENCES courses (id);

ALTER TABLE assignment_submissions ADD CONSTRAINT fk_submissions_assignment
  FOREIGN KEY (assignment_id) REFERENCES assignments (id) ON DELETE CASCADE;

-- Document relationships
ALTER TABLE documents ADD CONSTRAINT fk_documents_course
  FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE SET NULL;

ALTER TABLE documents ADD CONSTRAINT fk_documents_folder
  FOREIGN KEY (folder_id) REFERENCES document_folders (id) ON DELETE SET NULL;

-- Message relationships
ALTER TABLE messages ADD CONSTRAINT fk_messages_chat
  FOREIGN KEY (chat_id) REFERENCES chats (id) ON DELETE CASCADE;

ALTER TABLE message_attachments ADD CONSTRAINT fk_attachments_message
  FOREIGN KEY (message_id) REFERENCES messages (id) ON DELETE CASCADE;
```

## Data Types and Enums

### Assignment Types
- `homework`: Regular homework assignments
- `quiz`: Short quizzes and assessments
- `exam`: Formal examinations
- `project`: Long-term projects
- `lab`: Laboratory exercises
- `essay`: Essay assignments
- `coding`: Programming assignments
- `presentation`: Student presentations

### Assignment Status
- `draft`: Assignment being created
- `published`: Available to students
- `archived`: No longer active
- `completed`: Assignment period ended

### Submission Status
- `draft`: Student working on submission
- `submitted`: Submitted by student
- `graded`: Graded by teacher
- `returned`: Returned to student
- `late`: Late submission

### Grade Types
- `assignment`: Regular assignment grade
- `quiz`: Quiz grade
- `exam`: Examination grade
- `project`: Project grade
- `participation`: Participation grade
- `attendance`: Attendance grade

### Message Types
- `text`: Regular text message
- `file`: File attachment message
- `image`: Image message
- `poll`: Poll/survey message
- `announcement`: Important announcement
- `system`: System-generated message

### Document Types
- `syllabus`: Course syllabus
- `lecture`: Lecture notes
- `assignment`: Assignment document
- `reference`: Reference material
- `questionnaire`: Student questionnaire
- `general`: General document

## Migration Strategy

### Version 1 (Current)
- Initial database schema
- Core functionality for teachers, courses, students
- Basic assignment and grading system
- Document management
- Communication system

### Column Additions (Dynamic)
The app uses dynamic column addition to handle schema evolution:

```dart
Future<void> _addColumnIfNotExists(db, String tableName, String columnName, String columnDefinition) async {
  try {
    await db.rawQuery('SELECT $columnName FROM $tableName LIMIT 1');
  } catch (e) {
    await db.execute('ALTER TABLE $tableName ADD COLUMN $columnName $columnDefinition');
  }
}
```

## Sample Data Examples

### Sample Teacher
```json
{
  "id": "teacher_001",
  "username": "prof_johnson",
  "email": "johnson@university.edu",
  "full_name": "Dr. Sarah Johnson",
  "bio": "Computer Science Professor with 10+ years experience",
  "university": "Tech University",
  "department": "Computer Science",
  "is_active": 1,
  "created_at": "2024-01-15T08:00:00Z",
  "updated_at": "2024-01-15T08:00:00Z"
}
```

### Sample Course
```json
{
  "id": "course_001",
  "teacher_id": "teacher_001",
  "course_code": "CS101",
  "course_name": "Introduction to Programming",
  "department": "Computer Science",
  "semester": "Fall",
  "academic_year": "2024-2025",
  "credits": 3,
  "description": "Learn programming fundamentals using Python",
  "max_students": 35,
  "enrolled_students": 28,
  "status": "active",
  "category": "core",
  "level": "undergraduate"
}
```

### Sample Student
```json
{
  "id": "student_001",
  "student_id": "CS2022001",
  "first_name": "Alice",
  "last_name": "Johnson",
  "email": "alice.johnson@university.edu",
  "faculty_name": "Faculty of Computer Science",
  "department_name": "Computer Science",
  "program": "Bachelor of Computer Science",
  "level": "undergraduate",
  "year_of_study": 3,
  "gpa": 3.75,
  "academic_status": "active"
}
```

### Sample Assignment
```json
{
  "id": "assign_001",
  "teacher_id": "teacher_001",
  "course_id": "course_001",
  "title": "Programming Fundamentals Quiz",
  "description": "Test your understanding of basic programming concepts",
  "type": "quiz",
  "status": "published",
  "max_points": 100.0,
  "passing_grade": 70.0,
  "estimated_minutes": 60,
  "due_date": "2024-02-15T23:59:59Z",
  "is_published": 1,
  "auto_grade": 1
}
```

## Performance Considerations

### Query Optimization
1. **Indexed Queries**: All foreign key relationships are indexed
2. **Pagination**: Large result sets use LIMIT and OFFSET
3. **Filtered Queries**: WHERE clauses on indexed columns
4. **Aggregate Functions**: Use SUM, COUNT, AVG for statistics

### Storage Optimization
1. **Text Fields**: Use TEXT for variable-length strings
2. **Boolean Fields**: Use INTEGER (0/1) for boolean values
3. **Timestamps**: Store as ISO 8601 strings for consistency
4. **JSON Data**: Store complex objects as TEXT with JSON serialization

### Backup and Recovery
1. **Regular Backups**: Export database periodically
2. **Data Validation**: Ensure referential integrity
3. **Error Handling**: Graceful handling of constraint violations
4. **Migration Safety**: Safe column additions and modifications

## Security Considerations

### Data Protection
1. **Password Hashing**: Teacher passwords stored as hashes
2. **Access Control**: Role-based access through teacher_id filtering
3. **Data Validation**: Input validation at service layer
4. **SQL Injection**: Parameterized queries throughout

### Privacy
1. **Student Data**: Protected through enrollment relationships
2. **Document Access**: Access levels and permissions
3. **Message Privacy**: Chat participation controls
4. **Grade Confidentiality**: Teacher-student relationship enforcement

This database structure provides a comprehensive foundation for the School Teacher App, supporting all major functionality including course management, student tracking, assignments, grading, communication, and document management with proper relationships and constraints.