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
        'sync_status',
        'sync_version',
        'last_synced_at',
        'is_dirty',
        'conflict_data',
        'sync_hash',
    ];

    protected $casts = [
        'file_size' => 'integer',
        'is_created_in_app' => 'boolean',
        'permissions' => 'array',
        'payment_amount' => 'decimal:2',
        'published_at' => 'datetime',
        'required_course_ids' => 'array',
        'required_document_ids' => 'array',
        'minimum_grade' => 'decimal:2',
        'allowed_student_ids' => 'array',
        'download_count' => 'integer',
        'view_count' => 'integer',
        'metadata' => 'array',
        'questions' => 'array',
        'allow_student_submissions' => 'boolean',
        'submission_deadline' => 'datetime',
        'last_synced_at' => 'datetime',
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

    // Sync methods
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

    // Scopes
    public function scopeForTeacher($query, $teacherId)
    {
        return $query->where('teacher_id', $teacherId);
    }

    public function scopePublished($query)
    {
        return $query->where('is_published', true);
    }

    public function scopePublic($query)
    {
        return $query->where('is_public', true);
    }

    // Model events
    protected static function booted()
    {
        static::creating(function ($document) {
            if (empty($document->id)) {
                $document->id = (string) Str::uuid();
            }
            $document->markForSync('create');
        });

        static::updating(function ($document) {
            if ($document->isDirty() && !$document->isDirty(['sync_status', 'last_sync_at'])) {
                $document->markForSync('update');
            }
        });

        static::deleting(function ($document) {
            $document->markForSync('delete');
        });
    }

    // Convert to Flutter format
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
            'permissions' => $this->permissions ?? '["read"]', // Return as JSON string
            'payment_amount' => $this->payment_amount,
            'payment_currency' => $this->payment_currency,
            'publication_status' => $this->publication_status ?? 'draft',
            'published_at' => $this->published_at?->toISOString(),
            'required_course_ids' => $this->required_course_ids ?? '[]', // Return as JSON string
            'required_document_ids' => $this->required_document_ids ?? '[]', // Return as JSON string
            'minimum_grade' => $this->minimum_grade,
            'allowed_student_ids' => $this->allowed_student_ids ?? '[]', // Return as JSON string
            'download_count' => $this->download_count ?? 0,
            'view_count' => $this->view_count ?? 0,
            'metadata' => $this->metadata, // Return as JSON string or null
            'questions' => $this->questions, // Return as JSON string or null
            'allow_student_submissions' => $this->allow_student_submissions ? 1 : 0,
            'submission_deadline' => $this->submission_deadline?->toISOString(),
            'created_at' => $this->created_at->toISOString(),
            'updated_at' => $this->updated_at->toISOString(),
            'sync_status' => $this->sync_status ?? 'synced',
            'sync_version' => $this->sync_version ?? 1,
            'last_synced_at' => $this->last_synced_at?->toISOString(),
            'is_dirty' => $this->is_dirty ? 1 : 0,
            'conflict_data' => $this->conflict_data, // Return as JSON string or null
            'sync_hash' => $this->sync_hash,
        ];
    }
}