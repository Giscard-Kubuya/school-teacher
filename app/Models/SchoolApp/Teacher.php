<?php

namespace App\Models\SchoolApp;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Support\Str;

class Teacher extends Model
{
    use SoftDeletes, HasUuids;

    protected $table = 'teachers';
    protected $keyType = 'string';
    public $incrementing = false;

    protected $fillable = [
        'id',
        'username',
        'email',
        'full_name',
        'bio',
        'university',
        'department',
        'password_hash',
        'profile_image_path',
        'is_active',
        'last_sync_at',
        'sync_status',
        'server_version',
        // Flutter sync fields
        'is_dirty',
        'sync_hash',
        'last_synced_at',
        'conflict_data',
    ];

    protected $hidden = [
        'password_hash',
    ];

    protected $casts = [
        'is_active' => 'boolean',
        'last_sync_at' => 'datetime',
        'server_version' => 'integer',
        'created_at' => 'datetime',
        'updated_at' => 'datetime',
        'deleted_at' => 'datetime',
        // Flutter sync fields
        'is_dirty' => 'boolean',
        'last_synced_at' => 'datetime',
        'conflict_data' => 'array',
    ];

    protected $attributes = [
        'is_active' => true,
        'sync_status' => 'synced',
        'server_version' => 1,
        // Flutter sync defaults
        'is_dirty' => false,
    ];

    // Relationships - Exact same as Flutter models
    public function courses()
    {
        return $this->hasMany(Course::class, 'teacher_id');
    }

    public function assignments()
    {
        return $this->hasMany(Assignment::class, 'teacher_id');
    }

    public function grades()
    {
        return $this->hasMany(Grade::class, 'teacher_id');
    }

    public function documents()
    {
        return $this->hasMany(Document::class, 'teacher_id');
    }

    public function schedules()
    {
        return $this->hasMany(Schedule::class, 'teacher_id');
    }

    public function transactions()
    {
        return $this->hasMany(Transaction::class, 'teacher_id');
    }

    public function enrollments()
    {
        return $this->hasMany(CourseEnrollment::class, 'teacher_id');
    }

    // Sync-specific methods for bidirectional sync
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

    public function scopeSyncedAfter($query, $timestamp)
    {
        return $query->where('updated_at', '>', $timestamp);
    }

    public function scopeForSync($query, $lastSyncAt = null)
    {
        if ($lastSyncAt) {
            return $query->where('updated_at', '>', $lastSyncAt);
        }
        return $query;
    }

    // Model events for automatic sync status updates
    protected static function booted()
    {
        static::creating(function ($teacher) {
            if (empty($teacher->id)) {
                $teacher->id = (string) Str::uuid();
            }
            // Don't auto-mark for sync if sync_status is already set (API calls)
            if (!isset($teacher->sync_status)) {
                $teacher->markForSync('create');
            }
        });

        static::updating(function ($teacher) {
            if ($teacher->isDirty() && !$teacher->isDirty(['sync_status', 'last_sync_at'])) {
                // Don't auto-mark for sync if this is a sync operation itself
                if (!$teacher->isDirty(['sync_status', 'is_dirty', 'last_synced_at'])) {
                    $teacher->markForSync('update');
                }
            }
        });

        static::deleting(function ($teacher) {
            $teacher->markForSync('delete');
        });
    }

    // Convert to Flutter-compatible format
    public function toFlutterFormat()
    {
        return [
            'id' => $this->id,
            'username' => $this->username,
            'email' => $this->email,
            'full_name' => $this->full_name,
            'bio' => $this->bio,
            'university' => $this->university,
            'department' => $this->department,
            'profile_image_path' => $this->profile_image_path,
            'is_active' => $this->is_active,
            'created_at' => $this->created_at->toISOString(),
            'updated_at' => $this->updated_at->toISOString(),
            // Sync metadata for bidirectional sync
            'sync_status' => $this->sync_status,
            'server_version' => $this->server_version,
            'last_sync_at' => $this->last_sync_at?->toISOString(),
        ];
    }
}