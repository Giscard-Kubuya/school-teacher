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
        // Create teacher_profiles table
        Schema::create('teacher_profiles', function (Blueprint $table) {
            $table->string('teacher_id')->primary();
            $table->string('title')->nullable();
            $table->string('first_name')->nullable();
            $table->string('last_name')->nullable();
            $table->string('middle_name')->nullable();
            $table->string('preferred_name')->nullable();
            $table->string('display_name')->nullable();
            $table->string('date_of_birth')->nullable();
            $table->string('nationality')->nullable();
            $table->text('languages_spoken')->nullable();
            $table->string('profile_image_url')->nullable();
            $table->text('personal_statement')->nullable();
            $table->text('research_interests')->nullable();
            $table->text('teaching_subjects')->nullable();
            $table->text('specializations')->nullable();
            $table->string('teaching_level')->nullable();
            $table->string('employment_status')->default('fullTime');
            $table->string('employee_id')->nullable();
            $table->string('hire_date')->nullable();
            $table->string('office_location')->nullable();
            $table->text('office_hours')->nullable();
            $table->text('contact_data')->nullable();
            $table->text('home_address_data')->nullable();
            $table->text('work_address_data')->nullable();
            $table->text('education_data')->nullable();
            $table->text('experience_data')->nullable();
            $table->text('certifications')->nullable();
            $table->text('awards')->nullable();
            $table->text('publications')->nullable();
            $table->text('settings_data')->nullable();
            $table->text('preferences_data')->nullable();
            $table->integer('is_public')->default(1);
            $table->integer('allow_student_contact')->default(1);
            $table->integer('show_contact_info')->default(1);
            $table->integer('show_personal_info')->default(0);
            $table->decimal('profile_completion_score', 3, 1)->default(0.0);
            $table->string('last_profile_update')->nullable();
            $table->timestamps();

            $table->foreign('teacher_id')->references('id')->on('teachers')->onDelete('cascade');
        });

        // Create teacher_education table
        Schema::create('teacher_education', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->string('teacher_id');
            $table->string('institution');
            $table->string('degree');
            $table->string('field_of_study')->nullable();
            $table->string('graduation_date')->nullable();
            $table->decimal('gpa', 3, 2)->nullable();
            $table->string('honors')->nullable();
            $table->text('thesis')->nullable();
            $table->string('supervisor')->nullable();
            $table->text('description')->nullable();
            $table->integer('is_current')->default(0);
            $table->timestamps();

            $table->foreign('teacher_id')->references('id')->on('teachers')->onDelete('cascade');
        });

        // Create teacher_experience table
        Schema::create('teacher_experience', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->string('teacher_id');
            $table->string('position');
            $table->string('institution');
            $table->string('department')->nullable();
            $table->string('location')->nullable();
            $table->string('start_date');
            $table->string('end_date')->nullable();
            $table->integer('is_current')->default(0);
            $table->text('description')->nullable();
            $table->text('achievements')->nullable();
            $table->text('skills_used')->nullable();
            $table->timestamps();

            $table->foreign('teacher_id')->references('id')->on('teachers')->onDelete('cascade');
        });

        // Create profile_images table
        Schema::create('profile_images', function (Blueprint $table) {
            $table->string('teacher_id')->primary();
            $table->string('image_path');
            $table->string('image_url')->nullable();
            $table->string('thumbnail_path')->nullable();
            $table->string('mime_type')->nullable();
            $table->integer('file_size')->nullable();
            $table->string('uploaded_at');

            $table->foreign('teacher_id')->references('id')->on('teachers')->onDelete('cascade');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('profile_images');
        Schema::dropIfExists('teacher_experience');
        Schema::dropIfExists('teacher_education');
        Schema::dropIfExists('teacher_profiles');
    }
};