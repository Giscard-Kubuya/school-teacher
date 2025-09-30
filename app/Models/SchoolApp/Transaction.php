<?php

namespace App\Models\SchoolApp;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Support\Str;

class Transaction extends Model
{
    use SoftDeletes, HasUuids;

    protected $table = 'finance_transactions';
    protected $keyType = 'string';
    public $incrementing = false;

    protected $fillable = [
        'id',
        'teacher_id',
        'transaction_type',
        'amount',
        'currency',
        'description',
        'reference_number',
        'status',
        'payment_method',
        'student_id',
        'course_id',
        'syllabus_id',
        'from_account_id',
        'to_account_id',
        'notes',
        'processed_at',
        'is_dirty',
        'sync_hash',
        'last_synced_at',
        'conflict_data',
        'server_id',
        'sync_version',
        'sync_status',
        'retry_count',
        'last_error',
    ];

    protected $casts = [
        'amount' => 'decimal:2',
        'notes' => 'array',
        'processed_at' => 'datetime',
        'is_dirty' => 'integer',
        'last_synced_at' => 'datetime',
        'conflict_data' => 'array',
        'sync_version' => 'integer',
        'retry_count' => 'integer',
        'created_at' => 'datetime',
        'updated_at' => 'datetime',
        'deleted_at' => 'datetime',
    ];

    protected $attributes = [
        'status' => 'pending',
        'currency' => 'USD',
        'sync_status' => 'synced',
        'sync_version' => 1,
        'is_dirty' => 0,
        'retry_count' => 0,
    ];

    // Relationships
    public function teacher()
    {
        return $this->belongsTo(Teacher::class, 'teacher_id');
    }

    // Sync methods
    public function markForSync($operation = 'update')
    {
        $this->update([
            'sync_status' => 'pending',
            'sync_version' => $this->sync_version + 1,
            'is_dirty' => 1,
            'last_synced_at' => now(),
        ]);
    }

    public function markSynced()
    {
        $this->update([
            'sync_status' => 'synced',
            'is_dirty' => 0,
            'last_synced_at' => now(),
        ]);
    }

    // Scopes
    public function scopeForTeacher($query, $teacherId)
    {
        return $query->where('teacher_id', $teacherId);
    }

    public function scopeByStatus($query, $status)
    {
        return $query->where('status', $status);
    }

    // Model events
    protected static function booted()
    {
        static::creating(function ($transaction) {
            if (empty($transaction->id)) {
                $transaction->id = (string) Str::uuid();
            }
            // Don't auto-mark for sync if sync_status is already set (from API sync)
            if (!isset($transaction->sync_status)) {
                $transaction->sync_status = 'pending';
                $transaction->is_dirty = 1;
            }
        });

        static::updating(function ($transaction) {
            // Don't auto-mark for sync if this is a sync operation itself
            if ($transaction->isDirty() && !$transaction->isDirty(['sync_status', 'is_dirty', 'last_synced_at', 'sync_hash', 'sync_version'])) {
                $transaction->sync_status = 'pending';
                $transaction->is_dirty = 1;
                $transaction->sync_version = ($transaction->sync_version ?? 0) + 1;
            }
        });

        static::deleting(function ($transaction) {
            $transaction->update([
                'sync_status' => 'pending',
                'is_dirty' => 1,
                'sync_version' => ($transaction->sync_version ?? 0) + 1,
            ]);
        });
    }

    // Convert to Flutter format (camelCase for JSON)
    public function toFlutterFormat()
    {
        return [
            'id' => $this->id,
            'teacherId' => $this->teacher_id,
            'type' => $this->transaction_type,
            'amount' => (float) $this->amount,
            'currency' => $this->currency,
            'description' => $this->description,
            'reference' => $this->reference_number,
            'status' => $this->status,
            'paymentMethod' => $this->payment_method,
            'relatedStudentId' => $this->student_id,
            'relatedCourseId' => $this->course_id,
            'relatedSyllabusId' => $this->syllabus_id,
            'fromAccountId' => $this->from_account_id,
            'toAccountId' => $this->to_account_id,
            'metadata' => $this->notes,
            'createdAt' => $this->created_at->toISOString(),
            'completedAt' => $this->processed_at?->toISOString(),
            'updatedAt' => $this->updated_at->toISOString(),
            // Sync metadata
            'syncStatus' => $this->sync_status,
            'syncVersion' => $this->sync_version,
            'lastSyncedAt' => $this->last_synced_at?->toISOString(),
            'isDirty' => $this->is_dirty,
            'conflictData' => $this->conflict_data,
            'syncHash' => $this->sync_hash,
        ];
    }
}