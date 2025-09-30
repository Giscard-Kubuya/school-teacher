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
        Schema::create('courses', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->string('teacher_id'); // Foreign key to teachers
            $table->string('course_code');
            $table->string('course_name');
            $table->string('department');
            $table->string('semester');
            $table->string('academic_year');
            $table->integer('credits')->default(3);
            $table->text('description')->nullable();
            $table->boolean('is_active')->default(true);

            // Enhanced course features from CourseService
            $table->integer('max_students')->default(30);
            $table->integer('enrolled_students')->default(0);
            $table->enum('status', ['draft', 'active', 'completed', 'cancelled', 'archived'])->default('draft');
            $table->json('prerequisites')->nullable(); // JSON array of course IDs
            $table->json('meetings')->nullable(); // JSON array of meeting schedules
            $table->string('image_url')->nullable();
            $table->enum('category', ['core', 'elective', 'lab', 'project'])->default('core');
            $table->enum('level', ['undergraduate', 'graduate', 'doctoral'])->default('undergraduate');

            // Sync metadata fields
            $table->timestamp('last_sync_at')->nullable();
            $table->enum('sync_status', ['synced', 'pending', 'conflict', 'failed'])->default('synced');
            $table->integer('server_version')->default(1);

            $table->timestamps();
            $table->softDeletes();

            // Foreign keys and indexes
            $table->foreign('teacher_id')->references('id')->on('teachers')->onDelete('cascade');
            $table->index(['teacher_id', 'status']);
            $table->index(['department', 'semester', 'academic_year']);
            $table->index(['sync_status', 'updated_at']);
            $table->index('last_sync_at');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('courses');
    }
};
