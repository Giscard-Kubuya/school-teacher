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
        Schema::create('sync_metadata', function (Blueprint $table) {
            $table->id();
            $table->string('table_name')->index();
            $table->timestamp('last_sync')->nullable();
            $table->json('sync_info')->nullable();
            $table->timestamps();

            $table->unique('table_name');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('sync_metadata');
    }
};
