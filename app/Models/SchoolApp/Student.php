<?php

namespace App\Models\SchoolApp;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Support\Str;

class Student extends Model
{
    use SoftDeletes, HasUuids;

    protected $table = 'students';
    protected $keyType = 'string';
    public $incrementing = false;

    protected $fillable = [
        'id',
        'student_id',
        'first_name',
        'last_name',
        'email',
        'phone',
        'profile_image_url',
        'faculty_id',
        'faculty_name',
        'department_id',
        'department_name',
        'program',
        'level',
        'year_of_study',
        'gpa',
        'academic_status',
        'date_of_birth',
        'gender',
        'nationality',
        'address',
        'emergency_contact',
        'emergency_phone',
        'enrollment_date',
        'is_active',
        'last_sync_at',
        'sync_status',
        'server_version',
    ];

    protected $casts = [
        'year_of_study' => 'integer',
        'gpa' => 'decimal:2',
        'date_of_birth' => 'date',
        'enrollment_date' => 'datetime',
        'is_active' => 'boolean',
        'last_sync_at' => 'datetime',
        'server_version' => 'integer',
        'created_at' => 'datetime',
        'updated_at' => 'datetime',
        'deleted_at' => 'datetime',
    ];

    protected $attributes = [
        'year_of_study' => 1,
        'level' => 'undergraduate',
        'academic_status' => 'active',
        'is_active' => true,
        'sync_status' => 'synced',
        'server_version' => 1,
        'faculty_id' => null,
        'faculty_name' => 'General',
        'department_id' => null,
        'department_name' => 'General',
    ];

    // Relationships matching Flutter models exactly
    public function enrollments()
    {
        return $this->hasMany(CourseEnrollment::class, 'student_id');
    }

    public function grades()
    {
        return $this->hasMany(Grade::class, 'student_id');
    }

    public function courses()
    {
        return $this->belongsToMany(Course::class, 'course_enrollments', 'student_id', 'course_id')
                    ->withPivot(['enrolled_at', 'status', 'final_grade', 'grade_note', 'attendance_count', 'total_sessions'])
                    ->withTimestamps();
    }

    // Computed properties matching Flutter getters
    public function getFullNameAttribute()
    {
        return $this->first_name . ' ' . $this->last_name;
    }

    public function getDisplayNameAttribute()
    {
        return $this->first_name . ' ' . $this->last_name . ' (' . $this->student_id . ')';
    }

    public function getAcademicInfoAttribute()
    {
        $levelDisplay = ucfirst(str_replace('_', ' ', $this->level));
        return $levelDisplay . ' - Year ' . $this->year_of_study;
    }

    public function getDepartmentInfoAttribute()
    {
        return $this->department_name . ', ' . $this->faculty_name;
    }

    public function getAgeAttribute()
    {
        if (!$this->date_of_birth) return 0;
        return $this->date_of_birth->age;
    }

    public function getGpaDisplayAttribute()
    {
        return $this->gpa ? number_format($this->gpa, 2) : 'N/A';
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

    // Scopes for sync queries
    public function scopePendingSync($query)
    {
        return $query->where('sync_status', 'pending');
    }

    public function scopeByFaculty($query, $facultyId)
    {
        return $query->where('faculty_id', $facultyId);
    }

    public function scopeByDepartment($query, $departmentId)
    {
        return $query->where('department_id', $departmentId);
    }

    public function scopeByLevel($query, $level)
    {
        return $query->where('level', $level);
    }

    public function scopeByStatus($query, $status)
    {
        return $query->where('academic_status', $status);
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
        static::creating(function ($student) {
            if (empty($student->id)) {
                $student->id = (string) Str::uuid();
            }
            $student->markForSync('create');
        });

        static::updating(function ($student) {
            if ($student->isDirty() && !$student->isDirty(['sync_status', 'last_sync_at'])) {
                $student->markForSync('update');
            }
        });

        static::deleting(function ($student) {
            $student->markForSync('delete');
        });
    }

    // Convert to Flutter-compatible format
    public function toFlutterFormat()
    {
        return [
            'id' => $this->id,
            'student_id' => $this->student_id,
            'first_name' => $this->first_name,
            'last_name' => $this->last_name,
            'email' => $this->email,
            'phone' => $this->phone,
            'profile_image_url' => $this->profile_image_url,
            'faculty_id' => $this->faculty_id,
            'faculty_name' => $this->faculty_name,
            'department_id' => $this->department_id,
            'department_name' => $this->department_name,
            'program' => $this->program,
            'level' => $this->level,
            'year_of_study' => $this->year_of_study,
            'gpa' => $this->gpa,
            'academic_status' => $this->academic_status,
            'date_of_birth' => $this->date_of_birth?->toDateString(),
            'gender' => $this->gender,
            'nationality' => $this->nationality,
            'address' => $this->address,
            'emergency_contact' => $this->emergency_contact,
            'emergency_phone' => $this->emergency_phone,
            'enrollment_date' => $this->enrollment_date->toISOString(),
            'is_active' => $this->is_active,
            'created_at' => $this->created_at->toISOString(),
            'updated_at' => $this->updated_at->toISOString(),
            // Computed properties
            'full_name' => $this->full_name,
            'display_name' => $this->display_name,
            'academic_info' => $this->academic_info,
            'department_info' => $this->department_info,
            'age' => $this->age,
            'gpa_display' => $this->gpa_display,
            // Sync metadata
            'sync_status' => $this->sync_status,
            'server_version' => $this->server_version,
            'last_sync_at' => $this->last_sync_at?->toISOString(),
        ];
    }
}