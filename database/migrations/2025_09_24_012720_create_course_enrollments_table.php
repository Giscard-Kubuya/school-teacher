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
        Schema::create('course_enrollments', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->string('course_id');
            $table->string('course_name'); // Denormalized for performance
            $table->string('course_code'); // Denormalized for performance
            $table->string('student_id');
            $table->string('teacher_id');
            $table->timestamp('enrolled_at');
            $table->enum('status', ['active', 'completed', 'dropped', 'failed', 'withdrawn'])->default('active');

            // Grade tracking
            $table->decimal('final_grade', 5, 2)->nullable();
            $table->text('grade_note')->nullable();
            $table->timestamp('completed_at')->nullable();

            // Attendance tracking
            $table->integer('attendance_count')->default(0);
            $table->integer('total_sessions')->default(0);

            // Sync metadata
            $table->timestamp('last_sync_at')->nullable();
            $table->enum('sync_status', ['synced', 'pending', 'conflict', 'failed'])->default('synced');
            $table->integer('server_version')->default(1);

            $table->timestamps();
            $table->softDeletes();

            // Foreign keys and constraints
            $table->foreign('course_id')->references('id')->on('courses')->onDelete('cascade');
            $table->foreign('student_id')->references('id')->on('students')->onDelete('cascade');
            $table->foreign('teacher_id')->references('id')->on('teachers')->onDelete('cascade');
            $table->unique(['course_id', 'student_id'], 'unique_course_student_enrollment');

            // Indexes
            $table->index(['course_id', 'status']);
            $table->index(['student_id', 'status']);
            $table->index(['teacher_id', 'enrolled_at']);
            $table->index(['sync_status', 'updated_at']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('course_enrollments');
    }
};
