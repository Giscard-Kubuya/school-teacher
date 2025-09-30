<?php

namespace App\Models\SchoolApp;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Support\Str;

class CourseEnrollment extends Model
{
    use SoftDeletes, HasUuids;

    protected $table = 'course_enrollments';
    protected $keyType = 'string';
    public $incrementing = false;

    protected $fillable = [
        'id',
        'student_id',
        'course_id',
        'teacher_id',
        'enrolled_at',
        'status',
        'final_grade',
        'grade_note',
        'attendance_count',
        'total_sessions',
        'completion_percentage',
        'is_active',
        'last_sync_at',
        'sync_status',
        'server_version',
    ];

    protected $casts = [
        'enrolled_at' => 'datetime',
        'final_grade' => 'decimal:2',
        'attendance_count' => 'integer',
        'total_sessions' => 'integer',
        'completion_percentage' => 'decimal:2',
        'is_active' => 'boolean',
        'last_sync_at' => 'datetime',
        'server_version' => 'integer',
        'created_at' => 'datetime',
        'updated_at' => 'datetime',
        'deleted_at' => 'datetime',
    ];

    protected $attributes = [
        'status' => 'enrolled',
        'attendance_count' => 0,
        'total_sessions' => 0,
        'completion_percentage' => 0,
        'is_active' => true,
        'sync_status' => 'synced',
        'server_version' => 1,
    ];

    // Relationships
    public function student()
    {
        return $this->belongsTo(Student::class, 'student_id');
    }

    public function course()
    {
        return $this->belongsTo(Course::class, 'course_id');
    }

    public function teacher()
    {
        return $this->belongsTo(Teacher::class, 'teacher_id');
    }

    // Sync methods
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

    // Scopes
    public function scopeForTeacher($query, $teacherId)
    {
        return $query->where('teacher_id', $teacherId);
    }

    public function scopeForStudent($query, $studentId)
    {
        return $query->where('student_id', $studentId);
    }

    public function scopeActive($query)
    {
        return $query->where('is_active', true);
    }

    // Model events
    protected static function booted()
    {
        static::creating(function ($enrollment) {
            if (empty($enrollment->id)) {
                $enrollment->id = (string) Str::uuid();
            }
            $enrollment->markForSync('create');
        });

        static::updating(function ($enrollment) {
            if ($enrollment->isDirty() && !$enrollment->isDirty(['sync_status', 'last_sync_at'])) {
                $enrollment->markForSync('update');
            }
        });

        static::deleting(function ($enrollment) {
            $enrollment->markForSync('delete');
        });
    }

    // Convert to Flutter format
    public function toFlutterFormat()
    {
        return [
            'id' => $this->id,
            'student_id' => $this->student_id,
            'course_id' => $this->course_id,
            'teacher_id' => $this->teacher_id,
            'enrolled_at' => $this->enrolled_at?->toISOString(),
            'status' => $this->status,
            'final_grade' => $this->final_grade,
            'grade_note' => $this->grade_note,
            'attendance_count' => $this->attendance_count,
            'total_sessions' => $this->total_sessions,
            'completion_percentage' => $this->completion_percentage,
            'is_active' => $this->is_active,
            'created_at' => $this->created_at->toISOString(),
            'updated_at' => $this->updated_at->toISOString(),
            'sync_status' => $this->sync_status,
            'server_version' => $this->server_version,
            'last_sync_at' => $this->last_sync_at?->toISOString(),
        ];
    }
}