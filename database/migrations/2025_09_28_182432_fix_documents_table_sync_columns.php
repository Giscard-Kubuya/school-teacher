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
        Schema::table('documents', function (Blueprint $table) {
            // Drop old sync columns if they exist
            if (Schema::hasColumn('documents', 'server_version')) {
                $table->dropColumn('server_version');
            }
            if (Schema::hasColumn('documents', 'last_sync_at')) {
                $table->dropColumn('last_sync_at');
            }

            // Add correct sync columns to match Flutter structure exactly
            if (!Schema::hasColumn('documents', 'sync_version')) {
                $table->integer('sync_version')->default(1)->after('submission_deadline');
            }
            if (!Schema::hasColumn('documents', 'last_synced_at')) {
                $table->timestamp('last_synced_at')->nullable()->after('sync_version');
            }
            if (!Schema::hasColumn('documents', 'sync_hash')) {
                $table->string('sync_hash')->nullable()->after('conflict_data');
            }

            // Ensure all required sync columns exist
            if (!Schema::hasColumn('documents', 'sync_status')) {
                $table->string('sync_status')->default('pending')->after('last_synced_at');
            }
            if (!Schema::hasColumn('documents', 'is_dirty')) {
                $table->integer('is_dirty')->default(1)->after('sync_status');
            }
            if (!Schema::hasColumn('documents', 'conflict_data')) {
                $table->text('conflict_data')->nullable()->after('is_dirty');
            }
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('documents', function (Blueprint $table) {
            // Remove the Flutter-style sync columns
            $table->dropColumn([
                'sync_version',
                'last_synced_at',
                'sync_hash'
            ]);

            // Add back the old style sync columns
            $table->integer('server_version')->default(1);
            $table->timestamp('last_sync_at')->nullable();
        });
    }
};
