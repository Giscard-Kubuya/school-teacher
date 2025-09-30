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
        Schema::create('transactions', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->string('teacher_id');
            $table->string('transaction_type');
            $table->decimal('amount', 10, 2);
            $table->string('currency')->default('USD');
            $table->text('description')->nullable();
            $table->string('reference')->nullable();
            $table->string('status')->default('pending');
            $table->string('payment_method');
            $table->string('related_student_id')->nullable();
            $table->string('related_course_id')->nullable();
            $table->string('related_syllabus_id')->nullable();
            $table->string('from_account_id')->nullable();
            $table->string('to_account_id')->nullable();
            $table->json('metadata')->nullable();
            $table->timestamp('completed_at')->nullable();
            $table->timestamp('processed_at')->nullable();
            $table->timestamps();
            $table->softDeletes();

            // Sync metadata fields
            $table->integer('is_dirty')->default(0);
            $table->string('sync_hash')->nullable();
            $table->timestamp('last_synced_at')->nullable();
            $table->json('conflict_data')->nullable();
            $table->string('server_id')->nullable();
            $table->integer('sync_version')->default(1);
            $table->string('sync_status')->default('synced');
            $table->integer('retry_count')->default(0);
            $table->text('last_error')->nullable();

            // Indexes
            $table->index('teacher_id');
            $table->index('sync_status');
            $table->index('is_dirty');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('transactions');
    }
};
