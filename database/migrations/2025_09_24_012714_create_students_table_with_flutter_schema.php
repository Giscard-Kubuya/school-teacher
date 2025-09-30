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
        Schema::create('students', function (Blueprint $table) {
            $table->string('id')->primary(); // Matches Flutter UUID
            $table->string('student_id')->unique(); // University student ID
            $table->string('first_name');
            $table->string('last_name');
            $table->string('email')->unique();
            $table->string('phone')->nullable();
            $table->string('profile_image_url')->nullable();

            // Academic hierarchy
            $table->string('faculty_id');
            $table->string('faculty_name');
            $table->string('department_id');
            $table->string('department_name');
            $table->string('program')->nullable();
            $table->enum('level', ['undergraduate', 'graduate', 'masters', 'phd', 'postdoc', 'certificate'])->default('undergraduate');
            $table->integer('year_of_study')->default(1);
            $table->decimal('gpa', 3, 2)->nullable();
            $table->enum('academic_status', ['active', 'inactive', 'graduated', 'dropped', 'suspended', 'transfer'])->default('active');

            // Personal information
            $table->date('date_of_birth')->nullable();
            $table->enum('gender', ['male', 'female', 'other'])->nullable();
            $table->string('nationality')->nullable();
            $table->text('address')->nullable();
            $table->string('emergency_contact')->nullable();
            $table->string('emergency_phone')->nullable();
            $table->timestamp('enrollment_date');
            $table->boolean('is_active')->default(true);

            // Sync metadata fields
            $table->timestamp('last_sync_at')->nullable();
            $table->enum('sync_status', ['synced', 'pending', 'conflict', 'failed'])->default('synced');
            $table->integer('server_version')->default(1);

            $table->timestamps();
            $table->softDeletes();

            // Indexes for sync and performance
            $table->index(['faculty_id', 'department_id']);
            $table->index(['academic_status', 'is_active']);
            $table->index(['sync_status', 'updated_at']);
            $table->index('last_sync_at');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('students');
    }
};
