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
            if (Schema::hasTable($tableName)) {
                Schema::table($tableName, function (Blueprint $table) use ($tableName) {
                    // Add Flutter-expected sync fields if they don't exist
                    if (!Schema::hasColumn($tableName, 'is_dirty')) {
                        $table->integer('is_dirty')->default(1)->after('updated_at');
                    }
                    if (!Schema::hasColumn($tableName, 'sync_hash')) {
                        $table->string('sync_hash')->nullable()->after('is_dirty');
                    }
                    if (!Schema::hasColumn($tableName, 'last_synced_at')) {
                        $table->timestamp('last_synced_at')->nullable()->after('sync_hash');
                    }
                    if (!Schema::hasColumn($tableName, 'conflict_data')) {
                        $table->json('conflict_data')->nullable()->after('last_synced_at');
                    }
                    if (!Schema::hasColumn($tableName, 'server_id')) {
                        $table->string('server_id')->nullable()->after('conflict_data');
                    }
                    if (!Schema::hasColumn($tableName, 'sync_version')) {
                        $table->integer('sync_version')->default(1)->after('server_id');
                    }
                    if (!Schema::hasColumn($tableName, 'sync_status')) {
                        $table->string('sync_status')->default('pending')->after('sync_version');
                    }
                });

                // Add indexes for better performance
                Schema::table($tableName, function (Blueprint $table) {
                    $table->index('is_dirty');
                    $table->index('last_synced_at');
                    $table->index('server_id');
                    $table->index('sync_status');
                    $table->index('sync_version');
                });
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
            if (Schema::hasTable($tableName)) {
                Schema::table($tableName, function (Blueprint $table) use ($tableName) {
                    $columnsToRemove = ['is_dirty', 'sync_hash', 'last_synced_at', 'conflict_data', 'server_id', 'sync_version', 'sync_status'];
                    foreach ($columnsToRemove as $column) {
                        if (Schema::hasColumn($tableName, $column)) {
                            $table->dropColumn($column);
                        }
                    }
                });
            }
        }
    }
};
