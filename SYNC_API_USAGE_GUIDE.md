# School Teacher API - Sync Implementation Usage Guide

## Overview

This document provides comprehensive guidance for using the robust bidirectional sync functionality implemented for the School Teacher Flutter application. The Laravel API backend provides complete synchronization capabilities with conflict resolution, delta sync, and real-time updates.

## API Base URL

**Development:** `http://localhost:8000/api`
**XAMPP Local:** `http://127.0.0.1:8000/api`

## Authentication & Setup

Currently configured for functional use without tokens (as requested). For production:
- Add Laravel Sanctum authentication
- Implement teacher login/logout endpoints
- Add middleware protection to sensitive routes

## Core Sync Concepts

### 1. Bidirectional Synchronization
- **Client to Server**: Flutter app sends local changes to Laravel API
- **Server to Client**: Laravel API sends server changes back to Flutter
- **Delta Sync**: Only changes since last sync are transmitted
- **Conflict Resolution**: Multiple strategies for handling conflicts

### 2. Sync Metadata Fields
All models include sync tracking fields:
```php
'sync_status' => 'synced|pending|conflict|failed'
'server_version' => integer (increments on each change)
'last_sync_at' => timestamp
```

### 3. Sync Actions
- `created` - New record created
- `updated` - Existing record modified
- `deleted` - Record soft-deleted
- `exists` - Record already exists (duplicate prevention)
- `conflict` - Version conflict detected
- `not_found` - Record doesn't exist for update/delete

## API Endpoints

### Health Check
```http
GET /api/health
```
Response:
```json
{
  "success": true,
  "message": "School Teacher API is running",
  "server_time": "2025-09-24T02:05:12.000000Z",
  "version": "1.0.0"
}
```

## Teachers API

### Get All Teachers (with sync filtering)
```http
GET /api/teachers?last_sync_at=2025-09-24T01:00:00.000Z&per_page=20
```

Parameters:
- `last_sync_at` - Only return changes since this timestamp
- `sync_status` - Filter by sync status
- `is_active` - Filter by active status
- `per_page` - Pagination size (default: 15)

### Get Single Teacher
```http
GET /api/teachers/{id}
GET /api/teachers/username/{username}
```

### Create Teacher
```http
POST /api/teachers
Content-Type: application/json

{
  "username": "john_doe",
  "full_name": "John Doe",
  "university": "Test University",
  "department": "Computer Science",
  "email": "john@test.com",
  "password_hash": "hashed_password_123",
  "bio": "Test teacher",
  "client_version": 1,
  "client_sync_id": "flutter-generated-uuid"
}
```

### Update Teacher (with conflict detection)
```http
PUT /api/teachers/{id}
Content-Type: application/json

{
  "bio": "Updated bio",
  "client_version": 2
}
```

**Conflict Response (409):**
```json
{
  "success": false,
  "message": "Sync conflict detected",
  "conflict": {
    "server_version": 3,
    "client_version": 2,
    "server_data": { /* latest server data */ },
    "last_server_update": "2025-09-24T02:05:12.000000Z"
  },
  "sync_action": "conflict"
}
```

### Bulk Sync (Recommended)
```http
POST /api/teachers/bulk-sync
Content-Type: application/json

{
  "operations": [
    {
      "action": "create",
      "id": "uuid-1",
      "data": { /* teacher data */ }
    },
    {
      "action": "update",
      "id": "uuid-2",
      "data": { /* updated fields */ },
      "client_version": 2
    },
    {
      "action": "delete",
      "id": "uuid-3"
    }
  ],
  "last_sync_at": "2025-09-24T01:00:00.000Z"
}
```

**Bulk Sync Response:**
```json
{
  "success": true,
  "data": {
    "client_operations": [
      {
        "id": "uuid-1",
        "sync_action": "created",
        "data": { /* created record */ }
      }
    ],
    "server_changes": [ /* records changed on server */ ],
    "conflicts": [ /* any conflicts detected */ ]
  },
  "meta": {
    "sync_token": "2025-09-24T02:05:12.000000Z",
    "server_time": "2025-09-24T02:05:12.000000Z",
    "operations_count": 3,
    "conflicts_count": 0
  }
}
```

