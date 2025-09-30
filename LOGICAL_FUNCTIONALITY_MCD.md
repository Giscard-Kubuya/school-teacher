# School Teacher App - Logical Functionality (MCD)

## Modèle Conceptuel de Données & Business Logic

This document presents the logical functionality and conceptual data model of the School Teacher App, showing how all entities interact and the business rules that govern the system.

## 🏗️ System Architecture Overview

```
┌─────────────────────────────────────────────────────────────────┐
│                    SCHOOL TEACHER APP                          │
│                   Logical Architecture                         │
└─────────────────────────────────────────────────────────────────┘

┌─────────────┐    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│   TEACHER   │────│   COURSE    │────│   STUDENT   │────│  DOCUMENT   │
│ (Identity)  │    │ (Learning)  │    │ (Learner)   │    │ (Content)   │
└─────────────┘    └─────────────┘    └─────────────┘    └─────────────┘
       │                   │                   │                   │
       │                   │                   │                   │
       ▼                   ▼                   ▼                   ▼
┌─────────────┐    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│  FINANCE    │────│ ASSIGNMENT  │────│   GRADES    │────│  MESSAGES   │
│ (Economy)   │    │(Assessment) │    │(Evaluation) │    │(Communication)│
└─────────────┘    └─────────────┘    └─────────────┘    └─────────────┘
```

## 📊 Conceptual Data Model (MCD)

### 🎯 **Core Entities & Relationships**

```mermaid
erDiagram
    TEACHER ||--o{ COURSE : manages
    TEACHER ||--o{ ASSIGNMENT : creates
    TEACHER ||--o{ DOCUMENT : uploads
    TEACHER ||--|| BALANCE : owns
    TEACHER ||--o{ TRANSACTION : performs

    COURSE ||--o{ ENROLLMENT : contains
    COURSE ||--o{ ASSIGNMENT : includes
    COURSE ||--o{ DOCUMENT : has_materials

    STUDENT ||--o{ ENROLLMENT : participates
    STUDENT ||--o{ SUBMISSION : submits
    STUDENT ||--o{ GRADE : receives
    STUDENT ||--o{ MESSAGE : exchanges
    STUDENT ||--o{ PAYMENT : makes

    ASSIGNMENT ||--o{ SUBMISSION : receives
    ASSIGNMENT ||--o{ GRADE : generates

    DOCUMENT ||--o{ PAYMENT : requires
    DOCUMENT ||--o{ DOWNLOAD : tracks

    TRANSACTION ||--o{ PAYMENT : records
```

## 🔄 Business Logic Flow

### **1. Academic Management Flow**

```
┌─────────────┐    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│   TEACHER   │───▶│   COURSE    │───▶│  STUDENT    │───▶│ ENROLLMENT  │
│  Creates    │    │  Defines    │    │  Joins      │    │  Manages    │
│  Manages    │    │  Structure  │    │  Learns     │    │  Tracks     │
└─────────────┘    └─────────────┘    └─────────────┘    └─────────────┘
       │                   │                   │                   │
       ▼                   ▼                   ▼                   ▼
┌─────────────┐    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│ ASSIGNMENT  │───▶│ SUBMISSION  │───▶│   GRADES    │───▶│ ANALYTICS   │
│  Assigns    │    │  Evaluates  │    │  Records    │    │  Reports    │
│  Deadlines  │    │  Feedback   │    │  Progress   │    │  Statistics │
└─────────────┘    └─────────────┘    └─────────────┘    └─────────────┘
```

### **2. Financial Management Flow**

```
┌─────────────┐    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│   STUDENT   │───▶│   PAYMENT   │───▶│ TRANSACTION │───▶│   BALANCE   │
│  Requests   │    │  Processes  │    │  Records    │    │  Updates    │
│  Syllabus   │    │  Method     │    │  Validates  │    │  Reflects   │
└─────────────┘    └─────────────┘    └─────────────┘    └─────────────┘
       │                   │                   │                   │
       ▼                   ▼                   ▼                   ▼
┌─────────────┐    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│  DOCUMENT   │───▶│  DOWNLOAD   │───▶│  REVENUE    │───▶│ ANALYTICS   │
│  Unlocks    │    │  Tracks     │    │  Generates  │    │  Financial  │
│  Access     │    │  Usage      │    │  Income     │    │  Reports    │
└─────────────┘    └─────────────┘    └─────────────┘    └─────────────┘
```

### **3. Communication Flow**

```
┌─────────────┐    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│   TEACHER   │◄──▶│   MESSAGE   │◄──▶│   STUDENT   │───▶│    CHAT     │
│  Sends      │    │  Routes     │    │  Receives   │    │  Organizes  │
│  Announces  │    │  Delivers   │    │  Responds   │    │  Threads    │
└─────────────┘    └─────────────┘    └─────────────┘    └─────────────┘
       │                   │                   │                   │
       ▼                   ▼                   ▼                   ▼
┌─────────────┐    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│ ATTACHMENT  │───▶│ NOTIFICATION│───▶│   STATUS    │───▶│   ARCHIVE   │
│  Shares     │    │  Alerts     │    │  Tracks     │    │  Stores     │
│  Files      │    │  Updates    │    │  Read/Unread│    │  History    │
└─────────────┘    └─────────────┘    └─────────────┘    └─────────────┘
```

