class DatabaseSchema {
  static const int version = 17; // Added from_account_id, to_account_id, completed_at to finance_transactions

  static const String syncMetaFields = '''
      -- Sync metadata fields (unified ID system - no server_id needed)
      sync_status TEXT DEFAULT 'pending',
      last_synced_at TEXT,
      sync_version INTEGER DEFAULT 1,
      is_dirty INTEGER DEFAULT 1,
      conflict_data TEXT,
      sync_hash TEXT,
      retry_count INTEGER DEFAULT 0,
      last_error TEXT''';

  static List<String> get createTableStatements => [
        _teachersTable,
        _departmentsTable,
        _facultiesTable,
        _studentsTable,
        _coursesTable,
        _courseMeetingsTable,
        _courseEnrollmentsTable,
        _syllabiTable,
        _syllabusDownloadsTable,
        _assignmentsTable,
        _assignmentSubmissionsTable,
        _assignmentQuestionsTable,
        _assignmentRubricsTable,
        _assignmentGroupsTable,
        _teacherProfilesTable,
        _teacherEducationTable,
        _teacherExperienceTable,
        _profileImagesTable,
        _documentFoldersTable,
        _documentsTable,
        _documentSubmissionsTable,
        _chatsTable,
        _messagesTable,
        _messageAttachmentsTable,
        _financeTransactionsTable,
        _financeAccountsTable,
        _paymentRequestsTable,
        _syncMetadataTable,
        _syncChangeLogTable,
        _syncQueueTable,
      ];

  static List<String> get createIndexStatements => [
        'CREATE INDEX IF NOT EXISTS idx_teachers_username ON teachers(username)',
        'CREATE INDEX IF NOT EXISTS idx_teachers_email ON teachers(email)',
        'CREATE INDEX IF NOT EXISTS idx_courses_teacher_id ON courses(teacher_id)',
        'CREATE INDEX IF NOT EXISTS idx_students_student_id ON students(student_id)',
        'CREATE INDEX IF NOT EXISTS idx_course_enrollments_course_id ON course_enrollments(course_id)',
        'CREATE INDEX IF NOT EXISTS idx_course_enrollments_student_id ON course_enrollments(student_id)',
        'CREATE INDEX IF NOT EXISTS idx_assignments_course_id ON assignments(course_id)',
        'CREATE INDEX IF NOT EXISTS idx_assignment_submissions_assignment_id ON assignment_submissions(assignment_id)',
        'CREATE INDEX IF NOT EXISTS idx_messages_chat_id ON messages(chat_id)',
        'CREATE INDEX IF NOT EXISTS idx_messages_created_at ON messages(created_at)',
        'CREATE INDEX IF NOT EXISTS idx_chats_participants ON chats(participants)',
        'CREATE INDEX IF NOT EXISTS idx_documents_teacher_id ON documents(teacher_id)',
        'CREATE INDEX IF NOT EXISTS idx_sync_change_log_table_name ON sync_change_log(table_name)',
        'CREATE INDEX IF NOT EXISTS idx_sync_change_log_synced ON sync_change_log(synced)',
      ];

  static const String _teachersTable = '''
    CREATE TABLE teachers (
      id TEXT PRIMARY KEY,
      username TEXT UNIQUE NOT NULL,
      email TEXT UNIQUE,
      full_name TEXT NOT NULL,
      bio TEXT,
      university TEXT NOT NULL,
      department TEXT,
      password TEXT,
      password_hash TEXT,
      profile_image_path TEXT,
      is_active INTEGER DEFAULT 1,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      $syncMetaFields
    )
  ''';

  static const String _departmentsTable = '''
    CREATE TABLE departments (
      id TEXT PRIMARY KEY,
      faculty_id TEXT NOT NULL,
      name TEXT NOT NULL,
      description TEXT,
      head TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      is_active INTEGER DEFAULT 1,
      $syncMetaFields,
      FOREIGN KEY (faculty_id) REFERENCES faculties (id) ON DELETE CASCADE
    )
  ''';

  static const String _facultiesTable = '''
    CREATE TABLE faculties (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      description TEXT,
      dean TEXT,
      is_active INTEGER DEFAULT 1,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      $syncMetaFields
    )
  ''';

  static const String _studentsTable = '''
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
      $syncMetaFields,
      FOREIGN KEY (faculty_id) REFERENCES faculties (id),
      FOREIGN KEY (department_id) REFERENCES departments (id)
    )
  ''';

  static const String _coursesTable = '''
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
      $syncMetaFields,
      FOREIGN KEY (teacher_id) REFERENCES teachers (id) ON DELETE CASCADE
    )
  ''';

  static const String _courseMeetingsTable = '''
    CREATE TABLE course_meetings (
      id TEXT PRIMARY KEY,
      course_id TEXT NOT NULL,
      day_of_week TEXT NOT NULL,
      start_time TEXT NOT NULL,
      end_time TEXT NOT NULL,
      location TEXT,
      meeting_type TEXT DEFAULT 'lecture',
      is_active INTEGER DEFAULT 1,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE CASCADE
    )
  ''';

