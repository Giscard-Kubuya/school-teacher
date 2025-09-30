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
        Schema::create('assignments', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->string('teacher_id');
            $table->string('course_id');
            $table->string('course_name')->nullable(); // Denormalized
            $table->string('title');
            $table->text('description')->nullable();
            $table->text('instructions')->nullable();

            // Assignment configuration
            $table->enum('type', ['assignment', 'quiz', 'exam', 'project', 'essay', 'coding', 'discussion'])->default('assignment');
            $table->enum('status', ['draft', 'published', 'completed', 'archived'])->default('draft');
            $table->timestamp('due_date');
            $table->timestamp('start_date')->nullable();
            $table->decimal('max_points', 5, 2)->default(100.00);
            $table->decimal('passing_grade', 5, 2)->default(60.00);
            $table->integer('estimated_minutes')->default(60);

            // Submission settings
            $table->boolean('allow_late_submissions')->default(true);
            $table->decimal('late_penalty_percentage', 5, 2)->nullable();
            $table->json('attachments')->nullable(); // JSON array of file paths
            $table->json('allowed_file_types')->nullable();
            $table->integer('max_file_size')->nullable(); // KB
            $table->boolean('requires_submission_file')->default(false);
            $table->boolean('allow_multiple_attempts')->default(false);
            $table->integer('max_attempts')->nullable();

            // Organization and metadata
            $table->enum('priority', ['low', 'medium', 'high', 'urgent'])->default('medium');
            $table->json('tags')->nullable();
            $table->string('rubric_id')->nullable();
            $table->boolean('is_published')->default(false);

            // Advanced features
            $table->boolean('enable_peer_review')->default(false);
            $table->integer('peer_review_count')->nullable();
            $table->json('questions')->nullable(); // For quiz/exam questions
            $table->enum('grading_method', ['points', 'percentage', 'letter', 'pass_fail'])->default('points');
            $table->boolean('auto_grade')->default(false);
            $table->string('external_url')->nullable();
            $table->enum('visibility', ['course', 'group', 'individual'])->default('course');
            $table->json('group_ids')->nullable();
            $table->boolean('enable_discussion')->default(false);
            $table->text('discussion_prompt')->nullable();

            // Sync metadata
            $table->timestamp('last_sync_at')->nullable();
            $table->enum('sync_status', ['synced', 'pending', 'conflict', 'failed'])->default('synced');
            $table->integer('server_version')->default(1);

            $table->timestamps();
            $table->softDeletes();

            // Foreign keys and indexes
            $table->foreign('teacher_id')->references('id')->on('teachers')->onDelete('cascade');
            $table->foreign('course_id')->references('id')->on('courses')->onDelete('cascade');
            $table->index(['course_id', 'status', 'due_date']);
            $table->index(['teacher_id', 'type', 'status']);
            $table->index(['sync_status', 'updated_at']);
            $table->index('due_date');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('assignments');
    }
};