### Sync Status
```http
GET /api/teachers/sync/status
```

Response:
```json
{
  "success": true,
  "data": {
    "total_teachers": 15,
    "pending_sync": 2,
    "conflict_count": 0,
    "last_activity": "2025-09-24T02:05:12.000000Z",
    "server_time": "2025-09-24T02:05:12.000000Z"
  }
}
```

## Students API

Same pattern as Teachers API:
- `GET /api/students` - List with sync filtering
- `GET /api/students/{id}` - Get single student
- `GET /api/students/student-id/{studentId}` - Get by university ID
- `POST /api/students` - Create student
- `PUT /api/students/{id}` - Update student
- `DELETE /api/students/{id}` - Soft delete
- `POST /api/students/bulk-sync` - Bulk operations
- `GET /api/students/sync/status` - Sync status

**Additional Student Filters:**
- `faculty_id` - Filter by faculty
- `department_id` - Filter by department
- `level` - undergraduate, graduate, doctoral

## Courses API

Following same patterns:
- Complete CRUD operations
- Bulk sync capabilities
- Teacher-specific filtering: `?teacher_id={id}`
- Status filtering: `?status=active`
- Academic year filtering: `?semester=fall&academic_year=2024`

## Assignments API

Full assignment management:
- Teacher-course relationship validation
- Due date filtering and sorting
- Type-based filtering (assignment, quiz, exam, project)
- Status filtering (draft, published, completed)
- Priority levels (low, medium, high, urgent)

## Flutter Integration Examples

### 1. Initial Sync (First Time)
```dart
class SyncService {
  Future<void> performInitialSync() async {
    try {
      // Get all records without last_sync_at parameter
      final response = await dio.get('/api/teachers');

      if (response.data['success']) {
        final teachers = response.data['data'] as List;
        final syncToken = response.data['meta']['sync_token'];

        // Save to local database
        await localDb.insertTeachers(teachers);
        await localDb.updateSyncToken('teachers', syncToken);
      }
    } catch (e) {
      // Handle sync errors
      print('Initial sync failed: $e');
    }
  }
}
```

### 2. Delta Sync (Subsequent Syncs)
```dart
Future<void> performDeltaSync() async {
  final lastSyncAt = await localDb.getLastSyncToken('teachers');

  final response = await dio.get('/api/teachers', queryParameters: {
    'last_sync_at': lastSyncAt,
  });

  if (response.data['success']) {
    final changes = response.data['data'] as List;
    final newSyncToken = response.data['meta']['sync_token'];

    // Process server changes
    for (final change in changes) {
      await localDb.updateTeacher(change);
    }

    await localDb.updateSyncToken('teachers', newSyncToken);
  }
}
```

### 3. Bulk Sync with Local Changes
```dart
Future<void> syncLocalChanges() async {
  final pendingChanges = await localDb.getPendingChanges('teachers');
  final lastSyncAt = await localDb.getLastSyncToken('teachers');

  final operations = pendingChanges.map((change) => {
    'action': change.action, // 'create', 'update', 'delete'
    'id': change.id,
    'data': change.data,
    'client_version': change.version,
  }).toList();

  final response = await dio.post('/api/teachers/bulk-sync', data: {
    'operations': operations,
    'last_sync_at': lastSyncAt,
  });

  if (response.data['success']) {
    final results = response.data['data'];

    // Process results
    for (final result in results['client_operations']) {
      await handleSyncResult(result);
    }

    // Process server changes
    for (final change in results['server_changes']) {
      await localDb.updateFromServer(change);
    }

    // Handle conflicts
    for (final conflict in results['conflicts']) {
      await handleConflict(conflict);
    }

    final newSyncToken = response.data['meta']['sync_token'];
    await localDb.updateSyncToken('teachers', newSyncToken);
  }
}
```

