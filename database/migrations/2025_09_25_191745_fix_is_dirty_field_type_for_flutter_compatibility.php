<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        $syncableTables = [
            'teachers',
            'departments',
            'faculties',
            'students',
            'courses',
            'course_enrollments',
            'assignments',
            'assignment_submissions',
            'messages',
            'chats',
            'documents',
            'teacher_profiles',
            'teacher_education',
            'teacher_experience',
            'finance_transactions',
        ];

        foreach ($syncableTables as $tableName) {
            if (Schema::hasTable($tableName) && Schema::hasColumn($tableName, 'is_dirty')) {
                // Change is_dirty from boolean to integer to match Flutter expectations
                Schema::table($tableName, function (Blueprint $table) {
                    $table->integer('is_dirty')->default(1)->change();
                });

                // Update existing false values to 0 and true values to 1
                DB::table($tableName)->where('is_dirty', false)->update(['is_dirty' => 0]);
                DB::table($tableName)->where('is_dirty', true)->update(['is_dirty' => 1]);
            }
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        $syncableTables = [
            'teachers',
            'departments',
            'faculties',
            'students',
            'courses',
            'course_enrollments',
            'assignments',
            'assignment_submissions',
            'messages',
            'chats',
            'documents',
            'teacher_profiles',
            'teacher_education',
            'teacher_experience',
            'finance_transactions',
        ];

        foreach ($syncableTables as $tableName) {
            if (Schema::hasTable($tableName) && Schema::hasColumn($tableName, 'is_dirty')) {
                Schema::table($tableName, function (Blueprint $table) {
                    $table->boolean('is_dirty')->default(false)->change();
                });
            }
        }
    }
};