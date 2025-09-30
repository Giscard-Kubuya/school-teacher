<?php

namespace Database\Factories;

use App\Models\SchoolApp\Teacher;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

/**
 * Teacher model factory for testing
 * Mirrors the course factory pattern
 */
class TeacherFactory extends Factory
{
    protected $model = Teacher::class;

    public function definition(): array
    {
        return [
            'id' => (string) Str::uuid(),
            'username' => $this->faker->unique()->userName(),
            'email' => $this->faker->unique()->safeEmail(),
            'full_name' => $this->faker->name(),
            'bio' => $this->faker->optional()->paragraph(),
            'university' => $this->faker->randomElement([
                'Harvard University',
                'Stanford University',
                'MIT',
                'UC Berkeley',
                'Yale University',
                'Princeton University'
            ]),
            'department' => $this->faker->randomElement([
                'Computer Science',
                'Mathematics',
                'Physics',
                'Chemistry',
                'Biology',
                'English',
                'History',
                'Psychology'
            ]),
            'password_hash' => Hash::make('password123'),
            'profile_image_path' => $this->faker->optional()->imageUrl(200, 200, 'people'),
            'is_active' => $this->faker->boolean(90), // 90% chance of being active
            'created_at' => $this->faker->dateTimeBetween('-2 years', 'now'),
            'updated_at' => $this->faker->dateTimeBetween('-1 year', 'now'),

            // Sync metadata fields
            'is_dirty' => $this->faker->boolean(20), // 20% chance of being dirty
            'sync_status' => $this->faker->randomElement(['synced', 'pending', 'conflict', 'error']),
            'sync_version' => $this->faker->numberBetween(1, 10),
            'last_synced_at' => $this->faker->optional()->dateTimeBetween('-1 month', 'now'),
            'sync_hash' => $this->faker->optional()->sha256(),
            'conflict_data' => null,
            'server_id' => $this->faker->optional()->uuid(),
        ];
    }

    /**
     * Create a teacher with pending sync status
     */
    public function pending(): static
    {
        return $this->state(fn (array $attributes) => [
            'sync_status' => 'pending',
            'is_dirty' => true,
        ]);
    }

    /**
     * Create a teacher with synced status
     */
    public function synced(): static
    {
        return $this->state(fn (array $attributes) => [
            'sync_status' => 'synced',
            'is_dirty' => false,
            'last_synced_at' => now(),
        ]);
    }

    /**
     * Create a teacher with conflict status
     */
    public function conflict(): static
    {
        return $this->state(fn (array $attributes) => [
            'sync_status' => 'conflict',
            'is_dirty' => true,
            'conflict_data' => json_encode([
                'local' => [
                    'full_name' => 'Local Name',
                    'department' => 'Local Department'
                ],
                'server' => [
                    'full_name' => 'Server Name',
                    'department' => 'Server Department'
                ],
                'timestamp' => now()->toISOString()
            ]),
        ]);
    }

    /**
     * Create an active teacher
     */
    public function active(): static
    {
        return $this->state(fn (array $attributes) => [
            'is_active' => true,
        ]);
    }

    /**
     * Create an inactive teacher
     */
    public function inactive(): static
    {
        return $this->state(fn (array $attributes) => [
            'is_active' => false,
        ]);
    }

    /**
     * Create a teacher for a specific university
     */
    public function forUniversity(string $university): static
    {
        return $this->state(fn (array $attributes) => [
            'university' => $university,
        ]);
    }

    /**
     * Create a teacher for a specific department
     */
    public function forDepartment(string $department): static
    {
        return $this->state(fn (array $attributes) => [
            'department' => $department,
        ]);
    }

    /**
     * Create a teacher with specific credentials for testing authentication
     */
    public function withCredentials(string $username, string $email, string $password): static
    {
        return $this->state(fn (array $attributes) => [
            'username' => $username,
            'email' => $email,
            'password_hash' => Hash::make($password),
        ]);
    }
}