### 4. Conflict Resolution
```dart
Future<void> handleConflict(Map<String, dynamic> conflict) async {
  final conflictStrategy = await getConflictResolutionStrategy();

  switch (conflictStrategy) {
    case ConflictStrategy.serverWins:
      await localDb.updateFromServer(conflict['server_data']);
      break;

    case ConflictStrategy.clientWins:
      // Force update with higher version
      await retryUpdate(conflict['id'], forceUpdate: true);
      break;

    case ConflictStrategy.manual:
      await showConflictResolutionUI(conflict);
      break;
  }
}
```

## Best Practices

### 1. Sync Timing
- **On App Start**: Perform delta sync
- **Periodic Background**: Every 5-10 minutes when online
- **On Network Reconnect**: Immediate sync
- **Before Critical Actions**: Ensure data is current

### 2. Error Handling
```dart
class SyncErrorHandler {
  static Future<void> handleSyncError(Exception error) async {
    if (error is DioError) {
      switch (error.response?.statusCode) {
        case 409: // Conflict
          await handleConflict(error.response?.data);
          break;
        case 422: // Validation Error
          await handleValidationError(error.response?.data);
          break;
        case 500: // Server Error
          await scheduleRetry();
          break;
      }
    }
  }
}
```

### 3. Performance Optimization
- Use pagination for large datasets
- Implement incremental sync tokens
- Cache frequently accessed data
- Use background sync services
- Implement retry mechanisms with exponential backoff

### 4. Data Integrity
- Always validate API responses
- Implement transaction-based local updates
- Use foreign key constraints
- Regular integrity checks
- Backup before major sync operations

## Monitoring & Debugging

### Sync Status Endpoints
Each entity has a sync status endpoint for monitoring:
- `/api/teachers/sync/status`
- `/api/students/sync/status`
- `/api/courses/sync/status`
- `/api/assignments/sync/status`

### Logging
Laravel logs all sync operations. Check:
- `storage/logs/laravel.log`
- Sync conflicts and resolutions
- Performance metrics
- Error tracking

### Testing Sync Functionality
```bash
# Test API endpoints
curl -X GET "http://localhost:8000/api/health"
curl -X GET "http://localhost:8000/api/teachers/sync/status"

# Test conflict scenarios
curl -X PUT "http://localhost:8000/api/teachers/{id}" \
  -H "Content-Type: application/json" \
  -d '{"bio": "Updated", "client_version": 1}'
```

## Production Deployment Checklist

- [ ] Enable authentication (Laravel Sanctum)
- [ ] Configure HTTPS
- [ ] Set up proper CORS headers
- [ ] Configure production database
- [ ] Set up monitoring and logging
- [ ] Implement rate limiting
- [ ] Configure cache for performance
- [ ] Set up automated backups
- [ ] Configure WebSocket server for real-time sync
- [ ] Implement API versioning

## Troubleshooting

### Common Issues

**1. Sync Conflicts**
- Check server_version vs client_version
- Implement appropriate conflict resolution
- Review conflict logs in Laravel

**2. Performance Issues**
- Reduce sync frequency
- Implement pagination
- Use bulk operations
- Optimize database queries

**3. Network Issues**
- Implement retry logic
- Cache last sync tokens
- Handle offline scenarios
- Use queue workers for heavy operations

**4. Data Inconsistency**
- Verify foreign key relationships
- Check model validation rules
- Review transaction boundaries
- Implement data integrity checks

## Support

For technical support or questions about the sync implementation:
1. Check the implementation roadmap in `SYNC_IMPLEMENTATION_ROADMAP.md`
2. Review API route definitions in `routes/api.php`
3. Examine model implementations in `app/Models/SchoolApp/`
4. Test endpoints using the provided curl examples

The sync system is designed to be robust, efficient, and maintainable. It provides complete bidirectional synchronization with conflict resolution while maintaining data integrity across Flutter and Laravel platforms.