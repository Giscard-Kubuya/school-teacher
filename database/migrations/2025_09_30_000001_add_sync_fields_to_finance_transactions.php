<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     * Add sync metadata fields to finance_transactions table to support bidirectional sync
     */
    public function up(): void
    {
        Schema::table('finance_transactions', function (Blueprint $table) {
            // Add soft deletes if not exists
            if (!Schema::hasColumn('finance_transactions', 'deleted_at')) {
                $table->softDeletes()->after('updated_at');
            }

            // Sync metadata fields
            if (!Schema::hasColumn('finance_transactions', 'is_dirty')) {
                $table->integer('is_dirty')->default(0)->after('notes')->comment('Has uncommitted changes');
            }
            if (!Schema::hasColumn('finance_transactions', 'sync_hash')) {
                $table->string('sync_hash')->nullable()->after('is_dirty')->comment('Data integrity hash');
            }
            if (!Schema::hasColumn('finance_transactions', 'last_synced_at')) {
                $table->timestamp('last_synced_at')->nullable()->after('sync_hash')->comment('Last sync timestamp');
            }
            if (!Schema::hasColumn('finance_transactions', 'conflict_data')) {
                $table->json('conflict_data')->nullable()->after('last_synced_at')->comment('Conflict information');
            }
            if (!Schema::hasColumn('finance_transactions', 'server_id')) {
                $table->string('server_id')->nullable()->after('conflict_data')->comment('Server ID (deprecated, using unified IDs)');
            }
            if (!Schema::hasColumn('finance_transactions', 'sync_version')) {
                $table->integer('sync_version')->default(1)->after('server_id')->comment('Version counter for conflict detection');
            }
            if (!Schema::hasColumn('finance_transactions', 'sync_status')) {
                $table->string('sync_status')->default('synced')->after('sync_version')->comment('Sync status: pending/syncing/synced/conflict/error');
            }
            if (!Schema::hasColumn('finance_transactions', 'retry_count')) {
                $table->integer('retry_count')->default(0)->after('sync_status')->comment('Number of sync retry attempts');
            }
            if (!Schema::hasColumn('finance_transactions', 'last_error')) {
                $table->text('last_error')->nullable()->after('retry_count')->comment('Last sync error message');
            }
        });

        // Add indexes for sync performance
        Schema::table('finance_transactions', function (Blueprint $table) {
            if (!Schema::hasIndex('finance_transactions', ['sync_status'])) {
                $table->index('sync_status', 'idx_finance_transactions_sync_status');
            }
            if (!Schema::hasIndex('finance_transactions', ['is_dirty'])) {
                $table->index('is_dirty', 'idx_finance_transactions_is_dirty');
            }
            if (!Schema::hasIndex('finance_transactions', ['teacher_id'])) {
                $table->index('teacher_id', 'idx_finance_transactions_teacher_id');
            }
            if (!Schema::hasIndex('finance_transactions', ['last_synced_at'])) {
                $table->index('last_synced_at', 'idx_finance_transactions_last_synced_at');
            }
        });

        // Note: The transactions table is no longer used. We use finance_transactions table only.
        // Keeping this for backward compatibility in case old data exists
        if (Schema::hasTable('transactions') && !Schema::hasTable('finance_transactions')) {
            Schema::rename('transactions', 'finance_transactions');
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('finance_transactions', function (Blueprint $table) {
            // Remove sync fields and soft deletes
            $table->dropColumn([
                'deleted_at',
                'is_dirty',
                'sync_hash',
                'last_synced_at',
                'conflict_data',
                'server_id',
                'sync_version',
                'sync_status',
                'retry_count',
                'last_error',
            ]);
        });
    }
};