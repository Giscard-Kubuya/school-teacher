<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Foundation\Testing\WithFaker;
use Tests\TestCase;
use App\Models\SchoolApp\Teacher;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

/**
 * Comprehensive tests for Teacher API with sync functionality
 * Mirrors the course sync testing patterns
 */
class TeacherSyncApiTest extends TestCase
{
    use RefreshDatabase, WithFaker;

    private Teacher $testTeacher;

    protected function setUp(): void
    {
        parent::setUp();

        // Create a test teacher for authentication and sync tests
        $this->testTeacher = Teacher::create([
            'id' => (string) Str::uuid(),
            'username' => 'testteacher',
            'email' => 'test@university.edu',
            'full_name' => 'Test Teacher',
            'bio' => 'Test bio',
            'university' => 'Test University',
            'department' => 'Computer Science',
            'password_hash' => Hash::make('password123'),
            'profile_image_path' => null,
            'is_active' => true,

            // Sync metadata
            'is_dirty' => 0,
            'sync_status' => 'synced',
            'sync_version' => 1,
            'last_synced_at' => now(),
        ]);
    }

    // ==========================================================================
    // BASIC CRUD TESTS
    // ==========================================================================

    /** @test */
    public function it_can_list_all_teachers()
    {
        // Create additional teachers
        Teacher::factory(3)->create(['university' => 'Test University']);

        $response = $this->getJson('/api/teachers');

        $response->assertStatus(200)
                 ->assertJsonStructure([
                     'success',
                     'data' => [
                         '*' => [
                             'id',
                             'username',
                             'email',
                             'full_name',
                             'university',
                             'department',
                             'is_active',
                             'sync_status',
                             'sync_version',
                         ]
                     ],
                     'count',
                     'timestamp'
                 ])
                 ->assertJson(['success' => true])
                 ->assertJsonPath('count', 4); // 1 setup + 3 factory
    }

    /** @test */
    public function it_can_filter_teachers_by_university()
    {
        Teacher::factory(2)->create(['university' => 'Other University']);
        Teacher::factory(1)->create(['university' => 'Test University']);

        $response = $this->getJson('/api/teachers?university=Test University');

        $response->assertStatus(200)
                 ->assertJson(['success' => true])
                 ->assertJsonPath('count', 2); // 1 setup + 1 factory
    }

    /** @test */
    public function it_can_search_teachers()
    {
        Teacher::factory()->create([
            'full_name' => 'John Smith',
            'university' => 'Test University'
        ]);

        $response = $this->getJson('/api/teachers?search=Smith');

        $response->assertStatus(200)
                 ->assertJson(['success' => true])
                 ->assertJsonPath('count', 1);
    }

    /** @test */
    public function it_can_get_a_specific_teacher()
    {
        $response = $this->getJson("/api/teachers/{$this->testTeacher->id}");

        $response->assertStatus(200)
                 ->assertJson([
                     'success' => true,
                     'data' => [
                         'id' => $this->testTeacher->id,
                         'username' => 'testteacher',
                         'full_name' => 'Test Teacher',
                         'university' => 'Test University',
                     ]
                 ]);
    }

    /** @test */
    public function it_returns_404_for_non_existent_teacher()
    {
        $fakeId = (string) Str::uuid();

        $response = $this->getJson("/api/teachers/{$fakeId}");

        $response->assertStatus(404)
                 ->assertJson([
                     'success' => false,
                     'error' => 'Teacher not found'
                 ]);
    }

    /** @test */
    public function it_can_create_a_new_teacher()
    {
        $teacherData = [
            'username' => 'newteacher',
            'email' => 'new@university.edu',
            'full_name' => 'New Teacher',
            'bio' => 'New teacher bio',
            'university' => 'New University',
            'department' => 'Mathematics',
            'password' => 'newpassword123',
            'is_active' => true
        ];

        $response = $this->postJson('/api/teachers', $teacherData);

        $response->assertStatus(201)
                 ->assertJson([
                     'success' => true,
                     'message' => 'Teacher created successfully'
                 ])
                 ->assertJsonStructure([
                     'data' => [
                         'id',
                         'username',
                         'email',
                         'full_name',
                         'sync_status',
                         'sync_version'
                     ]
                 ]);

        // Verify teacher was created in database with sync metadata
        $this->assertDatabaseHas('teachers', [
            'username' => 'newteacher',
            'email' => 'new@university.edu',
            'is_dirty' => 1,
            'sync_status' => 'pending',
            'sync_version' => 1
        ]);
    }

    /** @test */
    public function it_validates_required_fields_when_creating_teacher()
    {
        $response = $this->postJson('/api/teachers', []);

        $response->assertStatus(422)
                 ->assertJson(['success' => false])
                 ->assertJsonValidationErrors(['username', 'email', 'full_name', 'university', 'password']);
    }

