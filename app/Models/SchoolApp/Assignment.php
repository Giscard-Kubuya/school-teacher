<?php

namespace App\Models\SchoolApp;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Support\Str;
use Carbon\Carbon;

class Assignment extends Model
{
    use SoftDeletes, HasUuids;

    protected $table = 'assignments';
    protected $keyType = 'string';
    public $incrementing = false;

    protected $fillable = [
        'id',
        'teacher_id',
        'course_id',
        'course_name',
        'title',
        'description',
        'instructions',
        'type',
        'status',
        'due_date',
        'start_date',
        'max_points',
        'passing_grade',
        'estimated_minutes',
        'allow_late_submissions',
        'late_penalty_percentage',
        'attachments',
        'allowed_file_types',
        'max_file_size',
        'requires_submission_file',
        'allow_multiple_attempts',
        'max_attempts',
        'priority',
        'tags',
        'rubric_id',
        'is_published',
        'enable_peer_review',
        'peer_review_count',
        'questions',
        'grading_method',
        'auto_grade',
        'external_url',
        'visibility',
        'group_ids',
        'enable_discussion',
        'discussion_prompt',
        'last_sync_at',
        'sync_status',
        'server_version',
    ];

    protected $casts = [
        'due_date' => 'datetime',
        'start_date' => 'datetime',
        'max_points' => 'decimal:2',
        'passing_grade' => 'decimal:2',
        'estimated_minutes' => 'integer',
        'allow_late_submissions' => 'boolean',
        'late_penalty_percentage' => 'decimal:2',
        'attachments' => 'array',
        'allowed_file_types' => 'array',
        'max_file_size' => 'integer',
        'requires_submission_file' => 'boolean',
        'allow_multiple_attempts' => 'boolean',
        'max_attempts' => 'integer',
        'tags' => 'array',
        'is_published' => 'boolean',
        'enable_peer_review' => 'boolean',
        'peer_review_count' => 'integer',
        'questions' => 'array',
        'auto_grade' => 'boolean',
        'group_ids' => 'array',
        'enable_discussion' => 'boolean',
        'last_sync_at' => 'datetime',
        'server_version' => 'integer',
        'created_at' => 'datetime',
        'updated_at' => 'datetime',
        'deleted_at' => 'datetime',
    ];

    protected $attributes = [
        'type' => 'assignment',
        'status' => 'draft',
        'max_points' => 100.00,
        'passing_grade' => 60.00,
        'estimated_minutes' => 60,
        'allow_late_submissions' => true,
        'requires_submission_file' => false,
        'allow_multiple_attempts' => false,
        'priority' => 'medium',
        'is_published' => false,
        'enable_peer_review' => false,
        'grading_method' => 'points',
        'auto_grade' => false,
        'visibility' => 'course',
        'enable_discussion' => false,
        'sync_status' => 'synced',
        'server_version' => 1,
    ];

    // Relationships matching Flutter models exactly
    public function teacher()
    {
        return $this->belongsTo(Teacher::class, 'teacher_id');
    }

    public function course()
    {
        return $this->belongsTo(Course::class, 'course_id');
    }

    public function grades()
    {
        return $this->hasMany(Grade::class, 'assignment_id');
    }

    public function submissions()
    {
        return $this->hasMany(AssignmentSubmission::class, 'assignment_id');
    }

    // Helper methods matching Flutter AssignmentService business logic
    public function getIsOverdueAttribute()
    {
        return Carbon::now()->isAfter($this->due_date) && $this->status !== 'completed';
    }

    public function getIsDueTodayAttribute()
    {
        return $this->due_date->isToday();
    }

    public function getIsDueSoonAttribute()
    {
        $daysDiff = Carbon::now()->diffInDays($this->due_date, false);
        return $daysDiff <= 7 && $daysDiff > 0;
    }

    public function getTimeUntilDueAttribute()
    {
        return Carbon::now()->diffInSeconds($this->due_date, false);
    }

    public function getTimeUntilDueDisplayAttribute()
    {
        $now = Carbon::now();

        if ($now->isAfter($this->due_date)) {
            $overdue = $now->diff($this->due_date);
            if ($overdue->days > 0) {
                return "Overdue by {$overdue->days} day" . ($overdue->days == 1 ? '' : 's');
            } elseif ($overdue->h > 0) {
                return "Overdue by {$overdue->h} hour" . ($overdue->h == 1 ? '' : 's');
            } else {
                return "Overdue by {$overdue->i} minute" . ($overdue->i == 1 ? '' : 's');
            }
        } else {
            $until = $now->diff($this->due_date);
            if ($until->days > 0) {
                return "Due in {$until->days} day" . ($until->days == 1 ? '' : 's');
            } elseif ($until->h > 0) {
                return "Due in {$until->h} hour" . ($until->h == 1 ? '' : 's');
            } else {
                return "Due in {$until->i} minute" . ($until->i == 1 ? '' : 's');
            }
        }
    }

