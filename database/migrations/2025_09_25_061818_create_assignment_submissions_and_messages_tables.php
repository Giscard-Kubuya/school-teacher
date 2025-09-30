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
        // Create assignment_submissions table
        Schema::create('assignment_submissions', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->string('assignment_id');
            $table->string('student_id');
            $table->string('student_name')->nullable();
            $table->string('submitted_at');
            $table->string('last_modified_at')->nullable();
            $table->string('status')->default('submitted');
            $table->text('submission_text')->nullable();
            $table->text('attachments')->nullable();
            $table->decimal('grade', 5, 2)->nullable();
            $table->text('feedback')->nullable();
            $table->text('rubric_scores')->nullable();
            $table->integer('is_late')->default(0);
            $table->integer('attempt_number')->default(1);
            $table->integer('time_spent_minutes')->nullable();
            $table->text('answers')->nullable();
            $table->string('plagiarism_score')->nullable();
            $table->string('graded_at')->nullable();
            $table->string('graded_by')->nullable();
            $table->timestamps();

            $table->foreign('assignment_id')->references('id')->on('assignments')->onDelete('cascade');
            $table->foreign('student_id')->references('id')->on('students')->onDelete('cascade');
            $table->unique(['assignment_id', 'student_id', 'attempt_number'], 'assignment_submission_unique');
        });

        // Create messages table
        Schema::create('messages', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->string('chat_id');
            $table->string('sender_id');
            $table->string('sender_name');
            $table->string('sender_role');
            $table->text('content');
            $table->string('type');
            $table->string('status');
            $table->string('priority')->default('normal');
            $table->string('reply_to_message_id')->nullable();
            $table->text('attachments')->nullable();
            $table->text('metadata')->nullable();
            $table->text('mentions')->nullable();
            $table->text('reactions')->nullable();
            $table->string('read_at')->nullable();
            $table->string('deleted_at')->nullable();
            $table->string('link_url')->nullable();
            $table->string('link_title')->nullable();
            $table->text('link_description')->nullable();
            $table->string('thumbnail_url')->nullable();
            $table->text('poll_options')->nullable();
            $table->integer('allow_multiple_votes')->nullable();
            $table->string('poll_expires_at')->nullable();
            $table->string('system_event_type')->nullable();
            $table->text('system_event_data')->nullable();
            $table->integer('thread_count')->default(0);
            $table->string('last_thread_activity')->nullable();
            $table->timestamps();

            $table->foreign('chat_id')->references('id')->on('chats')->onDelete('cascade');
        });

        // Create message_attachments table
        Schema::create('message_attachments', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->string('message_id');
            $table->string('file_name');
            $table->string('file_url');
            $table->string('mime_type');
            $table->integer('file_size');
            $table->string('thumbnail_url')->nullable();
            $table->text('metadata')->nullable();
            $table->string('uploaded_at');
            $table->timestamps();

            $table->foreign('message_id')->references('id')->on('messages')->onDelete('cascade');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('message_attachments');
        Schema::dropIfExists('messages');
        Schema::dropIfExists('assignment_submissions');
    }
};