    /** @test */
    public function it_validates_unique_username_and_email()
    {
        $teacherData = [
            'username' => 'testteacher', // Already exists
            'email' => 'test@university.edu', // Already exists
            'full_name' => 'Another Teacher',
            'university' => 'Test University',
            'password' => 'password123'
        ];

        $response = $this->postJson('/api/teachers', $teacherData);

        $response->assertStatus(422)
                 ->assertJsonValidationErrors(['username', 'email']);
    }

    /** @test */
    public function it_can_update_a_teacher()
    {
        $updateData = [
            'full_name' => 'Updated Teacher Name',
            'department' => 'Updated Department',
            'bio' => 'Updated bio'
        ];

        $response = $this->putJson("/api/teachers/{$this->testTeacher->id}", $updateData);

        $response->assertStatus(200)
                 ->assertJson([
                     'success' => true,
                     'message' => 'Teacher updated successfully',
                     'data' => [
                         'full_name' => 'Updated Teacher Name',
                         'department' => 'Updated Department'
                     ]
                 ]);

        // Verify sync metadata was updated
        $this->assertDatabaseHas('teachers', [
            'id' => $this->testTeacher->id,
            'full_name' => 'Updated Teacher Name',
            'is_dirty' => 1,
            'sync_status' => 'pending'
        ]);
    }

    /** @test */
    public function it_can_soft_delete_a_teacher()
    {
        $response = $this->deleteJson("/api/teachers/{$this->testTeacher->id}");

        $response->assertStatus(200)
                 ->assertJson([
                     'success' => true,
                     'message' => 'Teacher deactivated successfully'
                 ]);

        // Verify teacher was soft deleted (marked inactive) with sync metadata
        $this->assertDatabaseHas('teachers', [
            'id' => $this->testTeacher->id,
            'is_active' => false,
            'is_dirty' => 1,
            'sync_status' => 'pending'
        ]);
    }

    // ==========================================================================
    // AUTHENTICATION TESTS
    // ==========================================================================

    /** @test */
    public function it_can_authenticate_teacher_with_username()
    {
        $response = $this->postJson('/api/teachers/login', [
            'identifier' => 'testteacher',
            'password' => 'password123'
        ]);

        $response->assertStatus(200)
                 ->assertJson([
                     'success' => true,
                     'message' => 'Authentication successful',
                     'data' => [
                         'username' => 'testteacher',
                         'email' => 'test@university.edu'
                     ]
                 ]);
    }

    /** @test */
    public function it_can_authenticate_teacher_with_email()
    {
        $response = $this->postJson('/api/teachers/login', [
            'identifier' => 'test@university.edu',
            'password' => 'password123'
        ]);

        $response->assertStatus(200)
                 ->assertJson(['success' => true]);
    }

    /** @test */
    public function it_rejects_invalid_credentials()
    {
        $response = $this->postJson('/api/teachers/login', [
            'identifier' => 'testteacher',
            'password' => 'wrongpassword'
        ]);

        $response->assertStatus(401)
                 ->assertJson([
                     'success' => false,
                     'error' => 'Invalid credentials'
                 ]);
    }

    /** @test */
    public function it_rejects_inactive_teacher_login()
    {
        $this->testTeacher->update(['is_active' => false]);

        $response = $this->postJson('/api/teachers/login', [
            'identifier' => 'testteacher',
            'password' => 'password123'
        ]);

        $response->assertStatus(401)
                 ->assertJson([
                     'success' => false,
                     'error' => 'Invalid credentials'
                 ]);
    }

    // ==========================================================================
    // SYNC STATUS TESTS
    // ==========================================================================

    /** @test */
    public function it_can_get_teacher_sync_status()
    {
        // Create teachers with different sync statuses
        Teacher::factory()->create([
            'university' => 'Test University',
            'sync_status' => 'pending'
        ]);
        Teacher::factory()->create([
            'university' => 'Test University',
            'sync_status' => 'conflict'
        ]);

        $response = $this->getJson('/api/teachers/sync/status?university=Test University');

        $response->assertStatus(200)
                 ->assertJsonStructure([
                     'success',
                     'data' => [
                         '*' => [
                             'id',
                             'username',
                             'full_name',
                             'sync_status',
                             'is_dirty',
                             'sync_version',
                             'last_synced_at'
                         ]
                     ],
                     'stats' => [
                         'total',
                         'synced',
                         'pending',
                         'conflict',
                         'error'
                     ]
                 ])
                 ->assertJson(['success' => true]);
    }

    // ==========================================================================
    // BULK SYNC TESTS
    // ==========================================================================

