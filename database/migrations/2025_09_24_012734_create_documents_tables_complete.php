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
        // Create document_folders table
        Schema::create('document_folders', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->string('teacher_id');
            $table->string('parent_folder_id')->nullable();
            $table->string('name');
            $table->text('description')->nullable();
            $table->string('color')->default('blue');
            $table->integer('document_count')->default(0);
            $table->timestamps();

            $table->foreign('teacher_id')->references('id')->on('teachers')->onDelete('cascade');
            $table->foreign('parent_folder_id')->references('id')->on('document_folders')->onDelete('cascade');
        });

        // Create documents table
        Schema::create('documents', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->string('teacher_id');
            $table->string('course_id')->nullable();
            $table->string('folder_id')->nullable();
            $table->string('title');
            $table->text('description')->nullable();
            $table->string('type')->default('general');
            $table->string('category')->default('general');
            $table->string('file_path');
            $table->string('original_file_name')->nullable();
            $table->integer('file_size')->default(0);
            $table->string('mime_type');
            $table->integer('is_created_in_app')->default(0);
            $table->string('access_level')->default('public');
            $table->text('permissions')->nullable();
            $table->decimal('payment_amount', 8, 2)->nullable();
            $table->string('payment_currency')->nullable();
            $table->string('publication_status')->default('draft');
            $table->timestamp('published_at')->nullable();
            $table->text('required_course_ids')->nullable();
            $table->text('required_document_ids')->nullable();
            $table->decimal('minimum_grade', 5, 2)->nullable();
            $table->text('allowed_student_ids')->nullable();
            $table->integer('download_count')->default(0);
            $table->integer('view_count')->default(0);
            $table->text('metadata')->nullable();
            $table->text('questions')->nullable();
            $table->integer('allow_student_submissions')->nullable();
            $table->timestamp('submission_deadline')->nullable();

            // Sync metadata columns (to match courses and teachers tables)
            $table->string('sync_status')->default('pending');
            $table->integer('server_version')->default(1);
            $table->timestamp('last_sync_at')->nullable();
            $table->integer('is_dirty')->default(1);
            $table->text('conflict_data')->nullable();
            $table->string('sync_hash')->nullable();

            $table->timestamps();

            $table->foreign('teacher_id')->references('id')->on('teachers')->onDelete('cascade');
            $table->foreign('course_id')->references('id')->on('courses')->onDelete('set null');
            $table->foreign('folder_id')->references('id')->on('document_folders')->onDelete('set null');
        });

        // Create document_submissions table
        Schema::create('document_submissions', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->string('document_id');
            $table->string('student_id');
            $table->text('submission_data');
            $table->timestamp('submitted_at');
            $table->decimal('grade', 5, 2)->nullable();
            $table->text('feedback')->nullable();
            $table->timestamps();

            $table->foreign('document_id')->references('id')->on('documents')->onDelete('cascade');
            $table->foreign('student_id')->references('id')->on('students')->onDelete('cascade');
            $table->unique(['document_id', 'student_id']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('document_submissions');
        Schema::dropIfExists('documents');
        Schema::dropIfExists('document_folders');
    }
};
