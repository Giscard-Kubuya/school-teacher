<?php

namespace App\Models\SchoolApp;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Support\Str;

class Document extends Model
{
    use HasUuids;

    protected $table = 'documents';
    protected $keyType = 'string';
    public $incrementing = false;

    protected $fillable = [
        'id',
        'teacher_id',
        'course_id',
        'folder_id',
        'title',
        'description',
        'type',
        'category',
        'file_path',
        'original_file_name',
        'file_size',
        'mime_type',
        'is_created_in_app',
        'access_level',
        'permissions',
        'payment_amount',
        'payment_currency',
        'publication_status',
        'published_at',
        'required_course_ids',
        'required_document_ids',
        'minimum_grade',
        'allowed_student_ids',
        'download_count',
        'view_count',
        'metadata',
        'questions',
        'allow_student_submissions',
        'submission_deadline',
        // Fixed sync field names to match course pattern
        'sync_status',
        'sync_version',
        'last_synced_at',  // Fixed: was last_sync_at
        'is_dirty',
        'conflict_data',
        'sync_hash',
    ];

    protected $casts = [
        'file_size' => 'integer',
        'is_created_in_app' => 'boolean',
        'permissions' => 'array',  // JSON array like course
        'payment_amount' => 'decimal:2',
        'published_at' => 'datetime',
        'required_course_ids' => 'array',  // JSON array like course
        'required_document_ids' => 'array',  // JSON array like course
        'minimum_grade' => 'decimal:2',
        'allowed_student_ids' => 'array',  // JSON array like course
        'download_count' => 'integer',
        'view_count' => 'integer',
        'metadata' => 'array',  // JSON array like course
        'questions' => 'array',  // JSON array like course
        'allow_student_submissions' => 'boolean',
        'submission_deadline' => 'datetime',
        'last_synced_at' => 'datetime',  // Fixed field name
        'sync_version' => 'integer',
        'created_at' => 'datetime',
        'updated_at' => 'datetime',
    ];

    protected $attributes = [
        'is_created_in_app' => false,
        'access_level' => 'public',
        'permissions' => '["read"]',
        'publication_status' => 'draft',
        'required_course_ids' => '[]',
        'required_document_ids' => '[]',
        'allowed_student_ids' => '[]',
        'download_count' => 0,
        'view_count' => 0,
        'allow_student_submissions' => false,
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

    // Sync methods (matching course pattern)
    public function markForSync($operation = 'update')
    {
        $this->update([
            'sync_status' => 'pending',
            'sync_version' => $this->sync_version + 1,
            'last_synced_at' => now(),
        ]);
    }

    public function markSynced()
    {
        $this->update([
            'sync_status' => 'synced',
            'last_synced_at' => now(),
        ]);
    }

    public function hasConflict($clientVersion)
    {
        return $this->sync_version > $clientVersion && $this->sync_status === 'pending';
    }

    // Scopes (matching course pattern)
    public function scopeForTeacher($query, $teacherId)
    {
        return $query->where('teacher_id', $teacherId);
    }

    public function scopeByType($query, $type)
    {
        return $query->where('type', $type);
    }

    public function scopeByCategory($query, $category)
    {
        return $query->where('category', $category);
    }

    public function scopeByStatus($query, $status)
    {
        return $query->where('publication_status', $status);
    }

    public function scopePublished($query)
    {
        return $query->where('publication_status', 'published');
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

    // Model events (matching course pattern)
    protected static function booted()
    {
        static::creating(function ($document) {
            if (empty($document->id)) {
                $document->id = (string) Str::uuid();
            }
            // Don't auto-mark for sync if sync_status is already set (API calls)
            if (!isset($document->sync_status)) {
                $document->markForSync('create');
            }
        });

        static::updating(function ($document) {
            if ($document->isDirty() && !$document->isDirty(['sync_status', 'last_synced_at'])) {
                // Don't auto-mark for sync if this is a sync operation itself
                if (!$document->isDirty(['sync_status', 'is_dirty', 'last_synced_at'])) {
                    $document->markForSync('update');
                }
            }
        });

        static::deleting(function ($document) {
            $document->markForSync('delete');
        });
    }

    // Convert to Flutter format (FIXED to match course pattern)
    public function toFlutterFormat()
    {
        return [
            'id' => $this->id,
            'teacher_id' => $this->teacher_id,
            'course_id' => $this->course_id,
            'folder_id' => $this->folder_id,
            'title' => $this->title,
            'description' => $this->description,
            'type' => $this->type ?? 'general',
            'category' => $this->category ?? 'general',
            'file_path' => $this->file_path,
            'original_file_name' => $this->original_file_name,
            'file_size' => $this->file_size,
            'mime_type' => $this->mime_type,
            'is_created_in_app' => $this->is_created_in_app ? 1 : 0,
            'access_level' => $this->access_level ?? 'public',
            'permissions' => $this->permissions ?? [],  // Return array like course
            'payment_amount' => $this->payment_amount,
            'payment_currency' => $this->payment_currency,
            'publication_status' => $this->publication_status ?? 'draft',
            'published_at' => $this->published_at?->toISOString(),
            'required_course_ids' => $this->required_course_ids ?? [],  // Return array like course
            'required_document_ids' => $this->required_document_ids ?? [],  // Return array like course
            'minimum_grade' => $this->minimum_grade,
            'allowed_student_ids' => $this->allowed_student_ids ?? [],  // Return array like course
            'download_count' => $this->download_count ?? 0,
            'view_count' => $this->view_count ?? 0,
            'metadata' => $this->metadata,  // Return object like course
            'questions' => $this->questions,  // Return array like course
            'allow_student_submissions' => $this->allow_student_submissions ? 1 : 0,
            'submission_deadline' => $this->submission_deadline?->toISOString(),
            'created_at' => $this->created_at->toISOString(),
            'updated_at' => $this->updated_at->toISOString(),
            // Sync metadata (fixed field names to match course)
            'sync_status' => $this->sync_status ?? 'synced',
            'sync_version' => $this->sync_version ?? 1,
            'last_synced_at' => $this->last_synced_at?->toISOString(),  // Fixed field name
            'is_dirty' => $this->is_dirty ? 1 : 0,
            'conflict_data' => $this->conflict_data,
            'sync_hash' => $this->sync_hash,
        ];
    }

    // Business logic methods (like course)
    public function isPublished()
    {
        return $this->publication_status === 'published';
    }

    public function hasPayment()
    {
        return $this->payment_amount && $this->payment_amount > 0;
    }

    public function hasRestrictions()
    {
        return !empty($this->required_course_ids) ||
               !empty($this->required_document_ids) ||
               $this->minimum_grade !== null ||
               !empty($this->allowed_student_ids);
    }

    public function isQuestionnaire()
    {
        return $this->type === 'questionnaire';
    }

    public function isExam()
    {
        return $this->type === 'exam';
    }

    // Computed properties (like course)
    public function getDisplayNameAttribute()
    {
        return $this->original_file_name ?? $this->title;
    }

    public function getAccessLevelDisplayAttribute()
    {
        return ucfirst($this->access_level);
    }

    public function getCategoryDisplayAttribute()
    {
        return ucfirst($this->category);
    }

    public function getTypeDisplayAttribute()
    {
        return ucfirst($this->type);
    }
}