    /** @test */
    public function it_can_bulk_mark_teachers_as_dirty()
    {
        $teacher1 = Teacher::factory()->create(['sync_status' => 'synced', 'is_dirty' => 0]);
        $teacher2 = Teacher::factory()->create(['sync_status' => 'synced', 'is_dirty' => 0]);

        $response = $this->postJson('/api/teachers/bulk-sync', [
            'teacher_ids' => [$teacher1->id, $teacher2->id],
            'operation' => 'mark_dirty'
        ]);

        $response->assertStatus(200)
                 ->assertJson([
                     'success' => true,
                     'updated_count' => 2,
                     'total_requested' => 2
                 ]);

        // Verify teachers were marked dirty
        $this->assertDatabaseHas('teachers', [
            'id' => $teacher1->id,
            'is_dirty' => 1,
            'sync_status' => 'pending'
        ]);
        $this->assertDatabaseHas('teachers', [
            'id' => $teacher2->id,
            'is_dirty' => 1,
            'sync_status' => 'pending'
        ]);
    }

    /** @test */
    public function it_can_bulk_mark_teachers_as_synced()
    {
        $teacher1 = Teacher::factory()->create(['sync_status' => 'pending', 'is_dirty' => 1]);
        $teacher2 = Teacher::factory()->create(['sync_status' => 'pending', 'is_dirty' => 1]);

        $response = $this->postJson('/api/teachers/bulk-sync', [
            'teacher_ids' => [$teacher1->id, $teacher2->id],
            'operation' => 'mark_synced'
        ]);

        $response->assertStatus(200)
                 ->assertJson([
                     'success' => true,
                     'updated_count' => 2
                 ]);

        // Verify teachers were marked synced
        $this->assertDatabaseHas('teachers', [
            'id' => $teacher1->id,
            'is_dirty' => 0,
            'sync_status' => 'synced'
        ]);
    }

    /** @test */
    public function it_can_force_sync_teachers()
    {
        $teacher1 = Teacher::factory()->create(['sync_status' => 'synced']);
        $teacher2 = Teacher::factory()->create(['sync_status' => 'conflict']);

        $response = $this->postJson('/api/teachers/bulk-sync', [
            'teacher_ids' => [$teacher1->id, $teacher2->id],
            'operation' => 'force_sync'
        ]);

        $response->assertStatus(200)
                 ->assertJson(['success' => true]);

        // Verify teachers were forced to sync
        $this->assertDatabaseHas('teachers', [
            'id' => $teacher1->id,
            'is_dirty' => 1,
            'sync_status' => 'pending',
            'conflict_data' => null
        ]);
    }

    // ==========================================================================
    // SYNC CONFLICT TESTS
    // ==========================================================================

    /** @test */
    public function it_can_force_sync_specific_teacher()
    {
        $response = $this->postJson("/api/teachers/sync/{$this->testTeacher->id}/force");

        $response->assertStatus(200)
                 ->assertJson([
                     'success' => true,
                     'teacher_id' => $this->testTeacher->id,
                     'teacher' => [
                         'username' => 'testteacher',
                         'full_name' => 'Test Teacher'
                     ]
                 ]);

        // Verify teacher was marked for force sync
        $this->assertDatabaseHas('teachers', [
            'id' => $this->testTeacher->id,
            'is_dirty' => 1,
            'sync_status' => 'pending',
            'conflict_data' => null
        ]);
    }

    /** @test */
    public function it_can_get_sync_conflicts()
    {
        // Create a teacher with conflict
        $conflictTeacher = Teacher::factory()->create([
            'sync_status' => 'conflict',
            'conflict_data' => json_encode([
                'local' => ['full_name' => 'Local Name'],
                'server' => ['full_name' => 'Server Name'],
                'timestamp' => now()->toISOString()
            ])
        ]);

        $response = $this->getJson('/api/teachers/sync/conflicts');

        $response->assertStatus(200)
                 ->assertJsonStructure([
                     'success',
                     'data' => [
                         '*' => [
                             'id',
                             'username',
                             'full_name',
                             'email',
                             'conflict_data',
                             'updated_at'
                         ]
                     ],
                     'count'
                 ])
                 ->assertJson(['success' => true])
                 ->assertJsonPath('count', 1);
    }

