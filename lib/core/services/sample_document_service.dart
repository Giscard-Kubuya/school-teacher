import '../models/document.dart';
import 'document_service.dart';

class SampleDocumentService {
  static final DocumentService _documentService = DocumentService.instance;

  static Future<void> createSampleDocuments(String teacherId) async {
    final sampleDocuments = [
      Document(
        id: 'doc_1',
        teacherId: teacherId,
        title: 'Introduction to Programming Syllabus',
        description: 'Complete syllabus for CS101 - Introduction to Programming course covering fundamentals, objectives, and assessment criteria.',
        type: DocumentType.syllabus,
        category: DocumentCategory.syllabus,
        filePath: await _documentService.createDocumentFile(
          'CS101_Syllabus',
          '''# CS101 - Introduction to Programming Syllabus

## Course Overview
This course introduces students to the fundamental concepts of programming using Python.

## Learning Objectives
- Understand basic programming concepts
- Learn Python syntax and semantics
- Develop problem-solving skills
- Create simple applications

## Assessment
- Assignments: 40%
- Midterm Exam: 25%
- Final Project: 35%

## Schedule
Week 1-4: Python Basics
Week 5-8: Data Structures
Week 9-12: Object-Oriented Programming
Week 13-16: Final Project''',
        ),
        fileSize: 500,
        mimeType: 'text/plain',
        isCreatedInApp: true,
        accessLevel: AccessLevel.public,
        permissions: [DocumentPermission.read, DocumentPermission.download],
        publicationStatus: PublicationStatus.published,
        publishedAt: DateTime.now().subtract(const Duration(days: 10)),
        createdAt: DateTime.now().subtract(const Duration(days: 15)),
        updatedAt: DateTime.now().subtract(const Duration(days: 5)),
        viewCount: 124,
        downloadCount: 45,
      ),

      Document(
        id: 'doc_2',
        teacherId: teacherId,
        title: 'Programming Assignment 1',
        description: 'First programming assignment covering variables, loops, and basic functions.',
        type: DocumentType.general,
        category: DocumentCategory.assignment,
        filePath: await _documentService.createDocumentFile(
          'Assignment_1',
          '''# Programming Assignment 1

## Objective
Create a Python program that demonstrates understanding of variables, loops, and functions.

## Requirements
1. Create a program that calculates the factorial of a number
2. Use a function to implement the calculation
3. Add input validation
4. Include proper documentation

## Submission
Submit your .py file through the course portal by Friday 11:59 PM.

## Grading Criteria
- Correctness: 60%
- Code Quality: 25%
- Documentation: 15%''',
        ),
        fileSize: 300,
        mimeType: 'text/plain',
        isCreatedInApp: true,
        accessLevel: AccessLevel.restricted,
        permissions: [DocumentPermission.read, DocumentPermission.download],
        publicationStatus: PublicationStatus.published,
        publishedAt: DateTime.now().subtract(const Duration(days: 5)),
        createdAt: DateTime.now().subtract(const Duration(days: 8)),
        updatedAt: DateTime.now().subtract(const Duration(days: 2)),
        viewCount: 89,
        downloadCount: 67,
      ),

      Document(
        id: 'doc_3',
        teacherId: teacherId,
        title: 'Course Feedback Survey',
        description: 'Anonymous feedback survey for students to evaluate the course and instructor.',
        type: DocumentType.questionnaire,
        category: DocumentCategory.general,
        filePath: '',
        fileSize: 0,
        mimeType: 'application/json',
        isCreatedInApp: true,
        accessLevel: AccessLevel.public,
        permissions: [DocumentPermission.read, DocumentPermission.write],
        publicationStatus: PublicationStatus.published,
        publishedAt: DateTime.now().subtract(const Duration(days: 3)),
        allowStudentSubmissions: true,
        submissionDeadline: DateTime.now().add(const Duration(days: 7)),
        questions: [
          QuestionnaireQuestion(
            id: 'q1',
            order: 1,
            type: QuestionType.rating,
            question: 'How would you rate the overall course content?',
            required: true,
          ),
          QuestionnaireQuestion(
            id: 'q2',
            order: 2,
            type: QuestionType.multipleChoice,
            question: 'Which topics did you find most challenging?',
            options: ['Variables and Data Types', 'Loops and Conditionals', 'Functions', 'Object-Oriented Programming'],
            required: false,
          ),
          QuestionnaireQuestion(
            id: 'q3',
            order: 3,
            type: QuestionType.text,
            question: 'What suggestions do you have for improving the course?',
            required: false,
          ),
        ],
        createdAt: DateTime.now().subtract(const Duration(days: 5)),
        updatedAt: DateTime.now().subtract(const Duration(days: 1)),
        viewCount: 156,
        downloadCount: 0,
      ),

      Document(
        id: 'doc_4',
        teacherId: teacherId,
        title: 'Midterm Exam - Data Structures',
        description: 'Comprehensive midterm examination covering arrays, lists, stacks, and queues.',
        type: DocumentType.exam,
        category: DocumentCategory.exam,
        filePath: await _documentService.createDocumentFile(
          'Midterm_Exam',
          '''# Midterm Exam - Data Structures
**Time Limit: 90 minutes**
**Total Points: 100**

## Instructions
- Answer all questions
- Show your work for partial credit
- No external resources allowed

## Section A: Multiple Choice (30 points)
1. Which data structure follows LIFO principle?
   a) Queue  b) Stack  c) Array  d) Tree

2. What is the time complexity of insertion in a dynamic array?
   a) O(1)  b) O(n)  c) O(log n)  d) O(n²)

## Section B: Short Answer (40 points)
3. Explain the difference between arrays and linked lists.
4. Implement a simple stack using an array.

## Section C: Programming (30 points)
5. Write a function to reverse a string using a stack.''',
        ),
        fileSize: 800,
        mimeType: 'text/plain',
        isCreatedInApp: true,
        accessLevel: AccessLevel.restricted,
        permissions: [DocumentPermission.read],
        publicationStatus: PublicationStatus.draft,
        requiredCourseIds: ['2'], // CS201 - Data Structures
        minimumGrade: 70.0,
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
        updatedAt: DateTime.now().subtract(const Duration(hours: 6)),
        viewCount: 12,
        downloadCount: 8,
      ),

      Document(
        id: 'doc_5',
        teacherId: teacherId,
        title: 'Premium Study Guide - Advanced Algorithms',
        description: 'Comprehensive study guide with advanced algorithms, examples, and practice problems.',
        type: DocumentType.general,
        category: DocumentCategory.reference,
        filePath: await _documentService.createDocumentFile(
          'Premium_Study_Guide',
          '''# Advanced Algorithms Study Guide

## Table of Contents
1. Dynamic Programming
2. Graph Algorithms
3. Advanced Sorting
4. String Algorithms
5. Practice Problems

## Dynamic Programming
Dynamic programming is an algorithmic paradigm that solves complex problems by breaking them down into simpler subproblems.

### Key Concepts
- Optimal Substructure
- Overlapping Subproblems
- Memoization vs Tabulation

### Examples
1. Fibonacci Sequence
2. Longest Common Subsequence
3. Knapsack Problem

[Content continues with detailed explanations and examples...]''',
        ),
        fileSize: 2500,
        mimeType: 'text/plain',
        isCreatedInApp: true,
        accessLevel: AccessLevel.premium,
        permissions: [DocumentPermission.read, DocumentPermission.download],
        paymentAmount: 9.99,
        paymentCurrency: 'USD',
        publicationStatus: PublicationStatus.published,
        publishedAt: DateTime.now().subtract(const Duration(days: 1)),
        createdAt: DateTime.now().subtract(const Duration(days: 3)),
        updatedAt: DateTime.now().subtract(const Duration(hours: 12)),
        viewCount: 67,
        downloadCount: 23,
      ),
    ];

    // Create sample folders
    final folders = [
      DocumentFolder(
        id: 'folder_1',
        teacherId: teacherId,
        name: 'Course Materials',
        description: 'Main folder for all course-related documents',
        color: FolderColor.blue,
        createdAt: DateTime.now().subtract(const Duration(days: 20)),
        updatedAt: DateTime.now().subtract(const Duration(days: 10)),
        documentCount: 3,
      ),
      DocumentFolder(
        id: 'folder_2',
        teacherId: teacherId,
        name: 'Assignments',
        description: 'Student assignments and projects',
        color: FolderColor.orange,
        createdAt: DateTime.now().subtract(const Duration(days: 15)),
        updatedAt: DateTime.now().subtract(const Duration(days: 3)),
        documentCount: 1,
      ),
      DocumentFolder(
        id: 'folder_3',
        teacherId: teacherId,
        name: 'Exams & Assessments',
        description: 'Exams, quizzes, and assessment materials',
        color: FolderColor.red,
        createdAt: DateTime.now().subtract(const Duration(days: 10)),
        updatedAt: DateTime.now().subtract(const Duration(days: 1)),
        documentCount: 1,
      ),
    ];

    try {
      // Create folders first
      for (var folder in folders) {
        await _documentService.createFolder(folder);
      }

      // Create documents
      for (var document in sampleDocuments) {
        await _documentService.createDocument(document);
      }

      print('Sample documents and folders created successfully!');
    } catch (e) {
      print('Error creating sample documents: $e');
    }
  }
}