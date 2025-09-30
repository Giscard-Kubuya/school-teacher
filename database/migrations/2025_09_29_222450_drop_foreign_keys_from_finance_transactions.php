<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    /**
     * Run the migrations.
     * Drop foreign key constraints that prevent flexible transaction syncing
     */
    public function up(): void
    {
        Schema::table('finance_transactions', function (Blueprint $table) {
            // Drop foreign keys - student_id and course_id should be flexible references
            // They don't need to exist in students/courses tables (could be external IDs)

            // Get the actual foreign key names from the database
            $foreignKeys = DB::select("
                SELECT CONSTRAINT_NAME
                FROM information_schema.TABLE_CONSTRAINTS
                WHERE TABLE_SCHEMA = DATABASE()
                AND TABLE_NAME = 'finance_transactions'
                AND CONSTRAINT_TYPE = 'FOREIGN KEY'
            ");

            foreach ($foreignKeys as $fk) {
                $constraintName = $fk->CONSTRAINT_NAME;

                // Drop student_id and course_id foreign keys, but keep teacher_id
                if (str_contains($constraintName, 'student_id') ||
                    str_contains($constraintName, 'course_id')) {
                    DB::statement("ALTER TABLE finance_transactions DROP FOREIGN KEY {$constraintName}");
                }
            }
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('finance_transactions', function (Blueprint $table) {
            // Re-add the foreign keys if rolling back
            // Note: This assumes students and courses tables exist
            try {
                $table->foreign('student_id')->references('id')->on('students')->onDelete('set null');
                $table->foreign('course_id')->references('id')->on('courses')->onDelete('set null');
            } catch (\Exception $e) {
                // Silently fail if tables don't exist
            }
        });
    }
};