    /** @test */
    public function it_can_resolve_conflict_with_server_wins()
    {
        // Create teacher with conflict
        $this->testTeacher->update([
            'sync_status' => 'conflict',
            'conflict_data' => json_encode([
                'local' => ['full_name' => 'Local Name'],
                'server' => ['full_name' => 'Server Name']
            ])
        ]);

        $response = $this->postJson("/api/teachers/sync/conflicts/{$this->testTeacher->id}/resolve", [
            'resolution' => 'server_wins'
        ]);

        $response->assertStatus(200)
                 ->assertJson([
                     'success' => true,
                     'teacher_id' => $this->testTeacher->id,
                     'resolution' => 'server_wins'
                 ]);

        // Verify conflict was resolved
        $this->assertDatabaseHas('teachers', [
            'id' => $this->testTeacher->id,
            'sync_status' => 'synced',
            'is_dirty' => 0,
            'conflict_data' => null
        ]);
    }

    /** @test */
    public function it_can_resolve_conflict_with_manual_merge()
    {
        // Create teacher with conflict
        $this->testTeacher->update([
            'sync_status' => 'conflict',
            'conflict_data' => json_encode([
                'local' => ['full_name' => 'Local Name'],
                'server' => ['full_name' => 'Server Name']
            ])
        ]);

        $mergedData = [
            'full_name' => 'Merged Name',
            'department' => 'Merged Department'
        ];

        $response = $this->postJson("/api/teachers/sync/conflicts/{$this->testTeacher->id}/resolve", [
            'resolution' => 'manual_merge',
            'merged_data' => $mergedData
        ]);

        $response->assertStatus(200)
                 ->assertJson([
                     'success' => true,
                     'resolution' => 'manual_merge'
                 ]);

        // Verify merged data was applied
        $this->assertDatabaseHas('teachers', [
            'id' => $this->testTeacher->id,
            'sync_status' => 'pending',
            'is_dirty' => 1,
            'conflict_data' => null
        ]);
    }

    /** @test */
    public function it_requires_merged_data_for_manual_merge_resolution()
    {
        $this->testTeacher->update(['sync_status' => 'conflict']);

        $response = $this->postJson("/api/teachers/sync/conflicts/{$this->testTeacher->id}/resolve", [
            'resolution' => 'manual_merge'
            // Missing merged_data
        ]);

        $response->assertStatus(422)
                 ->assertJson([
                     'success' => false,
                     'error' => 'merged_data is required for manual_merge resolution'
                 ]);
    }

    /** @test */
    public function it_can_force_sync_university_teachers()
    {
        $teacher1 = Teacher::factory()->create([
            'university' => 'Test University',
            'sync_status' => 'synced'
        ]);
        $teacher2 = Teacher::factory()->create([
            'university' => 'Test University',
            'sync_status' => 'synced'
        ]);
        // Different university - should not be affected
        $teacher3 = Teacher::factory()->create([
            'university' => 'Other University',
            'sync_status' => 'synced'
        ]);

        $response = $this->postJson('/api/teachers/sync/university/Test University/force');

        $response->assertStatus(200)
                 ->assertJson([
                     'success' => true,
                     'university' => 'Test University',
                     'teachers_updated' => 3 // including setup teacher
                 ]);

        // Verify university teachers were marked for sync
        $this->assertDatabaseHas('teachers', [
            'id' => $teacher1->id,
            'sync_status' => 'pending',
            'is_dirty' => 1
        ]);
        $this->assertDatabaseHas('teachers', [
            'id' => $teacher2->id,
            'sync_status' => 'pending',
            'is_dirty' => 1
        ]);

        // Verify other university teacher was not affected
        $this->assertDatabaseHas('teachers', [
            'id' => $teacher3->id,
            'sync_status' => 'synced'
        ]);
    }

    // ==========================================================================
    // ERROR HANDLING TESTS
    // ==========================================================================

    /** @test */
    public function it_handles_invalid_bulk_sync_operation()
    {
        $response = $this->postJson('/api/teachers/bulk-sync', [
            'teacher_ids' => [$this->testTeacher->id],
            'operation' => 'invalid_operation'
        ]);

        $response->assertStatus(422)
                 ->assertJsonValidationErrors(['operation']);
    }

    /** @test */
    public function it_handles_non_existent_teacher_ids_in_bulk_sync()
    {
        $fakeId = (string) Str::uuid();

        $response = $this->postJson('/api/teachers/bulk-sync', [
            'teacher_ids' => [$fakeId],
            'operation' => 'mark_dirty'
        ]);

        $response->assertStatus(422)
                 ->assertJsonValidationErrors(['teacher_ids.0']);
    }

    /** @test */
    public function it_handles_conflict_resolution_for_non_conflict_teacher()
    {
        // Teacher is not in conflict state
        $response = $this->postJson("/api/teachers/sync/conflicts/{$this->testTeacher->id}/resolve", [
            'resolution' => 'server_wins'
        ]);

        $response->assertStatus(404)
                 ->assertJson([
                     'success' => false,
                     'error' => 'Teacher not found or not in conflict state'
                 ]);
    }
}