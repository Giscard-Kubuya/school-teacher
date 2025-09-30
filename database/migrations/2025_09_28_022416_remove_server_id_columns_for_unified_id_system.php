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
        // Remove server_id columns from tables that have them - implementing unified ID system

        // Only remove from documents table as it's the only one that still has server_id
        if (Schema::hasColumn('documents', 'server_id')) {
            Schema::table('documents', function (Blueprint $table) {
                $table->dropColumn('server_id');
            });
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        // Add back server_id column to documents table if needed to rollback
        if (!Schema::hasColumn('documents', 'server_id')) {
            Schema::table('documents', function (Blueprint $table) {
                $table->string('server_id')->nullable();
            });
        }
    }
};
