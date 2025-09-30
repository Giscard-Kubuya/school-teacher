<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('schedules', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->uuid('teacher_id');
            $table->uuid('course_id')->nullable();

            // Schedule basic information
            $table->string('title');
            $table->text('description')->nullable();
            $table->string('schedule_type')->default('lecture'); // lecture, lab, tutorial, exam, meeting, etc.
            $table->dateTime('start_time');
            $table->dateTime('end_time');
            $table->string('location')->nullable();
            $table->string('room')->nullable();

            // Recurrence information
            $table->json('recurring_pattern')->nullable();
            $table->json('recurring_days')->nullable();

            // Status and control
            $table->boolean('is_cancelled')->default(false);
            $table->boolean('is_active')->default(true);

            // Sync metadata (matching Flutter app expectations)
            $table->string('sync_status')->default('synced'); // pending, syncing, synced, error, conflict
            $table->timestamp('last_sync_at')->nullable();
            $table->integer('sync_version')->default(1);
            $table->boolean('is_dirty')->default(false);
            $table->text('conflict_data')->nullable();
            $table->string('sync_hash')->nullable();
            $table->integer('retry_count')->default(0);
            $table->text('last_error')->nullable();
            $table->string('server_id')->nullable();

            // Additional Flutter app fields
            $table->string('type')->default('lecture'); // Flutter enum: lecture, lab, etc.
            $table->string('status')->default('scheduled'); // Flutter enum: scheduled, inProgress, completed, cancelled
            $table->string('course_name')->nullable();
            $table->boolean('is_recurring')->default(false);
            $table->string('recurrence_pattern')->nullable(); // For Flutter string format
            $table->integer('max_participants')->nullable();
            $table->integer('current_participants')->default(0);
            $table->text('participant_ids')->nullable(); // Comma-separated
            $table->string('meeting_url')->nullable();
            $table->text('notes')->nullable();
            $table->text('attachments')->nullable(); // Comma-separated
            $table->string('priority')->default('medium'); // low, medium, high, urgent
            $table->string('color')->nullable();

            $table->timestamps();
            $table->softDeletes();

            // Foreign keys
            $table->foreign('teacher_id')->references('id')->on('teachers')->onDelete('cascade');
            $table->foreign('course_id')->references('id')->on('courses')->onDelete('set null');

            // Indexes for performance
            $table->index(['teacher_id', 'start_time']);
            $table->index(['course_id', 'start_time']);
            $table->index(['sync_status', 'is_dirty']);
            $table->index('start_time');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('schedules');
    }
};