  static const String _courseEnrollmentsTable = '''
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
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      $syncMetaFields,
      FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE CASCADE,
      FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE CASCADE,
      UNIQUE(course_id, student_id)
    )
  ''';

  static const String _syllabiTable = '''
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
    )
  ''';

  static const String _syllabusDownloadsTable = '''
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
    )
  ''';

  static const String _assignmentsTable = '''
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
      $syncMetaFields,
      FOREIGN KEY (teacher_id) REFERENCES teachers (id),
      FOREIGN KEY (course_id) REFERENCES courses (id)
    )
  ''';

  static const String _assignmentSubmissionsTable = '''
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
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      $syncMetaFields,
      FOREIGN KEY (assignment_id) REFERENCES assignments (id) ON DELETE CASCADE,
      FOREIGN KEY (student_id) REFERENCES students (id),
      UNIQUE(assignment_id, student_id, attempt_number)
    )
  ''';

  static const String _assignmentQuestionsTable = '''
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
    )
  ''';

  static const String _assignmentRubricsTable = '''
    CREATE TABLE assignment_rubrics (
      id TEXT PRIMARY KEY,
      assignment_id TEXT NOT NULL,
      name TEXT NOT NULL,
      description TEXT,
      criteria TEXT NOT NULL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (assignment_id) REFERENCES assignments (id) ON DELETE CASCADE
    )
  ''';

  static const String _assignmentGroupsTable = '''
    CREATE TABLE assignment_groups (
      id TEXT PRIMARY KEY,
      assignment_id TEXT NOT NULL,
      name TEXT NOT NULL,
      description TEXT,
      student_ids TEXT NOT NULL,
      created_at TEXT NOT NULL,
      FOREIGN KEY (assignment_id) REFERENCES assignments (id) ON DELETE CASCADE
    )
  ''';

  static const String _teacherProfilesTable = '''
    CREATE TABLE teacher_profiles (
      teacher_id TEXT PRIMARY KEY,
      title TEXT,
      first_name TEXT,
      last_name TEXT,
      middle_name TEXT,
      preferred_name TEXT,
      display_name TEXT,
      date_of_birth TEXT,
      nationality TEXT,
      languages_spoken TEXT,
      profile_image_url TEXT,
      personal_statement TEXT,
      research_interests TEXT,
      teaching_subjects TEXT,
      specializations TEXT,
      teaching_level TEXT,
      employment_status TEXT DEFAULT 'fullTime',
      employee_id TEXT,
      hire_date TEXT,
      office_location TEXT,
      office_hours TEXT,
      contact_data TEXT,
      home_address_data TEXT,
      work_address_data TEXT,
      education_data TEXT,
      experience_data TEXT,
      certifications TEXT,
      awards TEXT,
      publications TEXT,
      settings_data TEXT,
      preferences_data TEXT,
      is_public INTEGER DEFAULT 1,
      allow_student_contact INTEGER DEFAULT 1,
      show_contact_info INTEGER DEFAULT 1,
      show_personal_info INTEGER DEFAULT 0,
      profile_completion_score REAL DEFAULT 0.0,
      last_profile_update TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      $syncMetaFields,
      FOREIGN KEY (teacher_id) REFERENCES teachers (id) ON DELETE CASCADE
    )
  ''';

  static const String _teacherEducationTable = '''
    CREATE TABLE teacher_education (
      id TEXT PRIMARY KEY,
      teacher_id TEXT NOT NULL,
      institution TEXT NOT NULL,
      degree TEXT NOT NULL,
      field_of_study TEXT,
      graduation_date TEXT,
      gpa REAL,
      honors TEXT,
      thesis TEXT,
      supervisor TEXT,
      description TEXT,
      is_current INTEGER DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      $syncMetaFields,
      FOREIGN KEY (teacher_id) REFERENCES teachers (id) ON DELETE CASCADE
    )
  ''';

  static const String _teacherExperienceTable = '''
    CREATE TABLE teacher_experience (
      id TEXT PRIMARY KEY,
      teacher_id TEXT NOT NULL,
      position TEXT NOT NULL,
      institution TEXT NOT NULL,
      department TEXT,
      location TEXT,
      start_date TEXT NOT NULL,
      end_date TEXT,
      is_current INTEGER DEFAULT 0,
      description TEXT,
      achievements TEXT,
      skills_used TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      $syncMetaFields,
      FOREIGN KEY (teacher_id) REFERENCES teachers (id) ON DELETE CASCADE
    )
  ''';

  static const String _profileImagesTable = '''
    CREATE TABLE profile_images (
      teacher_id TEXT PRIMARY KEY,
      image_path TEXT NOT NULL,
      image_url TEXT,
      thumbnail_path TEXT,
      mime_type TEXT,
      file_size INTEGER,
      uploaded_at TEXT NOT NULL,
      FOREIGN KEY (teacher_id) REFERENCES teachers (id) ON DELETE CASCADE
    )
  ''';

  static const String _documentFoldersTable = '''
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
    )
  ''';

  static const String _documentsTable = '''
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
      $syncMetaFields,
      FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE SET NULL,
      FOREIGN KEY (folder_id) REFERENCES document_folders (id) ON DELETE SET NULL
    )
  ''';

