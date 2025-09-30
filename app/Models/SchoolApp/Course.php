<?php

namespace App\Models\SchoolApp;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Support\Str;

class Course extends Model
{
    use SoftDeletes, HasUuids;

    protected $table = 'courses';
    protected $keyType = 'string';
    public $incrementing = false;

    protected $fillable = [
        'id',
        'teacher_id',
        'course_code',
        'course_name',
        'department',
        'semester',
        'academic_year',
        'credits',
        'description',
        'is_active',
        'max_students',
        'enrolled_students',
        'status',
        'prerequisites',
        'meetings',
        'image_url',
        'category',
        'level',
        'last_sync_at',
        'sync_status',
        'server_version',
    ];

    protected $casts = [
        'credits' => 'integer',
        'max_students' => 'integer',
        'enrolled_students' => 'integer',
        'is_active' => 'boolean',
        'prerequisites' => 'array',
        'meetings' => 'array',
        'last_sync_at' => 'datetime',
        'server_version' => 'integer',
        'created_at' => 'datetime',
        'updated_at' => 'datetime',
        'deleted_at' => 'datetime',
    ];

    protected $attributes = [
        'credits' => 3,
        'max_students' => 30,
        'enrolled_students' => 0,
        'is_active' => true,
        'status' => 'draft',
        'category' => 'core',
        'level' => 'undergraduate',
        'semester' => 'Fall',
        'academic_year' => '2024-2025',
        'sync_status' => 'synced',
        'server_version' => 1,
    ];

    // Relationships matching Flutter models exactly
    public function teacher()
    {
        return $this->belongsTo(Teacher::class, 'teacher_id');
    }

    public function assignments()
    {
        return $this->hasMany(Assignment::class, 'course_id');
    }

    public function enrollments()
    {
        return $this->hasMany(CourseEnrollment::class, 'course_id');
    }

    public function students()
    {
        return $this->belongsToMany(Student::class, 'course_enrollments', 'course_id', 'student_id')
                    ->withPivot(['enrolled_at', 'status', 'final_grade', 'grade_note', 'attendance_count', 'total_sessions'])
                    ->withTimestamps();
    }

    public function grades()
    {
        return $this->hasMany(Grade::class, 'course_id');
    }

    public function documents()
    {
        return $this->hasMany(Document::class, 'course_id');
    }

    public function schedules()
    {
        return $this->hasMany(Schedule::class, 'course_id');
    }

    public function meetings()
    {
        return $this->hasMany(CourseMeeting::class, 'course_id');
    }

    // Business logic methods matching Flutter CourseService
    public function canEnrollMore()
    {
        return $this->enrolled_students < $this->max_students;
    }

    public function getAvailableSlots()
    {
        return $this->max_students - $this->enrolled_students;
    }

    public function isEnrollmentFull()
    {
        return $this->enrolled_students >= $this->max_students;
    }

    public function isActive()
    {
        return $this->is_active && $this->status === 'active';
    }

    public function canBePublished()
    {
        return $this->status === 'draft';
    }

    public function hasPrerequisites()
    {
        return !empty($this->prerequisites);
    }

    // Computed properties matching Flutter getters
    public function getFullNameAttribute()
    {
        return $this->course_code . ' - ' . $this->course_name;
    }

    public function getEnrollmentStatusAttribute()
    {
        if ($this->isEnrollmentFull()) {
            return 'Full';
        } elseif ($this->enrolled_students > ($this->max_students * 0.8)) {
            return 'Almost Full';
        } else {
            return 'Available';
        }
    }

    public function getStatusDisplayAttribute()
    {
        return ucfirst($this->status);
    }

    public function getCategoryDisplayAttribute()
    {
        return ucfirst($this->category);
    }

    public function getLevelDisplayAttribute()
    {
        return ucfirst($this->level);
    }

    // Sync methods for bidirectional sync
    public function markForSync($operation = 'update')
    {
        $this->update([
            'sync_status' => 'pending',
            'server_version' => $this->server_version + 1,
            'last_sync_at' => now(),
        ]);
    }

    public function markSynced()
    {
        $this->update([
            'sync_status' => 'synced',
            'last_sync_at' => now(),
        ]);
    }

    public function hasConflict($clientVersion)
    {
        return $this->server_version > $clientVersion && $this->sync_status === 'pending';
    }

    // Scopes for filtering and sync
    public function scopeByTeacher($query, $teacherId)
    {
        return $query->where('teacher_id', $teacherId);
    }

    public function scopeForTeacher($query, $teacherId)
    {
        return $query->where('teacher_id', $teacherId);
    }

    public function scopeByStatus($query, $status)
    {
        return $query->where('status', $status);
    }

    public function scopeByCategory($query, $category)
    {
        return $query->where('category', $category);
    }

    public function scopeByLevel($query, $level)
    {
        return $query->where('level', $level);
    }

    public function scopeBySemester($query, $semester, $academicYear = null)
    {
        $query = $query->where('semester', $semester);
        if ($academicYear) {
            $query = $query->where('academic_year', $academicYear);
        }
        return $query;
    }

    public function scopeActive($query)
    {
        return $query->where('is_active', true)->where('status', 'active');
    }

    public function scopePendingSync($query)
    {
        return $query->where('sync_status', 'pending');
    }

    public function scopeForSync($query, $lastSyncAt = null)
    {
        if ($lastSyncAt) {
            return $query->where('updated_at', '>', $lastSyncAt);
        }
        return $query;
    }

    // Model events for automatic sync
    protected static function booted()
    {
        static::creating(function ($course) {
            if (empty($course->id)) {
                $course->id = (string) Str::uuid();
            }
            // Don't auto-mark for sync if sync_status is already set (API calls)
            if (!isset($course->sync_status)) {
                $course->markForSync('create');
            }
        });

        static::updating(function ($course) {
            if ($course->isDirty() && !$course->isDirty(['sync_status', 'last_sync_at'])) {
                // Don't auto-mark for sync if this is a sync operation itself
                if (!$course->isDirty(['sync_status', 'is_dirty', 'last_synced_at'])) {
                    $course->markForSync('update');
                }
            }
        });

        static::deleting(function ($course) {
            $course->markForSync('delete');
        });
    }

    // Convert to Flutter-compatible format
    public function toFlutterFormat()
    {
        return [
            'id' => $this->id,
            'teacher_id' => $this->teacher_id,
            'course_code' => $this->course_code,
            'course_name' => $this->course_name,
            'department' => $this->department,
            'semester' => $this->semester,
            'academic_year' => $this->academic_year,
            'credits' => $this->credits,
            'description' => $this->description,
            'is_active' => $this->is_active,
            'max_students' => $this->max_students,
            'enrolled_students' => $this->enrolled_students,
            'status' => $this->status,
            'prerequisites' => $this->prerequisites,
            'meetings' => $this->meetings,
            'image_url' => $this->image_url,
            'category' => $this->category,
            'level' => $this->level,
            'created_at' => $this->created_at->toISOString(),
            'updated_at' => $this->updated_at->toISOString(),
            // Computed properties
            'full_name' => $this->full_name,
            'enrollment_status' => $this->enrollment_status,
            'status_display' => $this->status_display,
            'category_display' => $this->category_display,
            'level_display' => $this->level_display,
            // Sync metadata
            'sync_status' => $this->sync_status,
            'server_version' => $this->server_version,
            'last_sync_at' => $this->last_sync_at?->toISOString(),
        ];
    }
}