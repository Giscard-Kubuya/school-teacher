<?php

namespace App\Models\SchoolApp;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Support\Str;

class Schedule extends Model
{
    use SoftDeletes, HasUuids;

    protected $table = 'schedules';
    protected $keyType = 'string';
    public $incrementing = false;

    protected $fillable = [
        'id',
        'teacher_id',
        'course_id',
        'title',
        'description',
        'schedule_type',
        'start_time',
        'end_time',
        'location',
        'room',
        'recurring_pattern',
        'recurring_days',
        'is_cancelled',
        'is_active',
        'last_sync_at',
        'sync_status',
        'sync_version',
        // Additional Flutter app fields
        'type',
        'status',
        'course_name',
        'is_recurring',
        'recurrence_pattern',
        'max_participants',
        'current_participants',
        'participant_ids',
        'meeting_url',
        'notes',
        'attachments',
        'priority',
        'color',
        // Sync metadata
        'sync_version',
        'is_dirty',
        'conflict_data',
        'sync_hash',
        'retry_count',
        'last_error',
        'server_id',
    ];

    protected $casts = [
        'start_time' => 'datetime',
        'end_time' => 'datetime',
        'recurring_days' => 'array',
        'is_cancelled' => 'boolean',
        'is_active' => 'boolean',
        'last_sync_at' => 'datetime',
        'sync_version' => 'integer',
        'created_at' => 'datetime',
        'updated_at' => 'datetime',
        'deleted_at' => 'datetime',
    ];

    protected $attributes = [
        'is_cancelled' => false,
        'is_active' => true,
        'sync_status' => 'synced',
        'sync_version' => 1,
    ];

    // Relationships
    public function teacher()
    {
        return $this->belongsTo(Teacher::class, 'teacher_id');
    }

    public function course()
    {
        return $this->belongsTo(Course::class, 'course_id');
    }

    // Sync methods
    public function markForSync($operation = 'update')
    {
        $this->update([
            'sync_status' => 'pending',
            'sync_version' => $this->sync_version + 1,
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

    public function scopeActive($query)
    {
        return $query->where('is_active', true)->where('is_cancelled', false);
    }

    // Model events
    protected static function booted()
    {
        static::creating(function ($schedule) {
            if (empty($schedule->id)) {
                $schedule->id = (string) Str::uuid();
            }
            $schedule->markForSync('create');
        });

        static::updating(function ($schedule) {
            if ($schedule->isDirty() && !$schedule->isDirty(['sync_status', 'last_sync_at'])) {
                $schedule->markForSync('update');
            }
        });

        static::deleting(function ($schedule) {
            $schedule->markForSync('delete');
        });
    }

    // Convert to Flutter format
    public function toFlutterFormat()
    {
        return [
            'id' => $this->id,
            'teacher_id' => $this->teacher_id,
            'course_id' => $this->course_id,
            'title' => $this->title,
            'description' => $this->description,
            'type' => $this->type ?? $this->schedule_type ?? 'lecture',
            'start_time' => $this->start_time?->toISOString(),
            'end_time' => $this->end_time?->toISOString(),
            'location' => $this->location,
            'course_name' => $this->course_name,
            'is_recurring' => $this->is_recurring ?? false,
            'recurrence_pattern' => $this->recurrence_pattern,
            'status' => $this->status ?? 'scheduled',
            'max_participants' => $this->max_participants,
            'current_participants' => $this->current_participants ?? 0,
            'participant_ids' => $this->participant_ids ? explode(',', $this->participant_ids) : [],
            'meeting_url' => $this->meeting_url,
            'notes' => $this->notes,
            'attachments' => $this->attachments ? explode(',', $this->attachments) : [],
            'priority' => $this->priority ?? 'medium',
            'color' => $this->color,
            'created_at' => $this->created_at->toISOString(),
            'updated_at' => $this->updated_at->toISOString(),
            'is_active' => $this->is_active ?? true,
            // Sync metadata
            'sync_status' => $this->sync_status ?? 'synced',
            'last_synced_at' => $this->last_synced_at?->toISOString(),
            'sync_version' => $this->sync_version ?? 1,
            'is_dirty' => $this->is_dirty ?? false,
            'server_id' => $this->server_id,
        ];
    }
}