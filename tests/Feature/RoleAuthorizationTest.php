<?php

namespace Tests\Feature;

use App\Models\Announcement;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RoleAuthorizationTest extends TestCase
{
    use RefreshDatabase;

    public function test_public_registration_always_creates_a_student(): void
    {
        $response = $this->postJson('/api/v1/auth/register', [
            'name' => 'New Member',
            'email' => 'member@example.test',
            'password' => 'password123',
            'password_confirmation' => 'password123',
            'role' => 'admin',
        ]);

        $response->assertCreated()
            ->assertJsonPath('data.user.role', 'student');
        $this->assertDatabaseHas('users', [
            'email' => 'member@example.test',
            'role' => 'student',
        ]);
    }

    public function test_staff_can_manage_only_their_own_announcements(): void
    {
        $staff = User::factory()->create(['role' => 'faculty']);
        $otherStaff = User::factory()->create(['role' => 'faculty']);
        $announcement = Announcement::create([
            'user_id' => $otherStaff->id,
            'title' => 'Owned elsewhere',
            'body' => 'Content',
            'category' => 'general',
        ]);

        $this->actingAs($staff, 'sanctum')
            ->putJson("/api/v1/announcements/{$announcement->id}", ['title' => 'Changed'])
            ->assertForbidden();

        $this->actingAs($staff, 'sanctum')
            ->postJson('/api/v1/announcements', [
                'title' => 'Mine',
                'body' => 'My announcement',
                'category' => 'general',
            ])
            ->assertCreated()
            ->assertJsonPath('data.user_id', $staff->id);
    }

    public function test_student_cannot_manage_students_or_create_content(): void
    {
        $student = User::factory()->create(['role' => 'student']);

        $this->actingAs($student, 'sanctum')
            ->getJson('/api/v1/students')
            ->assertForbidden();

        $this->actingAs($student, 'sanctum')
            ->postJson('/api/v1/events', [])
            ->assertForbidden();
    }

    public function test_only_admin_can_assign_privileged_account_roles(): void
    {
        $student = User::factory()->create(['role' => 'student']);
        $admin = User::factory()->create(['role' => 'admin']);

        $this->actingAs($student, 'sanctum')
            ->postJson('/api/v1/users', [])
            ->assertForbidden();

        $this->actingAs($admin, 'sanctum')
            ->postJson('/api/v1/users', [
                'name' => 'Faculty Member',
                'email' => 'faculty@example.test',
                'password' => 'password123',
                'role' => 'faculty',
            ])
            ->assertCreated()
            ->assertJsonPath('data.role', 'faculty');
    }
}