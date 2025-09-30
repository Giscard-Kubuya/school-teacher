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
        // Create finance_transactions table
        Schema::create('finance_transactions', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->string('teacher_id');
            $table->string('student_id')->nullable();
            $table->string('course_id')->nullable();
            $table->string('syllabus_id')->nullable();
            $table->string('transaction_type');
            $table->decimal('amount', 10, 2);
            $table->string('currency')->default('USD');
            $table->text('description')->nullable();
            $table->string('category')->default('general');
            $table->string('payment_method')->nullable();
            $table->string('reference_number')->nullable();
            $table->string('status')->default('completed');
            $table->integer('is_income')->default(1);
            $table->decimal('fee_amount', 10, 2)->default(0.00);
            $table->decimal('net_amount', 10, 2)->nullable();
            $table->decimal('tax_amount', 10, 2)->default(0.00);
            $table->string('receipt_path')->nullable();
            $table->text('notes')->nullable();
            $table->string('processed_at')->nullable();
            $table->timestamps();

            $table->foreign('teacher_id')->references('id')->on('teachers')->onDelete('cascade');
            $table->foreign('student_id')->references('id')->on('students')->onDelete('set null');
            $table->foreign('course_id')->references('id')->on('courses')->onDelete('set null');
        });

        // Create finance_accounts table
        Schema::create('finance_accounts', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->string('teacher_id');
            $table->string('account_name');
            $table->string('account_type');
            $table->decimal('balance', 10, 2)->default(0.00);
            $table->string('currency')->default('USD');
            $table->integer('is_active')->default(1);
            $table->timestamps();

            $table->foreign('teacher_id')->references('id')->on('teachers')->onDelete('cascade');
        });

        // Create payment_requests table
        Schema::create('payment_requests', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->string('teacher_id');
            $table->string('student_id');
            $table->string('course_id')->nullable();
            $table->string('syllabus_id')->nullable();
            $table->decimal('amount', 10, 2);
            $table->string('currency')->default('USD');
            $table->text('description');
            $table->string('due_date')->nullable();
            $table->string('status')->default('pending');
            $table->string('payment_method')->nullable();
            $table->timestamps();

            $table->foreign('teacher_id')->references('id')->on('teachers')->onDelete('cascade');
            $table->foreign('student_id')->references('id')->on('students')->onDelete('cascade');
            $table->foreign('course_id')->references('id')->on('courses')->onDelete('set null');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('payment_requests');
        Schema::dropIfExists('finance_accounts');
        Schema::dropIfExists('finance_transactions');
    }
};