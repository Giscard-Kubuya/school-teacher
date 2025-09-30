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
        Schema::create('teachers', function (Blueprint $table) {
            $table->string('id')->primary(); // Matches Flutter UUID string
            $table->string('username')->unique();
            $table->string('email')->unique()->nullable();
            $table->string('full_name');
            $table->text('bio')->nullable();
            $table->string('university');
            $table->string('department')->nullable();
            $table->string('password_hash')->nullable();
            $table->string('profile_image_path')->nullable();
            $table->boolean('is_active')->default(true);

            // Sync metadata fields
            $table->timestamp('last_sync_at')->nullable();
            $table->enum('sync_status', ['synced', 'pending', 'conflict', 'failed'])->default('synced');
            $table->integer('server_version')->default(1);

            $table->timestamps();
            $table->softDeletes();

            // Indexes for sync performance
            $table->index(['sync_status', 'updated_at']);
            $table->index('last_sync_at');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('teachers');
    }
};