  static const String _documentSubmissionsTable = '''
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
    )
  ''';

  static const String _chatsTable = '''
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
      admins TEXT,
      $syncMetaFields
    )
  ''';

  static const String _messagesTable = '''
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
      $syncMetaFields,
      FOREIGN KEY (chat_id) REFERENCES chats (id) ON DELETE CASCADE
    )
  ''';

  static const String _messageAttachmentsTable = '''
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
    )
  ''';

  static const String _financeTransactionsTable = '''
    CREATE TABLE finance_transactions (
      id TEXT PRIMARY KEY,
      teacher_id TEXT NOT NULL,
      student_id TEXT,
      course_id TEXT,
      syllabus_id TEXT,
      transaction_type TEXT NOT NULL,
      amount REAL NOT NULL,
      currency TEXT DEFAULT 'USD',
      description TEXT,
      category TEXT DEFAULT 'general',
      payment_method TEXT,
      reference_number TEXT,
      status TEXT DEFAULT 'completed',
      is_income INTEGER DEFAULT 1,
      fee_amount REAL DEFAULT 0.0,
      net_amount REAL,
      tax_amount REAL DEFAULT 0.0,
      receipt_path TEXT,
      notes TEXT,
      processed_at TEXT,
      completed_at TEXT,
      from_account_id TEXT,
      to_account_id TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      $syncMetaFields,
      FOREIGN KEY (teacher_id) REFERENCES teachers (id) ON DELETE CASCADE,
      FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE SET NULL,
      FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE SET NULL,
      FOREIGN KEY (syllabus_id) REFERENCES syllabi (id) ON DELETE SET NULL
    )
  ''';

  static const String _financeAccountsTable = '''
    CREATE TABLE finance_accounts (
      id TEXT PRIMARY KEY,
      teacher_id TEXT NOT NULL,
      account_name TEXT NOT NULL,
      account_type TEXT NOT NULL,
      balance REAL DEFAULT 0.0,
      currency TEXT DEFAULT 'USD',
      is_active INTEGER DEFAULT 1,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (teacher_id) REFERENCES teachers (id) ON DELETE CASCADE
    )
  ''';

  static const String _paymentRequestsTable = '''
    CREATE TABLE payment_requests (
      id TEXT PRIMARY KEY,
      teacher_id TEXT NOT NULL,
      student_id TEXT NOT NULL,
      course_id TEXT,
      syllabus_id TEXT,
      amount REAL NOT NULL,
      currency TEXT DEFAULT 'USD',
      description TEXT NOT NULL,
      due_date TEXT,
      status TEXT DEFAULT 'pending',
      payment_method TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (teacher_id) REFERENCES teachers (id) ON DELETE CASCADE,
      FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE CASCADE,
      FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE SET NULL,
      FOREIGN KEY (syllabus_id) REFERENCES syllabi (id) ON DELETE SET NULL
    )
  ''';

  static const String _syncMetadataTable = '''
    CREATE TABLE sync_metadata (
      table_name TEXT PRIMARY KEY,
      last_sync_at TEXT,
      last_checksum TEXT,
      pending_operations INTEGER DEFAULT 0,
      conflict_count INTEGER DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''';

  static const String _syncChangeLogTable = '''
    CREATE TABLE sync_change_log (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      table_name TEXT NOT NULL,
      record_id TEXT NOT NULL,
      operation TEXT NOT NULL,
      data TEXT,
      timestamp TEXT NOT NULL,
      synced INTEGER DEFAULT 0,
      retry_count INTEGER DEFAULT 0
    )
  ''';

  static const String _syncQueueTable = '''
    CREATE TABLE IF NOT EXISTS sync_queue (
      id TEXT PRIMARY KEY,
      entity_type TEXT NOT NULL,
      entity_id TEXT NOT NULL,
      operation TEXT NOT NULL,
      data TEXT,
      priority INTEGER DEFAULT 0,
      retry_count INTEGER DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      scheduled_for TEXT,
      status TEXT DEFAULT 'pending',
      last_error TEXT
    )
  ''';

  static List<String> get allTableNames => [
        'teachers',
        'departments',
        'faculties',
        'students',
        'courses',
        'course_meetings',
        'course_enrollments',
        'syllabi',
        'syllabus_downloads',
        'assignments',
        'assignment_submissions',
        'assignment_questions',
        'assignment_rubrics',
        'assignment_groups',
        'teacher_profiles',
        'teacher_education',
        'teacher_experience',
        'profile_images',
        'document_folders',
        'documents',
        'document_submissions',
        'chats',
        'messages',
        'message_attachments',
        'finance_transactions',
        'finance_accounts',
        'payment_requests',
        'sync_metadata',
        'sync_change_log',
        'sync_queue',
      ];

  static List<String> get syncTableNames => [
        'teachers',
        'departments',
        'faculties',
        'students',
        'courses',
        'course_enrollments',
        'assignments',
        'assignment_submissions',
        'messages',
        'chats',
        'documents',
        'teacher_profiles',
        'teacher_education',
        'teacher_experience',
        'finance_transactions',
      ];
}
