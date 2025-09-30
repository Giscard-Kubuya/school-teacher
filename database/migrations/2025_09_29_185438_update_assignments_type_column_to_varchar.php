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
        // Change type column from ENUM to VARCHAR to support all assignment types
        DB::statement("ALTER TABLE assignments MODIFY COLUMN type VARCHAR(50) NOT NULL");

        // Also update status, priority, visibility, and grading_method if they're ENUMs
        DB::statement("ALTER TABLE assignments MODIFY COLUMN status VARCHAR(50) DEFAULT 'draft'");
        DB::statement("ALTER TABLE assignments MODIFY COLUMN priority VARCHAR(50) DEFAULT 'medium'");
        DB::statement("ALTER TABLE assignments MODIFY COLUMN visibility VARCHAR(50) DEFAULT 'course'");
        DB::statement("ALTER TABLE assignments MODIFY COLUMN grading_method VARCHAR(50) DEFAULT 'points'");
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        // Revert back to ENUM (only if needed)
        DB::statement("ALTER TABLE assignments MODIFY COLUMN type ENUM('assignment','quiz','exam','project','essay','coding','discussion') NOT NULL");
        DB::statement("ALTER TABLE assignments MODIFY COLUMN status ENUM('draft','active','completed','cancelled','archived') DEFAULT 'draft'");
        DB::statement("ALTER TABLE assignments MODIFY COLUMN priority ENUM('low','medium','high','urgent') DEFAULT 'medium'");
        DB::statement("ALTER TABLE assignments MODIFY COLUMN visibility ENUM('course','public','private') DEFAULT 'course'");
        DB::statement("ALTER TABLE assignments MODIFY COLUMN grading_method ENUM('points','percentage','letter','pass_fail') DEFAULT 'points'");
    }
};