## 🎯 Entity Definitions & Business Rules

### **TEACHER** (Central Entity)

```
┌─────────────────────────────────────┐
│             TEACHER                 │
├─────────────────────────────────────┤
│ • Unique Identifier                 │
│ • Authentication Credentials        │
│ • Personal Information              │
│ • Professional Details              │
│ • Department/Faculty Assignment     │
└─────────────────────────────────────┘

Business Rules:
✅ Can manage multiple courses
✅ Can create assignments for their courses
✅ Can communicate with enrolled students
✅ Can track financial transactions
✅ Must authenticate to access system
```

### **STUDENT** (Learner Entity)

```
┌─────────────────────────────────────┐
│             STUDENT                 │
├─────────────────────────────────────┤
│ • Unique Identifier                 │
│ • Personal Information              │
│ • Academic Details                  │
│ • Contact Information               │
│ • Enrollment History                │
└─────────────────────────────────────┘

Business Rules:
✅ Can enroll in multiple courses
✅ Can submit assignments
✅ Can receive grades and feedback
✅ Can purchase course materials
✅ Can communicate with teachers
```

### **COURSE** (Learning Container)

```
┌─────────────────────────────────────┐
│             COURSE                  │
├─────────────────────────────────────┤
│ • Course Code & Name                │
│ • Description & Objectives          │
│ • Duration & Schedule               │
│ • Enrollment Limits                 │
│ • Status (Active/Inactive)          │
└─────────────────────────────────────┘

Business Rules:
✅ Must be managed by one teacher
✅ Can have multiple enrolled students
✅ Can contain multiple assignments
✅ Can have associated documents
✅ Tracks enrollment and progress
```

### **ASSIGNMENT** (Assessment Entity)

```
┌─────────────────────────────────────┐
│           ASSIGNMENT                │
├─────────────────────────────────────┤
│ • Type (Homework/Quiz/Exam)         │
│ • Instructions & Requirements       │
│ • Due Date & Time Limits            │
│ • Grading Criteria                  │
│ • Submission Settings               │
└─────────────────────────────────────┘

Business Rules:
✅ Must belong to a course
✅ Must have a due date
✅ Can accept multiple submissions
✅ Generates grades upon completion
✅ Tracks submission status
```

### **FINANCE** (Economic Entity)

```
┌─────────────────────────────────────┐
│            FINANCE                  │
├─────────────────────────────────────┤
│ • Balance Management                │
│ • Transaction Tracking              │
│ • Payment Processing                │
│ • Revenue Analytics                 │
│ • Multi-Currency Support            │
└─────────────────────────────────────┘

Business Rules:
✅ Each teacher has one balance
✅ Transactions must be validated
✅ Payments trigger balance updates
✅ Revenue tracked by source
✅ Support multiple currencies
```

### **DOCUMENT** (Content Entity)

```
┌─────────────────────────────────────┐
│            DOCUMENT                 │
├─────────────────────────────────────┤
│ • File Management                   │
│ • Access Control                    │
│ • Payment Requirements              │
│ • Download Tracking                 │
│ • Version Control                   │
└─────────────────────────────────────┘

Business Rules:
✅ Can be free or paid
✅ Access controlled by permissions
✅ Payment required for some content
✅ Download tracking for analytics
✅ Organized in folders
```

## 🔗 Functional Relationships

### **1. Enrollment Management**

```
TEACHER ──manages──> COURSE ──contains──> ENROLLMENT ──links──> STUDENT

Flow:
1. Teacher creates course
2. Sets enrollment parameters
3. Students request enrollment
4. Teacher approves/manages enrollment
5. System tracks enrollment status
```

### **2. Assignment Lifecycle**

```
TEACHER ──creates──> ASSIGNMENT ──receives──> SUBMISSION ──generates──> GRADE

Flow:
1. Teacher designs assignment
2. Sets deadline and criteria
3. Students submit work
4. Teacher/System evaluates
5. Grade recorded and shared
```

### **3. Financial Transaction**

```
STUDENT ──initiates──> PAYMENT ──creates──> TRANSACTION ──updates──> BALANCE

Flow:
1. Student requests paid content
2. Payment processed
3. Transaction recorded
4. Teacher balance updated
5. Content access granted
```

### **4. Communication Chain**

```
TEACHER ◄──exchanges──► MESSAGE ◄──exchanges──► STUDENT

Flow:
1. Either party initiates communication
2. Message routed through system
3. Delivery confirmation
4. Read status tracking
5. Response handling
```

## 📈 Data Flow Patterns

### **Create Operations**

```
USER INPUT ──validates──> BUSINESS LOGIC ──stores──> DATABASE ──confirms──> UI UPDATE

Example: Creating Assignment
1. Teacher fills assignment form
2. System validates requirements
3. Business rules check course ownership
4. Data stored in database
5. UI shows success confirmation
```

### **Read Operations**