    public function getStatusDisplayNameAttribute()
    {
        return ucfirst($this->status);
    }

    public function getTypeDisplayNameAttribute()
    {
        return ucfirst(str_replace('_', ' ', $this->type));
    }

    public function getPriorityDisplayNameAttribute()
    {
        return ucfirst($this->priority);
    }

    public function getEstimatedTimeDisplayAttribute()
    {
        if ($this->estimated_minutes < 60) {
            return $this->estimated_minutes . 'min';
        } else {
            $hours = intval($this->estimated_minutes / 60);
            $minutes = $this->estimated_minutes % 60;
            if ($minutes == 0) {
                return $hours . 'h';
            } else {
                return $hours . 'h ' . $minutes . 'min';
            }
        }
    }

    public function getDueDateDisplayAttribute()
    {
        $now = Carbon::now();
        $daysDiff = $now->diffInDays($this->due_date, false);

        if ($daysDiff == 0) {
            return 'Today ' . $this->due_date->format('H:i');
        } elseif ($daysDiff == 1) {
            return 'Tomorrow ' . $this->due_date->format('H:i');
        } elseif ($daysDiff == -1) {
            return 'Yesterday ' . $this->due_date->format('H:i');
        } else {
            return $this->due_date->format('j M Y');
        }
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

    public function scopeByCourse($query, $courseId)
    {
        return $query->where('course_id', $courseId);
    }

    public function scopeByType($query, $type)
    {
        return $query->where('type', $type);
    }

    public function scopeByStatus($query, $status)
    {
        return $query->where('status', $status);
    }

    public function scopePublished($query)
    {
        return $query->where('is_published', true);
    }

    public function scopeDueSoon($query, $days = 7)
    {
        return $query->where('due_date', '<=', Carbon::now()->addDays($days))
                    ->where('due_date', '>=', Carbon::now());
    }

    public function scopeOverdue($query)
    {
        return $query->where('due_date', '<', Carbon::now())
                    ->where('status', '!=', 'completed');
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
        static::creating(function ($assignment) {
            if (empty($assignment->id)) {
                $assignment->id = (string) Str::uuid();
            }
            $assignment->markForSync('create');
        });

        static::updating(function ($assignment) {
            if ($assignment->isDirty() && !$assignment->isDirty(['sync_status', 'last_sync_at'])) {
                $assignment->markForSync('update');
            }
        });

        static::deleting(function ($assignment) {
            $assignment->markForSync('delete');
        });
    }

    // Convert to Flutter-compatible format
    public function toFlutterFormat()
    {
        return [
            'id' => $this->id,
            'teacher_id' => $this->teacher_id,
            'course_id' => $this->course_id,
            'course_name' => $this->course_name,
            'title' => $this->title,
            'description' => $this->description,
            'instructions' => $this->instructions,
            'type' => $this->type,
            'status' => $this->status,
            'due_date' => $this->due_date->toISOString(),
            'start_date' => $this->start_date?->toISOString(),
            'max_points' => $this->max_points,
            'passing_grade' => $this->passing_grade,
            'estimated_minutes' => $this->estimated_minutes,
            'allow_late_submissions' => $this->allow_late_submissions,
            'late_penalty_percentage' => $this->late_penalty_percentage,
            'attachments' => $this->attachments,
            'allowed_file_types' => $this->allowed_file_types,
            'max_file_size' => $this->max_file_size,
            'requires_submission_file' => $this->requires_submission_file,
            'allow_multiple_attempts' => $this->allow_multiple_attempts,
            'max_attempts' => $this->max_attempts,
            'priority' => $this->priority,
            'tags' => $this->tags,
            'rubric_id' => $this->rubric_id,
            'is_published' => $this->is_published,
            'enable_peer_review' => $this->enable_peer_review,
            'peer_review_count' => $this->peer_review_count,
            'questions' => $this->questions,
            'grading_method' => $this->grading_method,
            'auto_grade' => $this->auto_grade,
            'external_url' => $this->external_url,
            'visibility' => $this->visibility,
            'group_ids' => $this->group_ids,
            'enable_discussion' => $this->enable_discussion,
            'discussion_prompt' => $this->discussion_prompt,
            'created_at' => $this->created_at->toISOString(),
            'updated_at' => $this->updated_at->toISOString(),
            // Computed properties
            'is_overdue' => $this->is_overdue,
            'is_due_today' => $this->is_due_today,
            'is_due_soon' => $this->is_due_soon,
            'time_until_due_display' => $this->time_until_due_display,
            'status_display_name' => $this->status_display_name,
            'type_display_name' => $this->type_display_name,
            'priority_display_name' => $this->priority_display_name,
            'estimated_time_display' => $this->estimated_time_display,
            'due_date_display' => $this->due_date_display,
            // Sync metadata
            'sync_status' => $this->sync_status,
            'server_version' => $this->server_version,
            'last_sync_at' => $this->last_sync_at?->toISOString(),
        ];
    }
}