<?php

namespace App\Models\SchoolApp;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Support\Str;

class Grade extends Model
{
    use SoftDeletes, HasUuids;

    protected $table = 'grades';
    protected $keyType = 'string';
    public $incrementing = false;

    protected $fillable = [
        'id',
        'student_id',
        'assignment_id',
        'course_id',
        'teacher_id',
        'score',
        'max_score',
        'percentage',
        'letter_grade',
        'grade_category',
        'weight',
        'notes',
        'is_published',
        'graded_at',
        'last_sync_at',
        'sync_status',
        'server_version',
    ];

    protected $casts = [
        'score' => 'decimal:2',
        'max_score' => 'decimal:2',
        'percentage' => 'decimal:2',
        'weight' => 'decimal:2',
        'is_published' => 'boolean',
        'graded_at' => 'datetime',
        'last_sync_at' => 'datetime',
        'server_version' => 'integer',
        'created_at' => 'datetime',
        'updated_at' => 'datetime',
        'deleted_at' => 'datetime',
    ];

    protected $attributes = [
        'is_published' => false,
        'sync_status' => 'synced',
        'server_version' => 1,
        'weight' => 1.0,
    ];

    // Relationships
    public function student()
    {
        return $this->belongsTo(Student::class, 'student_id');
    }

    public function assignment()
    {
        return $this->belongsTo(Assignment::class, 'assignment_id');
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

    public function scopePublished($query)
    {
        return $query->where('is_published', true);
    }

    // Model events
    protected static function booted()
    {
        static::creating(function ($grade) {
            if (empty($grade->id)) {
                $grade->id = (string) Str::uuid();
            }
            $grade->markForSync('create');
        });

        static::updating(function ($grade) {
            if ($grade->isDirty() && !$grade->isDirty(['sync_status', 'last_sync_at'])) {
                $grade->markForSync('update');
            }
        });

        static::deleting(function ($grade) {
            $grade->markForSync('delete');
        });
    }

    // Convert to Flutter format
    public function toFlutterFormat()
    {
        return [
            'id' => $this->id,
            'student_id' => $this->student_id,
            'assignment_id' => $this->assignment_id,
            'course_id' => $this->course_id,
            'teacher_id' => $this->teacher_id,
            'score' => $this->score,
            'max_score' => $this->max_score,
            'percentage' => $this->percentage,
            'letter_grade' => $this->letter_grade,
            'grade_category' => $this->grade_category,
            'weight' => $this->weight,
            'notes' => $this->notes,
            'is_published' => $this->is_published,
            'graded_at' => $this->graded_at?->toISOString(),
            'created_at' => $this->created_at->toISOString(),
            'updated_at' => $this->updated_at->toISOString(),
            'sync_status' => $this->sync_status,
            'server_version' => $this->server_version,
            'last_sync_at' => $this->last_sync_at?->toISOString(),
        ];
    }
}