```
USER REQUEST ──authorizes──> DATA RETRIEVAL ──filters──> BUSINESS LOGIC ──presents──> UI

Example: Viewing Student Grades
1. Teacher requests grade view
2. System checks teacher permissions
3. Retrieves relevant student data
4. Applies privacy filters
5. Displays formatted results
```

### **Update Operations**

```
USER CHANGE ──validates──> BUSINESS RULES ──updates──> DATABASE ──syncs──> RELATED DATA

Example: Processing Payment
1. Student initiates payment
2. System validates payment method
3. Business rules check amounts
4. Updates transaction records
5. Syncs balance and access rights
```

### **Delete Operations**

```
USER REQUEST ──confirms──> DEPENDENCY CHECK ──cascades──> DATABASE ──cleanup──> UI REFRESH

Example: Deleting Course
1. Teacher requests course deletion
2. System confirms intent
3. Checks for dependent data
4. Cascades deletion rules
5. Refreshes interface
```

## 🎯 Business Process Flows

### **Student Enrollment Process**

```
┌─────────────┐    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│   START     │───▶│  DISCOVER   │───▶│   REQUEST   │───▶│  APPROVAL   │
│  Interest   │    │   Course    │    │ Enrollment  │    │  Process    │
└─────────────┘    └─────────────┘    └─────────────┘    └─────────────┘
                           │                   │                   │
                           ▼                   ▼                   ▼
┌─────────────┐    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│   ACCESS    │◄───│  CONFIRM    │◄───│   NOTIFY    │◄───│   VALIDATE  │
│  Granted    │    │ Enrollment  │    │   Status    │    │ Eligibility │
└─────────────┘    └─────────────┘    └─────────────┘    └─────────────┘
```

### **Assignment Grading Process**

```
┌─────────────┐    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│ SUBMISSION  │───▶│ EVALUATION  │───▶│   GRADING   │───▶│ FEEDBACK    │
│  Received   │    │  Criteria   │    │  Process    │    │  Delivery   │
└─────────────┘    └─────────────┘    └─────────────┘    └─────────────┘
       │                   │                   │                   │
       ▼                   ▼                   ▼                   ▼
┌─────────────┐    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│ PLAGIARISM  │───▶│  RUBRIC     │───▶│   GRADE     │───▶│  ANALYTICS  │
│   Check     │    │ Application │    │  Recording  │    │  Update     │
└─────────────┘    └─────────────┘    └─────────────┘    └─────────────┘
```

### **Payment Processing Flow**

```
┌─────────────┐    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│   CONTENT   │───▶│  PAYMENT    │───▶│ VALIDATION  │───▶│ TRANSACTION │
│   Request   │    │  Required   │    │  Process    │    │  Recording  │
└─────────────┘    └─────────────┘    └─────────────┘    └─────────────┘
       │                   │                   │                   │
       ▼                   ▼                   ▼                   ▼
┌─────────────┐    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│   ACCESS    │◄───│   BALANCE   │◄───│  RECEIPT    │◄───│ CONFIRMATION│
│  Granted    │    │   Update    │    │ Generation  │    │   Sent      │
└─────────────┘    └─────────────┘    └─────────────┘    └─────────────┘
```

## 🔍 System Integration Points

### **Cross-Module Dependencies**

```
┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│ DOCUMENTS   │◄──▶│  FINANCE    │◄──▶│   USERS     │
│ Management  │    │ Processing  │    │ Management  │
└─────────────┘    └─────────────┘    └─────────────┘
       ▲                   ▲                   ▲
       │                   │                   │
       ▼                   ▼                   ▼
┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│ ASSIGNMENTS │◄──▶│   GRADES    │◄──▶│ MESSAGING   │
│  System     │    │  Tracking   │    │  System     │
└─────────────┘    └─────────────┘    └─────────────┘
```

### **Data Synchronization**

```
Real-time Updates:
• Grade changes → Student notifications
• Payment completion → Content access
• Assignment deadlines → Reminder system
• Enrollment changes → Course updates

Batch Operations:
• Daily analytics generation
• Weekly progress reports
• Monthly financial summaries
• Semester grade calculations
```

## 🎯 Key Business Logic Rules

### **Academic Rules**

- ✅ Students can only submit to assignments in courses they're enrolled in
- ✅ Teachers can only grade assignments for their courses
- ✅ Grades must follow the defined grading scale
- ✅ Assignment deadlines are enforced with late penalties

### **Financial Rules**

- ✅ Payments must be completed before content access
- ✅ Refunds follow institutional policies
- ✅ Balance updates are atomic and auditable
- ✅ Multi-currency support with conversion tracking

### **Security Rules**

- ✅ Data access restricted by user roles
- ✅ Student data privacy protection
- ✅ Secure payment processing
- ✅ Audit trails for all transactions

### **Data Integrity Rules**

- ✅ Referential integrity maintained across all relationships
- ✅ Cascade deletion for dependent records
- ✅ Backup and recovery procedures
- ✅ Version control for critical data

This logical functionality model provides developers with a comprehensive understanding of how the School Teacher App operates, including entity relationships, business processes, and system integration points. It serves as a blueprint for understanding the application's architecture and extending its functionality.
