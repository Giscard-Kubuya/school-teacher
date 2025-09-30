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
        Schema::create('chats', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->string('name');
            $table->text('description')->nullable();
            $table->string('type');
            $table->string('course_id')->nullable();
            $table->string('course_name')->nullable();
            $table->text('participants');
            $table->text('participant_details')->nullable();
            $table->string('avatar_url')->nullable();
            $table->integer('is_archived')->default(0);
            $table->integer('is_muted')->default(0);
            $table->integer('is_pinned')->default(0);
            $table->integer('allow_student_messages')->default(1);
            $table->integer('allow_file_sharing')->default(1);
            $table->integer('allow_polls')->default(0);
            $table->integer('is_read_only')->default(0);
            $table->integer('require_moderation')->default(0);
            $table->string('created_by');
            $table->string('last_message')->nullable();
            $table->integer('unread_count')->default(0);
            $table->string('last_read_at')->nullable();
            $table->text('moderators')->nullable();
            $table->text('admins')->nullable();
            $table->timestamps();

            $table->foreign('course_id')->references('id')->on('courses')->onDelete('set null');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('chats');
    }
};
